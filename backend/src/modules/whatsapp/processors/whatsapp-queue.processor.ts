import {
  Injectable,
  Logger,
  OnModuleDestroy,
  OnModuleInit,
  Optional,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Queue, Worker } from 'bullmq';
import { PrismaService } from '../../../core/database/prisma.service';
import { RedisService } from '../../../core/redis/redis.service';
import {
  WHATSAPP_QUEUE_NAME,
  WhatsAppMessageType,
} from '../whatsapp.constants';
import { WhatsAppConnectionService } from '../services/whatsapp-connection.service';

export interface WhatsAppQueueJobData {
  messageLogId: string;
  idempotencyKey: string;
  recipientPhone: string;
  body: string;
  messageType: WhatsAppMessageType;
  templateName?: string;
  templateLanguage?: string;
  templateVariables?: string[];
  isOtp?: boolean;
  otpCode?: string;
  otpId?: string;
  campaignId?: string;
  campaignRecipientId?: string;
}

/**
 * BullMQ processor for outbound WhatsApp messages (OTP, direct, campaigns).
 *
 * Duplicate-prevention guarantees:
 * - BullMQ jobId === idempotencyKey prevents duplicate enqueues.
 * - Atomic DB state transition (`QUEUED` | `FAILED` -> `PROCESSING`) prevents duplicate sends across retries/replicas.
 * - Never re-sends a log that already has a `providerMessageId` or status `SENT`/`DELIVERED`/`READ`.
 * - For OTP jobs, checks if the OTP record is still unconsumed & unexpired before sending.
 */
@Injectable()
export class WhatsAppQueueProcessor implements OnModuleInit, OnModuleDestroy {
  private readonly logger = new Logger(WhatsAppQueueProcessor.name);
  private queue: Queue<WhatsAppQueueJobData> | null = null;
  private worker: Worker<WhatsAppQueueJobData> | null = null;

  constructor(
    private readonly prisma: PrismaService,
    private readonly connectionService: WhatsAppConnectionService,
    @Optional() private readonly redisService?: RedisService,
    @Optional() private readonly configService?: ConfigService,
  ) {}

  async onModuleInit(): Promise<void> {
    const nodeEnv = this.configService?.get<string>('NODE_ENV', 'development');
    const workersEnabled =
      this.configService?.get<boolean>('ENABLE_WORKERS', true) ?? true;

    if (nodeEnv === 'test' || !workersEnabled) {
      return;
    }

    if (!this.redisService?.isQueueClientConnected()) {
      this.logger.warn(
        'Redis Queue client unavailable; WhatsAppQueueProcessor will process jobs inline as fallback.',
      );
      return;
    }

    try {
      const connection = this.redisService.getQueueConnectionOptions();
      this.queue = new Queue<WhatsAppQueueJobData>(WHATSAPP_QUEUE_NAME, {
        connection,
      });
      this.queue.on('error', (err) => {
        this.logger.error(`[WhatsApp Queue Error] ${err?.message || err}`);
      });

      this.worker = new Worker<WhatsAppQueueJobData>(
        WHATSAPP_QUEUE_NAME,
        async (job) => {
          await this.processJob(job.data);
        },
        {
          connection,
          concurrency: 3,
          limiter: {
            max: 20,
            duration: 10_000,
          },
        },
      );

      this.worker.on('error', (err) => {
        this.logger.error(`[WhatsApp Worker Error] ${err?.message || err}`);
      });
      this.worker.on('failed', (job, err) => {
        this.logger.warn(
          `[WhatsApp Job Failed] id=${job?.id ?? 'n/a'} type=${job?.data?.messageType ?? 'unknown'}: ${err?.message || err}`,
        );
      });

      this.logger.log(
        `✅ BullMQ WhatsApp worker initialized (queue=${WHATSAPP_QUEUE_NAME}).`,
      );
    } catch (err: any) {
      this.logger.error(
        `Failed to initialize BullMQ WhatsApp worker (${err?.message || err}); using inline fallback.`,
      );
      this.queue = null;
      this.worker = null;
    }
  }

  async onModuleDestroy(): Promise<void> {
    if (this.worker) {
      await this.worker.close();
      this.worker = null;
    }
    if (this.queue) {
      await this.queue.close();
      this.queue = null;
    }
  }

  async enqueueMessage(
    data: WhatsAppQueueJobData,
    options?: { delayMs?: number; immediateFallback?: boolean },
  ): Promise<{ queued: boolean; mode: 'bullmq' | 'inline' }> {
    const priority =
      data.messageType === 'OTP' ? 1 : data.messageType === 'DIRECT' ? 5 : 10;

    if (this.queue) {
      await this.queue.add(
        data.messageType === 'OTP'
          ? 'send-otp'
          : data.messageType === 'CAMPAIGN'
            ? 'send-campaign-recipient'
            : 'send-direct',
        data,
        {
          jobId: data.idempotencyKey,
          priority,
          delay: options?.delayMs ?? 0,
          attempts: 3,
          backoff: {
            type: 'exponential',
            delay: data.messageType === 'OTP' ? 2000 : 5000,
          },
          removeOnComplete: 500,
          removeOnFail: 1000,
        },
      );
      return { queued: true, mode: 'bullmq' };
    }

    // Fallback when BullMQ/Redis queue is offline (e.g. local dev without Redis queue or unit tests)
    if (options?.immediateFallback !== false) {
      await this.processJob(data).catch((err) => {
        this.logger.warn(
          `Inline WhatsApp delivery failed for log=${data.messageLogId}: ${err?.message || err}`,
        );
      });
    }
    return { queued: true, mode: 'inline' };
  }

