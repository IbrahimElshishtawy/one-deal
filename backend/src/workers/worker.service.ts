import {
  Injectable,
  Logger,
  Optional,
  OnModuleInit,
  OnModuleDestroy,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Queue, Worker } from 'bullmq';
import { RedisService } from '../core/redis/redis.service';
import { ListingExpiryProcessor } from './listing-expiry.processor';
import { MediaCleanupProcessor } from './media-cleanup.processor';
import { PaymentReconciliationProcessor } from './payment-reconciliation.processor';
import { OutboxPublisherProcessor } from './outbox-publisher.processor';
import { RfqExpiryProcessor } from './rfq-expiry.processor';
import { SellerVerificationMaintenanceProcessor } from './seller-verification-maintenance.processor';
import { ViewingRemindersProcessor } from './viewing-reminders.processor';
import { ComparisonEventsRetentionProcessor } from './comparison-events-retention.processor';
import { StreamOrphanCleanupProcessor } from './stream-orphan-cleanup.processor';
import {
  NotificationProcessor,
  PushNotificationJobData,
} from './notification.processor';

const WORKER_QUEUE_NAME = 'marketspace-maintenance';
const NOTIF_CRITICAL_QUEUE = 'notifications-critical';
const NOTIF_STANDARD_QUEUE = 'notifications-standard';
const NOTIF_CAMPAIGNS_QUEUE = 'notifications-campaigns';

/**
 * WorkerService manages background scheduled maintenance tasks and async queues.
 *
 * Multi-replica safety:
 * - Respects ENABLE_WORKERS=false to run dedicated worker replicas separately from API pods.
 * - Uses BullMQ repeatable jobs when Redis Queue is connected (single execution across replicas).
 * - Falls back to Redis distributed locks (SET NX EX) around intervals when BullMQ is offline.
 */
@Injectable()
export class WorkerService implements OnModuleInit, OnModuleDestroy {
  private readonly logger = new Logger(WorkerService.name);
  private intervals: NodeJS.Timeout[] = [];
  private maintenanceQueue: Queue | null = null;
  private maintenanceWorker: Worker | null = null;
  private notificationQueues: Partial<
    Record<'critical' | 'standard' | 'campaigns', Queue>
  > = {};
  private notificationWorkers: Worker[] = [];
  private active = false;

  constructor(
    private readonly listingExpiry: ListingExpiryProcessor,
    private readonly mediaCleanup: MediaCleanupProcessor,
    private readonly paymentReconciliation: PaymentReconciliationProcessor,
    private readonly notificationProcessor: NotificationProcessor,
    @Optional() private readonly outboxPublisher?: OutboxPublisherProcessor,
    @Optional() private readonly redisService?: RedisService,
    @Optional() private readonly configService?: ConfigService,
    @Optional() private readonly rfqExpiry?: RfqExpiryProcessor,
    @Optional()
    private readonly sellerVerificationMaintenance?: SellerVerificationMaintenanceProcessor,
    @Optional()
    private readonly viewingReminders?: ViewingRemindersProcessor,
    @Optional()
    private readonly comparisonEventsRetention?: ComparisonEventsRetentionProcessor,
    @Optional()
    private readonly streamOrphanCleanup?: StreamOrphanCleanupProcessor,
  ) {}

  async onModuleInit() {
    const workersEnabled =
      this.configService?.get<boolean>('ENABLE_WORKERS', true) ?? true;
    if (!workersEnabled) {
      this.logger.log(
        '⏸️ Background workers disabled on this instance (ENABLE_WORKERS=false).',
      );
      return;
    }

    this.active = true;

    if (this.redisService?.isQueueClientConnected()) {
      try {
        await this.initBullMqWorkers();
        return;
      } catch (err: any) {
        this.logger.error(
          `⚠️ BullMQ worker initialization failed (${err?.message || err}); falling back to interval workers.`,
        );
      }
    }

    this.initLockedIntervals();
  }

