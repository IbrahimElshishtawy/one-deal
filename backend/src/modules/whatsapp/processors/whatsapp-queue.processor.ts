import {
  Inject,
  Injectable,
  Logger,
  OnApplicationBootstrap,
  OnModuleDestroy,
  Optional,
  forwardRef,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Queue, QueueEvents, Worker } from 'bullmq';
import { PrismaService } from '../../../core/database/prisma.service';
import { RedisService } from '../../../core/redis/redis.service';
import {
  WHATSAPP_CONTROL_QUEUE_NAME,
  WHATSAPP_QUEUE_NAME,
  WhatsAppMessageType,
} from '../whatsapp.constants';
import { WhatsAppConnectionService } from '../services/whatsapp-connection.service';

export interface WhatsAppControlCommand {
  action: 'qr' | 'reconnect' | 'disconnect';
  connectionId: string;
  clearSession?: boolean;
}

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

const STALE_PROCESSING_CLAIM_MS = 2 * 60 * 1000; // 2 minutes
const STALE_PROCESSING_SWEEP_MS = 5 * 60 * 1000; // 5 minutes
const SWEEP_INTERVAL_MS = 2 * 60 * 1000;

/**
 * BullMQ requires custom jobIds to NOT contain colons (`:`).
 */
export function sanitizeBullMqJobId(idempotencyKey: string): string {
  return idempotencyKey.replace(/:/g, '_');
}

/**
 * BullMQ processor for outbound WhatsApp messages (OTP, direct, campaigns).
 *
 * Production reliability guarantees:
 * - Sanitizes BullMQ jobId (no `:` characters) while preserving DB idempotencyKey uniqueness.
 * - Atomic DB state transition (`QUEUED` | `FAILED` | stale `PROCESSING` -> `PROCESSING`) with `providerMessageId: null`.
 * - Recovers stuck `PROCESSING` rows after worker crashes via startup + periodic locked sweeper.
 * - Never marks campaign recipients permanently FAILED until the final retry attempt or non-retryable failure.
 * - For OTP jobs, refuses to deliver if the OTP challenge expired or was already consumed.
 */
