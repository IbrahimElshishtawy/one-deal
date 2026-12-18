import {
  Injectable,
  Logger,
  OnModuleDestroy,
  OnModuleInit,
  Optional,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Queue, Worker } from 'bullmq';
import * as crypto from 'crypto';
import * as fs from 'fs/promises';
import * as path from 'path';
import { PrismaService } from '../../core/database/prisma.service';
import { RedisService } from '../../core/redis/redis.service';
import {
  IMMUTABLE_CACHE_CONTROL,
  ImageOptimizationService,
} from './image-optimization.service';

export const IMAGE_OPTIMIZATION_QUEUE_NAME = 'marketspace-image-optimization';

export interface ImageOptimizationJobData {
  storageKey: string;
  declaredMime?: string;
  mediaId?: string | null;
  category?: string;
  isLocalCms?: boolean;
}

export interface StorageIOAdapter {
  downloadBuffer(storageKey: string, isLocalCms?: boolean): Promise<Buffer | null>;
  uploadVariantBuffer(
    storageKey: string,
    buffer: Buffer,
    contentType: string,
    cacheControl: string,
    isLocalCms?: boolean,
  ): Promise<string>;
  getPublicDomain(): string;
}

/**
 * Asynchronous, idempotent, retryable BullMQ queue & worker for generating
 * responsive image variants (WebP, AVIF, JPEG fallback) without blocking HTTP
 * upload or product creation handlers.
 */