  private async initBullMqWorkers(): Promise<void> {
    if (!this.redisService) return;
    const connection = this.redisService.getQueueConnectionOptions();
    this.logger.log(
      '⚙️ Initializing BullMQ repeatable workers (multi-replica safe)...',
    );

    this.maintenanceQueue = new Queue(WORKER_QUEUE_NAME, { connection });
    this.maintenanceQueue.on('error', (err) => {
      this.logger.error(`[BullMQ Queue Error] ${err?.message || err}`);
    });

    this.maintenanceWorker = new Worker(
      WORKER_QUEUE_NAME,
      async (job) => {
        try {
          switch (job.name) {
            case 'listing-expiry':
              return await this.listingExpiry.processExpiredListings();
            case 'payment-reconciliation':
              return await this.paymentReconciliation.processStaleTransactions();
            case 'media-cleanup':
              return await this.mediaCleanup.processAbandonedMedia();
            case 'outbox-publisher':
              return await this.outboxPublisher?.publishPendingEvents();
            case 'rfq-expiry':
              return await this.rfqExpiry?.processExpiredRfqsAndQuotations();
            case 'verification-expiry':
              return await this.sellerVerificationMaintenance?.processOverdueVerifications();
            case 'verification-renewal-reminders':
              return await this.sellerVerificationMaintenance?.processRenewalReminders();
            case 'verification-doc-retention':
              return await this.sellerVerificationMaintenance?.processDocumentRetentionCleanup();
            case 'viewing-reminders':
              return await this.viewingReminders?.processUpcomingViewingReminders();
            case 'comparison-events-retention':
              return await this.comparisonEventsRetention?.processRetentionCleanup();
            case 'stream-orphan-cleanup':
              return await this.streamOrphanCleanup?.processOrphanStreamAssets();
            default:
              return null;
          }
        } catch (err: any) {
          this.logger.error(
            `[BullMQ Job Error] job=${job.name}: ${err?.message || err}`,
          );
          throw err;
        }
      },
      { connection, concurrency: 2 },
    );
    this.maintenanceWorker.on('error', (err) => {
      this.logger.error(`[BullMQ Worker Error] ${err?.message || err}`);
    });
    this.maintenanceWorker.on('failed', (job, err) => {
      this.logger.warn(
        `[BullMQ Job Failed] job=${job?.name ?? 'unknown'} id=${job?.id ?? 'n/a'}: ${err?.message || err}`,
      );
    });

    await Promise.allSettled([
      this.maintenanceQueue.add(
        'listing-expiry',
        {},
        { repeat: { every: 30 * 60 * 1000 }, jobId: 'repeat-listing-expiry' },
      ),
      this.maintenanceQueue.add(
        'payment-reconciliation',
        {},
        {
          repeat: { every: 15 * 60 * 1000 },
          jobId: 'repeat-payment-reconciliation',
        },
      ),
      this.maintenanceQueue.add(
        'media-cleanup',
        {},
        {
          repeat: { every: 6 * 60 * 60 * 1000 },
          jobId: 'repeat-media-cleanup',
        },
      ),
      this.maintenanceQueue.add(
        'outbox-publisher',
        {},
        { repeat: { every: 10 * 1000 }, jobId: 'repeat-outbox-publisher' },
      ),
      this.maintenanceQueue.add(
        'rfq-expiry',
        {},
        { repeat: { every: 30 * 60 * 1000 }, jobId: 'repeat-rfq-expiry' },
      ),
      this.maintenanceQueue.add(
        'verification-expiry',
        {},
        {
          repeat: { every: 60 * 60 * 1000 },
          jobId: 'repeat-verification-expiry',
        },
      ),
      this.maintenanceQueue.add(
        'verification-renewal-reminders',
        {},
        {
          repeat: { every: 12 * 60 * 60 * 1000 },
          jobId: 'repeat-verification-renewal-reminders',
        },
      ),
      this.maintenanceQueue.add(
        'verification-doc-retention',
        {},
        {
          repeat: { every: 6 * 60 * 60 * 1000 },
          jobId: 'repeat-verification-doc-retention',
        },
      ),
      this.maintenanceQueue.add(
        'viewing-reminders',
        {},
        {
          repeat: { every: 10 * 60 * 1000 },
          jobId: 'repeat-viewing-reminders',
        },
      ),
      this.maintenanceQueue.add(
        'comparison-events-retention',
        {},
        {
          repeat: { every: 24 * 60 * 60 * 1000 },
          jobId: 'repeat-comparison-events-retention',
          attempts: 3,
          backoff: { type: 'exponential', delay: 5000 },
          removeOnComplete: 50,
          removeOnFail: 100,
        },
      ),
      this.maintenanceQueue.add(
        'stream-orphan-cleanup',
        {},
        {
          repeat: { every: 6 * 60 * 60 * 1000 },
          jobId: 'repeat-stream-orphan-cleanup',
          attempts: 3,
          backoff: { type: 'exponential', delay: 5000 },
          removeOnComplete: 50,
          removeOnFail: 100,
        },
      ),
    ]);

    // Dedicated isolated BullMQ queues for notifications (Critical, Standard, Campaigns)
    const queueSpecs: Array<{
      tier: 'critical' | 'standard' | 'campaigns';
      name: string;
      concurrency: number;
    }> = [
      { tier: 'critical', name: NOTIF_CRITICAL_QUEUE, concurrency: 5 },
      { tier: 'standard', name: NOTIF_STANDARD_QUEUE, concurrency: 5 },
      { tier: 'campaigns', name: NOTIF_CAMPAIGNS_QUEUE, concurrency: 2 },
    ];

    for (const spec of queueSpecs) {
      const q = new Queue(spec.name, { connection });
      q.on('error', (err) => {
        this.logger.error(`[BullMQ ${spec.name} Queue Error] ${err?.message || err}`);
      });
      this.notificationQueues[spec.tier] = q;

      const w = new Worker<PushNotificationJobData>(
        spec.name,
        async (job) => {
          const ok = await this.notificationProcessor.processNotificationJob(
            job.data,
          );
          if (!ok) {
            throw new Error(`Push dispatch failed on ${spec.name}`);
          }
          return true;
        },
        { connection, concurrency: spec.concurrency },
      );
      w.on('error', (err) => {
        this.logger.error(`[BullMQ ${spec.name} Worker Error] ${err?.message || err}`);
      });
      this.notificationWorkers.push(w);
    }
  }

