import { Injectable, Logger } from '@nestjs/common';
import { PrismaService } from '../core/database/prisma.service';

export const COMPARISON_EVENTS_RETENTION_DAYS = 180;
export const COMPARISON_RETENTION_BATCH_SIZE = 500;
export const COMPARISON_RETENTION_MAX_BATCHES_PER_RUN = 20;

/**
 * Computes the explicit UTC cutoff date string (YYYY-MM-DD) for 180-day retention.
 * Independent of PostgreSQL session timezone.
 */
export function computeUtcRetentionCutoffDate(
  now: Date = new Date(),
  retentionDays: number = COMPARISON_EVENTS_RETENTION_DAYS,
): string {
  const cutoffMs =
    Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()) -
    retentionDays * 24 * 60 * 60 * 1000;
  return new Date(cutoffMs).toISOString().slice(0, 10);
}

@Injectable()
export class ComparisonEventsRetentionProcessor {
  private readonly logger = new Logger(ComparisonEventsRetentionProcessor.name);

  constructor(private readonly prisma: PrismaService) {}

  /**
   * Deletes expired listing_comparison_events older than 180 UTC days
   * in bounded batches so production tables are never locked by an unbounded DELETE.
   * Safe to retry on failure.
   */
  async processRetentionCleanup(options?: {
    now?: Date;
    retentionDays?: number;
    batchSize?: number;
    maxBatches?: number;
  }): Promise<{
    cutoffDateUtc: string;
    totalDeleted: number;
    batchesExecuted: number;
    hasMore: boolean;
  }> {
    const retentionDays =
      options?.retentionDays ?? COMPARISON_EVENTS_RETENTION_DAYS;
    const batchSize = Math.max(
      1,
      Math.min(5000, options?.batchSize ?? COMPARISON_RETENTION_BATCH_SIZE),
    );
    const maxBatches = Math.max(
      1,
      Math.min(100, options?.maxBatches ?? COMPARISON_RETENTION_MAX_BATCHES_PER_RUN),
    );
    const cutoffDateUtc = computeUtcRetentionCutoffDate(
      options?.now ?? new Date(),
      retentionDays,
    );

    let totalDeleted = 0;
    let batchesExecuted = 0;
    let hasMore = false;

    for (let batch = 0; batch < maxBatches; batch++) {
      const deleted = await this.prisma.$executeRaw`
        DELETE FROM "listing_comparison_events"
        WHERE "id" IN (
          SELECT "id"
          FROM "listing_comparison_events"
          WHERE "compared_day" < ${cutoffDateUtc}::date
          ORDER BY "compared_day" ASC
          LIMIT ${batchSize}
        )
      `;
      const deletedCount = Number(deleted || 0);
      batchesExecuted += 1;
      totalDeleted += deletedCount;

      if (deletedCount < batchSize) {
        hasMore = false;
        break;
      }
      hasMore = true;
    }

    if (totalDeleted > 0) {
      this.logger.log(
        `Comparison events retention cleanup deleted ${totalDeleted} rows older than ${cutoffDateUtc} UTC (${batchesExecuted} batches, hasMore=${hasMore}).`,
      );
    }

    return {
      cutoffDateUtc,
      totalDeleted,
      batchesExecuted,
      hasMore,
    };
  }
}