  /**
   * Executes a single message delivery job with strict idempotency.
   * Throws on retryable failures so BullMQ retries without duplicating already-sent messages.
   */
  async processJob(
    data: WhatsAppQueueJobData,
  ): Promise<{ skipped?: boolean; sent?: boolean; failed?: boolean }> {
    // 1. Atomic claim: only transition QUEUED/FAILED rows without a providerMessageId
    const claimed = await this.prisma.whatsAppMessageLog.updateMany({
      where: {
        id: data.messageLogId,
        status: { in: ['QUEUED', 'FAILED'] },
        providerMessageId: null,
      },
      data: {
        status: 'PROCESSING',
        attempts: { increment: 1 },
      },
    });

    if (claimed.count === 0) {
      // Already sent, delivered, or currently being processed by another worker
      return { skipped: true };
    }

    // 2. For OTP messages, verify the challenge has not already expired or been consumed
    if (data.isOtp && data.otpId) {
      const otpRecord = await this.prisma.otp.findUnique({
        where: { id: data.otpId },
      });
      if (
        !otpRecord ||
        otpRecord.isConsumed ||
        otpRecord.expiresAt.getTime() <= Date.now()
      ) {
        await this.markFailed(
          data,
          'OTP_EXPIRED_OR_CONSUMED_BEFORE_DELIVERY',
        );
        return { failed: true };
      }
    }

    // 3. Dispatch through active WhatsApp provider
    const provider = await this.connectionService.getActiveProvider();
    const result = data.templateName
      ? await provider.sendTemplateMessage({
          toPhone: data.recipientPhone,
          body: data.body,
          templateName: data.templateName,
          templateLanguage: data.templateLanguage,
          templateVariables: data.templateVariables,
          isOtp: data.isOtp,
          otpCode: data.otpCode,
        })
      : await provider.sendTextMessage({
          toPhone: data.recipientPhone,
          body: data.body,
          isOtp: data.isOtp,
          otpCode: data.otpCode,
        });

    if (result.success) {
      const sentAt = new Date();
      await this.prisma.whatsAppMessageLog.update({
        where: { id: data.messageLogId },
        data: {
          status: 'SENT',
          providerType: result.providerType,
          providerMessageId:
            result.providerMessageId || `wa-${data.messageLogId}`,
          errorMessage: null,
          sentAt,
        },
      });

      if (data.campaignRecipientId) {
        await this.prisma.whatsAppCampaignRecipient.updateMany({
          where: { id: data.campaignRecipientId },
          data: { status: 'SENT', sentAt, errorMessage: null },
        });
      }
      if (data.campaignId) {
        await this.refreshCampaignProgress(data.campaignId);
      }

      return { sent: true };
    }

    await this.markFailed(
      data,
      result.error || 'WhatsApp provider delivery failed',
    );

    if (result.retryable && this.queue) {
      throw new Error(result.error || 'Retryable WhatsApp delivery failure');
    }

    return { failed: true };
  }

  private async markFailed(
    data: WhatsAppQueueJobData,
    errorMessage: string,
  ): Promise<void> {
    const safeError = errorMessage.slice(0, 480);
    await this.prisma.whatsAppMessageLog.updateMany({
      where: { id: data.messageLogId },
      data: {
        status: 'FAILED',
        errorMessage: safeError,
        failedAt: new Date(),
      },
    });

    if (data.campaignRecipientId) {
      await this.prisma.whatsAppCampaignRecipient.updateMany({
        where: { id: data.campaignRecipientId },
        data: { status: 'FAILED', errorMessage: safeError },
      });
    }

    if (data.campaignId) {
      await this.refreshCampaignProgress(data.campaignId);
    }
  }

  async refreshCampaignProgress(campaignId: string): Promise<void> {
    const [total, sent, delivered, failed] = await Promise.all([
      this.prisma.whatsAppCampaignRecipient.count({ where: { campaignId } }),
      this.prisma.whatsAppCampaignRecipient.count({
        where: { campaignId, status: { in: ['SENT', 'DELIVERED'] } },
      }),
      this.prisma.whatsAppCampaignRecipient.count({
        where: { campaignId, status: 'DELIVERED' },
      }),
      this.prisma.whatsAppCampaignRecipient.count({
        where: { campaignId, status: 'FAILED' },
      }),
    ]);

    const processed = sent + failed;
    let status = 'SENDING';
    let completedAt: Date | null = null;

    if (total > 0 && processed >= total) {
      completedAt = new Date();
      if (failed === 0) {
        status = 'COMPLETED';
      } else if (sent === 0) {
        status = 'FAILED';
      } else {
        status = 'PARTIAL_FAILED';
      }
    }

    await this.prisma.whatsAppCampaign.updateMany({
      where: { id: campaignId },
      data: {
        totalRecipients: total,
        sentCount: sent,
        deliveredCount: delivered,
        failedCount: failed,
        status,
        ...(completedAt ? { completedAt } : {}),
      },
    });
  }
}
