import { Injectable, Optional } from '@nestjs/common';
import * as crypto from 'crypto';
import { PrismaService } from '../../../core/database/prisma.service';
import { RedisService } from '../../../core/redis/redis.service';

@Injectable()
export class ListingsCacheService {
  constructor(
    private readonly prisma: PrismaService,
    @Optional() private readonly redis?: RedisService,
  ) {}

  /**
   * Authoritative batch price & availability snapshot for up to 50 listings.
   * Uses minimal column projection + short-TTL Redis caching to avoid N+1 client requests.
   */
  async getBatchPrices(ids: string[]) {
    const uniqueIds = Array.from(new Set(ids)).slice(0, 50);
    if (uniqueIds.length === 0) {
      return {
        generatedAt: new Date().toISOString(),
        priceFreshnessTtlSeconds: 60,
        items: [],
      };
    }

    const sortedKey = [...uniqueIds].sort().join(',');
    const feedVer = (await this.redis?.get<number>('listings:feed:ver')) ?? 0;
    const hash = crypto.createHash('sha1').update(sortedKey).digest('hex');
    const cacheKey = `listings:prices:v${feedVer}:${hash}`;

    const cached = await this.redis?.get<any>(cacheKey);
    if (cached) return cached;

    const rows = await this.prisma.listing.findMany({
      where: {
        id: { in: uniqueIds },
        publicationStatus: 'published',
        deletedAt: null,
      },
      select: {
        id: true,
        price: true,
        currency: true,
        availabilityStatus: true,
        updatedAt: true,
      },
    });

    const payload = {
      generatedAt: new Date().toISOString(),
      priceFreshnessTtlSeconds: 60,
      items: rows.map((row) => ({
        id: row.id,
        price: Number(row.price),
        currency: row.currency || 'EGP',
        availabilityStatus: row.availabilityStatus,
        updatedAt: row.updatedAt.toISOString(),
        version: row.updatedAt.getTime(),
      })),
    };

    await this.redis?.set(cacheKey, payload, 15);
    return payload;
  }

  async invalidateFeedCache(listingId?: string): Promise<void> {
    await Promise.all([
      this.redis?.incr?.('listings:feed:ver').catch(() => undefined),
      this.redis?.incr?.('home:feed:ver').catch(() => undefined),
      ...(listingId
        ? [
            this.redis
              ?.del?.(`listing:detail:v1:${listingId}`)
              .catch(() => undefined),
            this.redis
              ?.del?.(`ule:listing:details:${listingId}`)
              .catch(() => undefined),
          ]
        : []),
    ]);
  }

  async invalidateSellerStatsCache(
    ...userIds: Array<string | null | undefined>
  ): Promise<void> {
    if (!this.redis?.del) return;
    const unique = Array.from(
      new Set(userIds.filter((u): u is string => Boolean(u))),
    );
    await Promise.all(
      unique.map((uid) =>
        this.redis!.del(`seller:ads:stats:${uid}`).catch(() => undefined),
      ),
    );
  }
}