@Injectable()
export class WhatsAppQueueProcessor
  implements OnApplicationBootstrap, OnModuleDestroy
{
  private readonly logger = new Logger(WhatsAppQueueProcessor.name);
  private queue: Queue<WhatsAppQueueJobData> | null = null;
  private worker: Worker<WhatsAppQueueJobData> | null = null;
  private controlQueue: Queue<WhatsAppControlCommand> | null = null;
  private controlQueueEvents: QueueEvents | null = null;
  private controlWorker: Worker<WhatsAppControlCommand> | null = null;
  private sweepTimer: NodeJS.Timeout | null = null;

  constructor(
    private readonly prisma: PrismaService,
    @Inject(forwardRef(() => WhatsAppConnectionService))
    private readonly connectionService: WhatsAppConnectionService,
    @Optional() private readonly redisService?: RedisService,
    @Optional() private readonly configService?: ConfigService,
  ) {}

  isWorkerEnabled(): boolean {
    return (
      this.configService?.get<boolean>('ENABLE_WHATSAPP_WORKER', true) ?? true
    );
  }

  async onApplicationBootstrap(): Promise<void> {
    const nodeEnv = this.configService?.get<string>('NODE_ENV', 'development');
    if (nodeEnv === 'test') {
      return;
    }

    const waWorkerEnabled = this.isWorkerEnabled();

    if (waWorkerEnabled) {
      // Recover any records left in PROCESSING by a previous crashed worker
      await this.recoverStuckProcessingLogs().catch(() => undefined);

      this.sweepTimer = setInterval(() => {
        this.recoverStuckProcessingLogs().catch(() => undefined);
      }, SWEEP_INTERVAL_MS);
      this.sweepTimer.unref?.();
    }

    if (!this.redisService?.isQueueClientConnected()) {
      this.logger.warn(
        'Redis Queue client unavailable; WhatsAppQueueProcessor will process jobs inline as fallback.',
      );
      return;
    }

    try {
      const connection = this.redisService.getQueueConnectionOptions();

      // Producer queues are initialized on BOTH API pods and worker pods
      this.queue = new Queue<WhatsAppQueueJobData>(WHATSAPP_QUEUE_NAME, {
        connection,
      });
      this.queue.on('error', (err) => {
        this.logger.error(`[WhatsApp Queue Error] ${err?.message || err}`);
      });

      this.controlQueue = new Queue<WhatsAppControlCommand>(
        WHATSAPP_CONTROL_QUEUE_NAME,
        { connection },
      );
      this.controlQueue.on('error', (err) => {
        this.logger.error(`[WhatsApp Control Queue Error] ${err?.message || err}`);
      });

      if (!waWorkerEnabled) {
        this.controlQueueEvents = new QueueEvents(WHATSAPP_CONTROL_QUEUE_NAME, {
          connection,
        });
        this.logger.log(
          `📤 WhatsApp Queue Producer ready (ENABLE_WHATSAPP_WORKER=false; routing jobs & control commands to dedicated WhatsApp worker).`,
        );
        return;
      }

      // Consumer workers are initialized ONLY on the dedicated WhatsApp worker replica
      this.worker = new Worker<WhatsAppQueueJobData>(
        WHATSAPP_QUEUE_NAME,
        async (job) => {
          const maxAttempts = job.opts?.attempts ?? 1;
          const isFinalAttempt = job.attemptsMade + 1 >= maxAttempts;
          await this.processJob(job.data, isFinalAttempt);
        },
        {
          connection,
          concurrency: 3,
          lockDuration: 60_000,
          stalledInterval: 30_000,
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
          `[WhatsApp Job Failed] id=${job?.id ?? 'n/a'} type=${job?.data?.messageType ?? 'unknown'} attempt=${job?.attemptsMade ?? 0}/${job?.opts?.attempts ?? 1}: ${err?.message || err}`,
        );
      });

      this.controlWorker = new Worker<WhatsAppControlCommand>(
        WHATSAPP_CONTROL_QUEUE_NAME,
        async (job) => {
          return this.connectionService.executeLocalControlCommand(job.data);
        },
        { connection, concurrency: 1 },
      );
      this.controlWorker.on('error', (err) => {
        this.logger.error(
          `[WhatsApp Control Worker Error] ${err?.message || err}`,
        );
      });

      this.logger.log(
        `✅ BullMQ WhatsApp Session Worker initialized (queues=${WHATSAPP_QUEUE_NAME}, ${WHATSAPP_CONTROL_QUEUE_NAME}).`,
      );
    } catch (err: any) {
      this.logger.error(
        `Failed to initialize BullMQ WhatsApp worker (${err?.message || err}); using inline fallback.`,
      );
      this.queue = null;
      this.worker = null;
      this.controlQueue = null;
      this.controlQueueEvents = null;
      this.controlWorker = null;
    }
  }

  async onModuleDestroy(): Promise<void> {
    if (this.sweepTimer) {
      clearInterval(this.sweepTimer);
      this.sweepTimer = null;
    }
    if (this.controlWorker) {
      await this.controlWorker.close();
      this.controlWorker = null;
    }
    if (this.controlQueueEvents) {
      await this.controlQueueEvents.close();
      this.controlQueueEvents = null;
    }
    if (this.controlQueue) {
      await this.controlQueue.close();
      this.controlQueue = null;
    }
    if (this.worker) {
      await this.worker.close();
      this.worker = null;
    }
    if (this.queue) {
      await this.queue.close();
      this.queue = null;
    }
  }

  /**
   * Routes a Baileys control command (qr / reconnect / disconnect) from an API pod
   * (ENABLE_WHATSAPP_WORKER=false) to the single dedicated WhatsApp Session Worker.
   */
  async dispatchControlCommand<T = any>(
    command: WhatsAppControlCommand,
    timeoutMs: number = 20_000,
  ): Promise<T | null> {
    if (!this.controlQueue || !this.controlQueueEvents) {
      return null;
    }
    const job = await this.controlQueue.add(`control-${command.action}`, command, {
      attempts: 1,
      removeOnComplete: 50,
      removeOnFail: 50,
    });
    return (await job.waitUntilFinished(
      this.controlQueueEvents,
      timeoutMs,
    )) as T;
  }

  /**
   * Sweeps stale PROCESSING records left behind by crashed workers and refreshes affected campaigns.
   */
  async recoverStuckProcessingLogs(
    staleMs: number = STALE_PROCESSING_SWEEP_MS,
  ): Promise<number> {
    let lockToken: string | null = null;
    const lockKey = 'whatsapp:sweep:stuck-processing';
    if (typeof this.redisService?.acquireLock === 'function') {
      lockToken = await this.redisService.acquireLock(lockKey, 30);
      if (!lockToken) return 0;
    }

    try {
      const cutoff = new Date(Date.now() - staleMs);
      const staleLogs = await this.prisma.whatsAppMessageLog.findMany({
        where: {
          status: 'PROCESSING',
          providerMessageId: null,
          updatedAt: { lt: cutoff },
        },
        select: {
          id: true,
          campaignId: true,
          campaignRecipientId: true,
        },
        take: 100,
      });

      if (staleLogs.length === 0) return 0;

      const staleIds = staleLogs.map((l) => l.id);
      await this.prisma.whatsAppMessageLog.updateMany({
        where: { id: { in: staleIds }, status: 'PROCESSING' },
        data: {
          status: 'FAILED',
          errorMessage: 'WORKER_CRASHED_OR_STALLED',
          failedAt: new Date(),
        },
      });

      const recipientIds = staleLogs
        .map((l) => l.campaignRecipientId)
        .filter((id): id is string => Boolean(id));
      if (recipientIds.length > 0) {
        await this.prisma.whatsAppCampaignRecipient.updateMany({
          where: { id: { in: recipientIds }, status: { notIn: ['SENT', 'DELIVERED'] } },
          data: {
            status: 'FAILED',
            errorMessage: 'WORKER_CRASHED_OR_STALLED',
          },
        });
      }

      const campaignIds = new Set(
        staleLogs
          .map((l) => l.campaignId)
          .filter((id): id is string => Boolean(id)),
      );
      for (const campaignId of campaignIds) {
        await this.refreshCampaignProgress(campaignId);
      }

      this.logger.warn(
        `Recovered ${staleLogs.length} stuck PROCESSING WhatsApp message log(s).`,
      );
      return staleLogs.length;
    } finally {
      if (lockToken && typeof this.redisService?.releaseLock === 'function') {
        await this.redisService
          .releaseLock(lockKey, lockToken)
          .catch(() => undefined);
      }
    }
  }

  async enqueueMessage(
    data: WhatsAppQueueJobData,
    options?: {
      delayMs?: number;
      immediateFallback?: boolean;
      awaitInline?: boolean;
    },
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
          jobId: sanitizeBullMqJobId(data.idempotencyKey),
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

    // Fallback when BullMQ/Redis queue is offline.
    // Never block HTTP OTP handlers synchronously in dev/prod; dispatch via
    // setImmediate unless explicitly awaited (e.g. unit tests).
    if (options?.immediateFallback !== false) {
      const shouldAwait =
        options?.awaitInline === true || process.env.NODE_ENV === 'test';
      const runInline = () =>
        this.processJob(data, true).catch((err) => {
          this.logger.warn(
            `Inline WhatsApp delivery failed for log=${data.messageLogId}: ${err?.message || err}`,
          );
        });

      if (shouldAwait) {
        await runInline();
      } else {
        setImmediate(() => {
          void runInline();
        });
      }
    }
    return { queued: true, mode: 'inline' };
  }

  /**
   * Returns live BullMQ queue depth and health counters for Admin Diagnostics.
   */
  async getQueueHealth(): Promise<{
    mode: 'bullmq' | 'inline';
    waiting: number;
    active: number;
    delayed: number;
    failed: number;
    completed: number;
    workerActive: boolean;
  }> {
    if (!this.queue) {
      return {
        mode: 'inline',
        waiting: 0,
        active: 0,
        delayed: 0,
        failed: 0,
        completed: 0,
        workerActive: Boolean(this.worker),
      };
    }

    try {
      const counts = await this.queue.getJobCounts(
        'waiting',
        'active',
        'delayed',
        'failed',
        'completed',
      );
      return {
        mode: 'bullmq',
        waiting: counts.waiting ?? 0,
        active: counts.active ?? 0,
        delayed: counts.delayed ?? 0,
        failed: counts.failed ?? 0,
        completed: counts.completed ?? 0,
        workerActive: Boolean(this.worker),
      };
    } catch (err: any) {
      this.logger.warn(
        `Failed to fetch BullMQ WhatsApp queue counts: ${err?.message || err}`,
      );
      return {
        mode: 'bullmq',
        waiting: 0,
        active: 0,
        delayed: 0,
        failed: 0,
        completed: 0,
        workerActive: Boolean(this.worker),
      };
    }
  }

  /**
   * Executes a single message delivery job with strict idempotency.
   * Throws on retryable failures so BullMQ retries without duplicating already-sent messages.
   */
  async processJob(
    data: WhatsAppQueueJobData,
    isFinalAttempt: boolean = true,
  ): Promise<{ skipped?: boolean; sent?: boolean; failed?: boolean }> {
    const staleClaimCutoff = new Date(Date.now() - STALE_PROCESSING_CLAIM_MS);

    // 1. Atomic claim: transition QUEUED, FAILED, or stale PROCESSING rows without providerMessageId
    const claimed = await this.prisma.whatsAppMessageLog.updateMany({
      where: {
        id: data.messageLogId,
        providerMessageId: null,
        OR: [
          { status: { in: ['QUEUED', 'FAILED'] } },
          { status: 'PROCESSING', updatedAt: { lt: staleClaimCutoff } },
        ],
      },
      data: {
        status: 'PROCESSING',
        attempts: { increment: 1 },
      },
    });

    if (claimed.count === 0) {
      // Already sent, delivered, or actively being processed by another worker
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
          true,
        );
        return { failed: true };
      }
    }

    // 3. Dispatch through active WhatsApp provider (guarded so exceptions never strand row in PROCESSING)
    let result;
    try {
      const provider = await this.connectionService.getActiveProvider();
      result = data.templateName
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
    } catch (err: any) {
      const errMsg = err?.message || 'Unexpected WhatsApp provider error';
      const shouldRetry = Boolean(this.queue && !isFinalAttempt);
      await this.markFailed(data, errMsg, !shouldRetry);
      if (shouldRetry) {
        throw err;
      }
      return { failed: true };
    }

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

    const willRetry = Boolean(result.retryable && this.queue && !isFinalAttempt);
    await this.markFailed(
      data,
      result.error || 'WhatsApp provider delivery failed',
      !willRetry,
    );

    if (willRetry) {
      throw new Error(result.error || 'Retryable WhatsApp delivery failure');
    }

    return { failed: true };
  }

  private async markFailed(
    data: WhatsAppQueueJobData,
    errorMessage: string,
    finalizeCampaignRecipient: boolean,
  ): Promise<void> {
    const safeError = errorMessage.slice(0, 480);
    await this.prisma.whatsAppMessageLog.updateMany({
      where: { id: data.messageLogId },
      data: {
        status: finalizeCampaignRecipient ? 'FAILED' : 'QUEUED',
        errorMessage: safeError,
        ...(finalizeCampaignRecipient ? { failedAt: new Date() } : {}),
      },
    });

    if (finalizeCampaignRecipient && data.campaignRecipientId) {
      await this.prisma.whatsAppCampaignRecipient.updateMany({
        where: { id: data.campaignRecipientId },
        data: { status: 'FAILED', errorMessage: safeError },
      });
    }

    if (finalizeCampaignRecipient && data.campaignId) {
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