  private initLockedIntervals(): void {
    this.logger.log(
      '⚙️ Initializing interval workers with distributed Redis lock fallback...',
    );

    const runWithLock = async (
      lockName: string,
      ttlSeconds: number,
      fn: () => Promise<unknown>,
    ) => {
      if (this.redisService) {
        const token = await this.redisService.acquireLock(lockName, ttlSeconds);
        if (!token) return;
        try {
          await fn();
        } finally {
          await this.redisService.releaseLock(lockName, token);
        }
      } else {
        await fn();
      }
    };

    const registerInterval = (fn: () => void, intervalMs: number) => {
      const timer = setInterval(fn, intervalMs);
      timer.unref?.();
      this.intervals.push(timer);
    };

    // Expiry check every 30 minutes
    registerInterval(
      () => {
        runWithLock('worker:listing-expiry', 300, () =>
          this.listingExpiry.processExpiredListings(),
        ).catch((err) => {
          this.logger.error(
            `Error in listing expiry background job: ${err.message}`,
          );
        });
      },
      30 * 60 * 1000,
    );

    // Payment reconciliation every 15 minutes
    registerInterval(
      () => {
        runWithLock('worker:payment-reconciliation', 300, () =>
          this.paymentReconciliation.processStaleTransactions(),
        ).catch((err) => {
          this.logger.error(
            `Error in payment reconciliation job: ${err.message}`,
          );
        });
      },
      15 * 60 * 1000,
    );

    // Media cleanup every 6 hours
    registerInterval(
      () => {
        runWithLock('worker:media-cleanup', 600, () =>
          this.mediaCleanup.processAbandonedMedia(),
        ).catch((err) => {
          this.logger.error(`Error in media cleanup job: ${err.message}`);
        });
      },
      6 * 60 * 60 * 1000,
    );

    // Outbox publisher every 10 seconds
    registerInterval(() => {
      runWithLock('worker:outbox-publisher', 30, () =>
        this.outboxPublisher
          ? this.outboxPublisher.publishPendingEvents()
          : Promise.resolve(),
      ).catch((err) => {
        this.logger.error(`Error in outbox publisher job: ${err.message}`);
      });
    }, 10 * 1000);

    // RFQ & quotation expiry check every 30 minutes
    registerInterval(
      () => {
        runWithLock('worker:rfq-expiry', 300, () =>
          this.rfqExpiry
            ? this.rfqExpiry.processExpiredRfqsAndQuotations()
            : Promise.resolve(),
        ).catch((err) => {
          this.logger.error(`Error in RFQ expiry job: ${err.message}`);
        });
      },
      30 * 60 * 1000,
    );

    // Seller verification expiration every 1 hour
    registerInterval(
      () => {
        runWithLock('worker:viewing-reminders', 180, () =>
          this.viewingReminders
            ? this.viewingReminders.processUpcomingViewingReminders()
            : Promise.resolve(),
        ).catch((err) => {
          this.logger.error(`Error in viewing reminders job: ${err.message}`);
        });
      },
      10 * 60 * 1000,
    );

    registerInterval(
      () => {
        runWithLock('worker:verification-expiry', 300, () =>
          this.sellerVerificationMaintenance
            ? this.sellerVerificationMaintenance.processOverdueVerifications()
            : Promise.resolve(),
        ).catch((err) => {
          this.logger.error(
            `Error in seller verification expiry job: ${err.message}`,
          );
        });
      },
      60 * 60 * 1000,
    );

    // Seller verification renewal reminders every 12 hours
    registerInterval(
      () => {
        runWithLock('worker:verification-renewal-reminders', 300, () =>
          this.sellerVerificationMaintenance
            ? this.sellerVerificationMaintenance.processRenewalReminders()
            : Promise.resolve(),
        ).catch((err) => {
          this.logger.error(
            `Error in seller verification renewal reminder job: ${err.message}`,
          );
        });
      },
      12 * 60 * 60 * 1000,
    );

    // Seller verification private document retention & orphan cleanup every 6 hours
    registerInterval(
      () => {
        runWithLock('worker:verification-doc-retention', 600, () =>
          this.sellerVerificationMaintenance
            ? this.sellerVerificationMaintenance.processDocumentRetentionCleanup()
            : Promise.resolve(),
        ).catch((err) => {
          this.logger.error(
            `Error in seller verification document retention job: ${err.message}`,
          );
        });
      },
      6 * 60 * 60 * 1000,
    );

    // Comparison events 180-day UTC retention cleanup every 24 hours (fallback when BullMQ offline)
    registerInterval(
      () => {
        runWithLock('worker:comparison-events-retention', 600, () =>
          this.comparisonEventsRetention
            ? this.comparisonEventsRetention.processRetentionCleanup()
            : Promise.resolve(),
        ).catch((err) => {
          this.logger.error(
            `Error in comparison events retention job: ${err.message}`,
          );
        });
      },
      24 * 60 * 60 * 1000,
    );
  }

