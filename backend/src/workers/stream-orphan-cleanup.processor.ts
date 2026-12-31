import { Injectable, Logger } from '@nestjs/common';
import { PrismaService } from '../core/database/prisma.service';
import { CloudflareStreamService } from '../modules/reels/services/cloudflare-stream.service';

@Injectable()
export class StreamOrphanCleanupProcessor {
  private readonly logger = new Logger(StreamOrphanCleanupProcessor.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly cloudflareStream: CloudflareStreamService,
  ) {}

  async processOrphanStreamAssets(): Promise<{
    cleanedCount: number;
    skippedCount: number;
    errorCount: number;
  }> {
    let cleanedCount = 0;
    let skippedCount = 0;
    let errorCount = 0;

    try {
      // 1. Expire unattached upload sessions (> 24h old, not attached to an active Reel)
      const expiredSessions = await this.prisma.reelUploadSession.findMany({
        where: {
          status: { in: ['ISSUED', 'UPLOADED', 'PROCESSING', 'READY'] },
          expiresAt: { lte: new Date() },
        },
        select: { streamUid: true, id: true, accountId: true },
      });

      for (const session of expiredSessions) {
        // Safety: never delete if the stream is referenced by an active Reel via videoAsset
        const isReferencedByReel =
          (await this.prisma.reelVideoAsset.count({
            where: {
              streamUid: session.streamUid,
              reel: { deletedAt: null },
            },
          })) > 0;
        const isReferencedByListingMedia = await this.prisma.listingMedia.count({
          where: {
            mediaType: 'video',
            OR: [
              { storageKey: session.streamUid },
              { storageKey: `cloudflare-stream/${session.streamUid}` },
            ],
          },
        }) > 0;

        if (isReferencedByReel || isReferencedByListingMedia) {
          skippedCount++;
          this.logger.warn(
            `⚠️ [OrphanCleanup] Skipping stream ${session.streamUid} — referenced by active Reel or ListingMedia`,
          );
          continue;
        }

        // Attempt Cloudflare Stream deletion first
        const deletedFromProvider = await this.cloudflareStream.deleteStreamAsset(
          session.streamUid,
        );

        // Mark session as purged in DB
        await this.prisma.reelUploadSession.update({
          where: { id: session.id },
          data: { status: 'PURGED', purgedAt: new Date() },
        });

        if (deletedFromProvider) {
          cleanedCount++;
          this.logger.log(
            `✅ [OrphanCleanup] Deleted stream ${session.streamUid} and purged session`,
          );
        } else {
          this.logger.warn(
            `⚠️ [OrphanCleanup] Failed to delete stream ${session.streamUid} from provider`,
          );
          errorCount++;
        }
      }

      // 2. Delete orphan ReelVideoAsset records (no active Reel references)
      const orphanAssets = await this.prisma.reelVideoAsset.findMany({
        where: { reelId: null },
        select: { id: true, streamUid: true },
        take: 50,
      });

      for (const asset of orphanAssets) {
        const deletedFromProvider = await this.cloudflareStream.deleteStreamAsset(
          asset.streamUid,
        );

        await this.prisma.reelVideoAsset.delete({
          where: { id: asset.id },
        });

        if (deletedFromProvider) {
          cleanedCount++;
          this.logger.log(
            `✅ [OrphanCleanup] Deleted orphan stream ${asset.streamUid} and DB record`,
          );
        } else {
          this.logger.warn(
            `⚠️ [OrphanCleanup] Failed to delete stream ${asset.streamUid} from provider`,
          );
          errorCount++;
        }
      }

      this.logger.log(
        `[OrphanCleanup] Finished: cleaned=${cleanedCount}, skipped=${skippedCount}, errors=${errorCount}`,
      );
      return { cleanedCount, skippedCount, errorCount };
    } catch (err: any) {
      this.logger.error(
        `[OrphanCleanup] Fatal error: ${err?.message || err}`,
      );
      errorCount += 10; // conservative count
      return { cleanedCount: 0, skippedCount: 0, errorCount };
    }
  }
}