@Injectable()
export class ImageOptimizationQueueService
  implements OnModuleInit, OnModuleDestroy
{
  private readonly logger = new Logger(ImageOptimizationQueueService.name);
  private queue: Queue<ImageOptimizationJobData> | null = null;
  private worker: Worker<ImageOptimizationJobData> | null = null;
  private storageAdapter: StorageIOAdapter | null = null;
  private readonly inFlightKeys = new Set<string>();

  constructor(
    private readonly optimizationService: ImageOptimizationService,
    private readonly prisma: PrismaService,
    @Optional() private readonly redisService?: RedisService,
    @Optional() private readonly configService?: ConfigService,
  ) {}

  registerStorageAdapter(adapter: StorageIOAdapter): void {
    this.storageAdapter = adapter;
  }

  async onModuleInit(): Promise<void> {
    const workersEnabled =
      this.configService?.get<boolean>('ENABLE_WORKERS', true) ?? true;
    const nodeEnv = this.configService?.get<string>('NODE_ENV', 'development');
    if (!workersEnabled || nodeEnv === 'test') {
      return;
    }

    if (!this.redisService?.isQueueClientConnected()) {
      this.logger.log(
        '[ImageOptimizationQueue] Redis queue offline; async jobs will run via deduplicated background micro-tasks.',
      );
      return;
    }

    try {
      const connection = this.redisService.getQueueConnectionOptions();
      this.queue = new Queue<ImageOptimizationJobData>(
        IMAGE_OPTIMIZATION_QUEUE_NAME,
        {
          connection,
          defaultJobOptions: {
            attempts: 3,
            backoff: { type: 'exponential', delay: 2000 },
            removeOnComplete: { count: 200 },
            removeOnFail: { count: 200 },
          },
        },
      );

      this.queue.on('error', (err) => {
        this.logger.error(
          `[ImageOptimizationQueue] Queue error: ${err?.message || err}`,
        );
      });

      this.worker = new Worker<ImageOptimizationJobData>(
        IMAGE_OPTIMIZATION_QUEUE_NAME,
        async (job) => this.processJob(job.data),
        {
          connection,
          concurrency: 2,
        },
      );

      this.worker.on('failed', (job, err) => {
        this.logger.warn(
          `[ImageOptimizationQueue] Job ${job?.id} (${job?.data?.storageKey}) failed: ${err?.message || err}`,
        );
      });

      this.logger.log(
        `✅ BullMQ image optimization worker active on queue "${IMAGE_OPTIMIZATION_QUEUE_NAME}"`,
      );
    } catch (err: any) {
      this.logger.warn(
        `[ImageOptimizationQueue] Failed to initialize BullMQ worker (${err?.message || err}); falling back to in-process async tasks.`,
      );
    }
  }

  async onModuleDestroy(): Promise<void> {
    if (this.worker) {
      await this.worker.close().catch(() => {});
      this.worker = null;
    }
    if (this.queue) {
      await this.queue.close().catch(() => {});
      this.queue = null;
    }
  }

  /**
   * Computes a deterministic BullMQ jobId for idempotent deduplication.
   */
  static buildJobId(storageKey: string): string {
    const hash = crypto
      .createHash('sha256')
      .update(storageKey.trim())
      .digest('hex')
      .slice(0, 24);
    return `img-opt_${hash}`;
  }

  /**
   * Enqueues image variant generation asynchronously without blocking the caller.
   * Deduplicates identical storageKey requests.
   */
  async enqueueOptimization(
    data: ImageOptimizationJobData,
  ): Promise<{ enqueued: boolean; deduplicated: boolean; jobId: string }> {
    const jobId = ImageOptimizationQueueService.buildJobId(data.storageKey);

    if (this.queue) {
      const existing = await this.queue.getJob(jobId).catch(() => null);
      if (existing) {
        const state = await existing.getState().catch(() => 'unknown');
        if (
          state === 'active' ||
          state === 'waiting' ||
          state === 'delayed' ||
          state === 'completed'
        ) {
          return { enqueued: false, deduplicated: true, jobId };
        }
      }

      await this.queue.add('optimize-image', data, { jobId });
      return { enqueued: true, deduplicated: false, jobId };
    }

    // Fallback when BullMQ/Redis is offline (e.g. local dev without Redis)
    if (this.inFlightKeys.has(jobId)) {
      return { enqueued: false, deduplicated: true, jobId };
    }

    const nodeEnv = this.configService?.get<string>('NODE_ENV', 'development');
    if (nodeEnv === 'test') {
      return { enqueued: true, deduplicated: false, jobId };
    }

    this.inFlightKeys.add(jobId);
    setImmediate(() => {
      this.processJob(data)
        .catch((err) => {
          this.logger.warn(
            `[ImageOptimizationQueue] Background fallback failed for ${data.storageKey}: ${err?.message || err}`,
          );
        })
        .finally(() => {
          this.inFlightKeys.delete(jobId);
        });
    });

    return { enqueued: true, deduplicated: false, jobId };
  }

  /**
   * Executes image optimization for a single storage key.
   * Safe to retry; idempotent because variant keys are deterministic.
   */
  async processJob(data: ImageOptimizationJobData): Promise<{
    processed: boolean;
    variantCount: number;
    thumbnailUrl: string | null;
  }> {
    const buffer = await this.loadSourceBuffer(
      data.storageKey,
      data.isLocalCms,
    );
    if (!buffer) {
      this.logger.warn(
        `[ImageOptimizationQueue] Source object not found for ${data.storageKey}; skipping.`,
      );
      return { processed: false, variantCount: 0, thumbnailUrl: null };
    }

    const result = await this.optimizationService.generateVariants({
      buffer,
      storageKey: data.storageKey,
      declaredMime: data.declaredMime,
      category: data.category,
    });

    let thumbnailUrl: string | null = null;
    for (const variant of result.variants) {
      const publicUrl = await this.storeVariantBuffer(
        variant.storageKey,
        variant.buffer,
        variant.contentType,
        data.isLocalCms,
      );
      if (variant.storageKey === result.primaryWebpVariantKey) {
        thumbnailUrl = publicUrl;
      }
    }

    if (data.mediaId && thumbnailUrl) {
      try {
        await this.prisma.listingMedia.update({
          where: { id: data.mediaId },
          data: {
            thumbnailUrl,
            processingStatus: 'ready',
          },
        });
      } catch (err: any) {
        this.logger.warn(
          `[ImageOptimizationQueue] Could not update ListingMedia ${data.mediaId}: ${err?.message || err}`,
        );
      }
    }

    return {
      processed: true,
      variantCount: result.variants.length,
      thumbnailUrl,
    };
  }

  private async loadSourceBuffer(
    storageKey: string,
    isLocalCms?: boolean,
  ): Promise<Buffer | null> {
    if (this.storageAdapter) {
      return this.storageAdapter.downloadBuffer(storageKey, isLocalCms);
    }
    if (isLocalCms) {
      const relativePath = storageKey.replace(/^\/+/, '');
      const diskPath = path.resolve(process.cwd(), 'public', relativePath);
      try {
        return await fs.readFile(diskPath);
      } catch {
        return null;
      }
    }
    return null;
  }

  private async storeVariantBuffer(
    variantStorageKey: string,
    buffer: Buffer,
    contentType: string,
    isLocalCms?: boolean,
  ): Promise<string> {
    if (this.storageAdapter) {
      return this.storageAdapter.uploadVariantBuffer(
        variantStorageKey,
        buffer,
        contentType,
        IMMUTABLE_CACHE_CONTROL,
        isLocalCms,
      );
    }

    const relativePath = variantStorageKey.replace(/^\/+/, '');
    const diskPath = path.resolve(process.cwd(), 'public', relativePath);
    await fs.mkdir(path.dirname(diskPath), { recursive: true });
    await fs.writeFile(diskPath, buffer);
    return `/${relativePath}`;
  }
}