  async onModuleDestroy() {
    for (const interval of this.intervals) {
      clearInterval(interval);
    }
    this.intervals = [];
    this.active = false;
    await this.maintenanceWorker?.close().catch(() => undefined);
    await this.maintenanceQueue?.close().catch(() => undefined);
    await Promise.allSettled(
      this.notificationWorkers.map((w) => w.close().catch(() => undefined)),
    );
    await Promise.allSettled(
      Object.values(this.notificationQueues).map((q) =>
        q?.close().catch(() => undefined),
      ),
    );
    this.notificationWorkers = [];
    this.notificationQueues = {};
  }

  /**
   * Health probe verifying background workers active status.
   */
  isHealthy(): boolean {
    return (
      this.active &&
      (this.intervals.length > 0 || this.maintenanceWorker !== null)
    );
  }

  /**
   * Enqueues an async notification dispatch into the appropriate isolated BullMQ queue
   * (critical, standard, or campaigns).
   *
   * When `allowDirectFallback` is false (Outbox -> BullMQ handoff), unavailability of
   * Redis/BullMQ throws an error so the Outbox preserves the event as PENDING until recovery.
   */
  async enqueueNotification(
    job: PushNotificationJobData,
    options?: { allowDirectFallback?: boolean },
  ): Promise<boolean> {
    const allowDirectFallback = options?.allowDirectFallback ?? true;
    const tier: 'critical' | 'standard' | 'campaigns' =
      job.priority === 'CRITICAL' || job.category === 'SECURITY'
        ? 'critical'
        : job.category === 'MARKETING' || !!job.campaignId
          ? 'campaigns'
          : 'standard';

    const targetQueue = this.notificationQueues[tier];
    if (!targetQueue) {
      if (!allowDirectFallback) {
        throw new Error(
          `BullMQ notification queue (${tier}) is unavailable; preserving outbox event for retry`,
        );
      }
      return this.notificationProcessor.processNotificationJob(job);
    }

    const attempts = tier === 'critical' ? 5 : tier === 'standard' ? 4 : 3;
    const delay =
      tier === 'critical' ? 15_000 : tier === 'standard' ? 30_000 : 60_000;
    try {
      await targetQueue.add(`push:${tier}`, job, {
        jobId: job.idempotencyKey ? `notif:${job.idempotencyKey}` : undefined,
        attempts,
        backoff: { type: 'exponential', delay },
        removeOnComplete: 200,
        removeOnFail: 500,
      });
      return true;
    } catch (err: any) {
      if (!allowDirectFallback) {
        throw new Error(
          `Failed to enqueue notification on ${tier} queue: ${err?.message || err}`,
        );
      }
      this.logger.warn(
        `Failed to enqueue notification on ${tier} queue (${err?.message}); falling back to direct dispatch.`,
      );
      return this.notificationProcessor.processNotificationJob(job);
    }
  }
}
