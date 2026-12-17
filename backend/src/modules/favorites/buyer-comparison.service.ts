import {
  BadRequestException,
  HttpException,
  HttpStatus,
  Injectable,
  Logger,
  Optional,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';
import { PrismaService } from '../../core/database/prisma.service';
import { RedisService } from '../../core/redis/redis.service';

export interface ComparisonHmacConfig {
  secret: string;
  keyVersion: number;
  previousSecret?: string;
  previousKeyVersion?: number;
  nextSecret?: string;
  nextKeyVersion?: number;
}

const COMPARE_RATE_LIMIT_MAX = 30;
const COMPARE_RATE_LIMIT_WINDOW_SECONDS = 60;

/**
 * Computes a deterministic signed 64-bit BigInt advisory lock key in memory
 * from (userId, comparisonKey, comparedDayUtc).
 *
 * Crucially, this lock key is independent of ANALYTICS_HMAC_SECRET / keyVersion,
 * so concurrent requests hitting instances running current (v2) and previous (v1)
 * HMAC keys serialize on the exact same PostgreSQL transaction advisory lock
 * without ever persisting raw userId to the database.
 */
export function computeComparisonAdvisoryLockKey(
  userId: string,
  comparisonKey: string,
  comparedDayUtc: string,
): bigint {
  const digest = crypto
    .createHash('sha256')
    .update(`cmp-lock:${userId}:${comparisonKey}:${comparedDayUtc}`)
    .digest();
  return digest.readBigInt64BE(0);
}

export function computeComparisonSetKey(listingIds: string[]): string {
  const sorted = [...new Set(listingIds)].sort();
  return crypto.createHash('sha256').update(sorted.join(':')).digest('hex');
}

export function computeViewerHmac(secret: string, userId: string): string {
  return crypto
    .createHmac('sha256', secret)
    .update(`u:${userId}`)
    .digest('hex');
}

export function getUtcDayString(now: Date = new Date()): string {
  return now.toISOString().slice(0, 10);
}

@Injectable()
export class BuyerComparisonService {
  private readonly logger = new Logger(BuyerComparisonService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly configService: ConfigService,
    @Optional() private readonly redis?: RedisService,
  ) {}

  private resolveHmacConfig(
    override?: ComparisonHmacConfig,
  ): ComparisonHmacConfig | null {
    if (override) {
      return override;
    }

    const secret = this.configService
      .get<string>('ANALYTICS_HMAC_SECRET')
      ?.trim();
    const rawVersion = this.configService.get<string | number>(
      'ANALYTICS_HMAC_KEY_VERSION',
    );
    const keyVersion = Math.max(1, Number(rawVersion || 1) || 1);

    if (!secret) {
      return null;
    }

    const previousSecret = this.configService
      .get<string>('ANALYTICS_HMAC_PREVIOUS_SECRET')
      ?.trim();
    const rawPrevVersion = this.configService.get<string | number>(
      'ANALYTICS_HMAC_PREVIOUS_KEY_VERSION',
    );
    const previousKeyVersion = previousSecret
      ? Math.max(1, Number(rawPrevVersion || Math.max(1, keyVersion - 1)) || 1)
      : undefined;

    const nextSecret = this.configService
      .get<string>('ANALYTICS_HMAC_NEXT_SECRET')
      ?.trim();
    const rawNextVersion = this.configService.get<string | number>(
      'ANALYTICS_HMAC_NEXT_KEY_VERSION',
    );
    const nextKeyVersion = nextSecret
      ? Math.max(1, Number(rawNextVersion || keyVersion + 1) || 1)
      : undefined;

    return {
      secret,
      keyVersion,
      previousSecret: previousSecret || undefined,
      previousKeyVersion,
      nextSecret: nextSecret || undefined,
      nextKeyVersion,
    };
  }

  /**
   * Compares 2 to 4 live listings side-by-side with category-specific fields.
   * Deduplicates input IDs before validating count, reports unavailable IDs,
   * enforces 30 req/min/user Redis rate limiting, and records daily comparison-set
   * analytics events without ever failing the buyer response on analytics errors.
   */
  async compareListings(
    userId: string,
    rawListingIds: string[],
    hmacOverride?: ComparisonHmacConfig,
  ) {
    const uniqueIds = [...new Set(rawListingIds)];
    if (uniqueIds.length < 2 || uniqueIds.length > 4) {
      throw new BadRequestException(
        'Comparison requires between 2 and 4 distinct listing IDs',
      );
    }

    // Enforce 30 requests per minute per authenticated user
    if (this.redis) {
      const rateKey = `compare:rl:${userId}`;
      const rateResult = await this.redis.checkRateLimit(
        rateKey,
        COMPARE_RATE_LIMIT_MAX,
        COMPARE_RATE_LIMIT_WINDOW_SECONDS,
      );
      if (!rateResult.allowed) {
        throw new HttpException(
          {
            statusCode: HttpStatus.TOO_MANY_REQUESTS,
            message:
              'Comparison rate limit exceeded (30 requests per minute). Please try again shortly.',
            code: 'COMPARE_RATE_LIMIT_EXCEEDED',
            retryAfterSeconds: rateResult.resetSeconds,
          },
          HttpStatus.TOO_MANY_REQUESTS,
        );
      }
    }

    const [listings, userFavorites] = await Promise.all([
      this.prisma.listing.findMany({
        where: {
          id: { in: uniqueIds },
          deletedAt: null,
          publicationStatus: 'published',
          moderationStatus: 'approved',
        },
        include: {
          media: {
            where: { mediaType: 'image' },
            orderBy: { sortOrder: 'asc' },
          },
          category: {
            select: {
              id: true,
              slug: true,
              nameAr: true,
              nameEn: true,
              parentId: true,
              fields: {
                where: { isActive: true },
                orderBy: { sortOrder: 'asc' },
                select: {
                  fieldKey: true,
                  labelAr: true,
                  labelEn: true,
                  fieldType: true,
                },
              },
            },
          },
          area: {
            include: {
              city: { include: { governorate: true } },
            },
          },
          account: {
            select: {
              id: true,
              displayName: true,
              accountType: true,
              verificationStatus: true,
            },
          },
          normalizedAttributes: {
            select: {
              attributeKey: true,
              valueText: true,
              valueNumber: true,
              valueBoolean: true,
              valueDate: true,
              valueArray: true,
              unit: true,
            },
          },
        },
      }),
      this.prisma.favorite.findMany({
        where: { userId, listingId: { in: uniqueIds } },
        select: {
          listingId: true,
          interestStatus: true,
        },
      }),
    ]);

    const listingById = new Map(listings.map((l) => [l.id, l]));
    const favByListingId = new Map(userFavorites.map((f) => [f.listingId, f]));

    const unavailableIds: string[] = [];
    const availableOrdered: typeof listings = [];

    for (const id of uniqueIds) {
      const found = listingById.get(id);
      if (!found) {
        unavailableIds.push(id);
      } else {
        availableOrdered.push(found);
      }
    }

    // Collect union of category-specific field definitions across compared listings
    const fieldDefMap = new Map<
      string,
      { fieldKey: string; labelAr: string; labelEn: string; fieldType: string }
    >();
    for (const l of availableOrdered) {
      for (const field of l.category.fields) {
        if (!fieldDefMap.has(field.fieldKey)) {
          fieldDefMap.set(field.fieldKey, field);
        }
      }
    }

    const items = availableOrdered.map((l) => {
      const fav = favByListingId.get(l.id);
      const rawAttrs =
        l.attributes && typeof l.attributes === 'object'
          ? (l.attributes as Record<string, unknown>)
          : {};

      const mergedAttributes: Record<string, unknown> = { ...rawAttrs };
      for (const na of l.normalizedAttributes) {
        if (mergedAttributes[na.attributeKey] === undefined) {
          const val =
            na.valueText ??
            (na.valueNumber !== null ? Number(na.valueNumber) : null) ??
            na.valueBoolean ??
            na.valueDate?.toISOString() ??
            na.valueArray;
          if (val !== null && val !== undefined) {
            mergedAttributes[na.attributeKey] = na.unit
              ? `${val} ${na.unit}`
              : val;
          }
        }
      }

      return {
        id: l.id,
        title: l.title,
        price: Number(l.price),
        currency: l.currency,
        listingKind: l.listingKind,
        availabilityStatus: l.availabilityStatus,
        isAvailable: l.availabilityStatus === 'available',
        category: {
          id: l.category.id,
          slug: l.category.slug,
          nameAr: l.category.nameAr,
          nameEn: l.category.nameEn,
          parentId: l.category.parentId,
        },
        governorateName: l.area.city.governorate.nameAr,
        governorateNameEn: l.area.city.governorate.nameEn,
        cityName: l.area.city.nameAr,
        areaName: l.area.nameAr,
        primaryImageUrl: l.media[0]?.publicUrl ?? null,
        sellerName: l.account.displayName,
        sellerType: l.account.accountType,
        isVerifiedSeller: l.account.verificationStatus === 'approved',
        isFavorite: Boolean(fav),
        interestStatus: fav?.interestStatus ?? null,
        attributes: mergedAttributes,
        createdAt: l.createdAt,
        refreshedAt: l.refreshedAt,
      };
    });

    // Record daily comparison-set analytics only when >= 2 valid listings exist
    if (availableOrdered.length >= 2) {
      await this.recordDailyComparisonSetEvents(
        userId,
        availableOrdered.map((l) => l.id),
        new Date(),
        hmacOverride,
      );
    }

    return {
      items,
      unavailableIds,
      attributeDefinitions: Array.from(fieldDefMap.values()),
      meta: {
        requestedCount: uniqueIds.length,
        availableCount: items.length,
        unavailableCount: unavailableIds.length,
      },
    };
  }

  /**
   * Records daily comparison-set deduplicated events using keyed HMAC pseudonymization
   * and a PostgreSQL transaction-level advisory lock (pg_advisory_xact_lock) whose key
   * is stable across HMAC key rotations.
   *
   * Never throws into the buyer comparison response if analytics recording fails.
   */
  async recordDailyComparisonSetEvents(
    userId: string,
    listingIds: string[],
    now: Date = new Date(),
    hmacOverride?: ComparisonHmacConfig,
  ): Promise<{ recorded: number; skippedReason?: string }> {
    const hmacConfig = this.resolveHmacConfig(hmacOverride);
    if (!hmacConfig) {
      this.logger.warn(
        'ANALYTICS_HMAC_SECRET is not configured; skipping comparison event recording.',
      );
      return { recorded: 0, skippedReason: 'HMAC_SECRET_NOT_CONFIGURED' };
    }

    const sortedIds = [...new Set(listingIds)].sort();
    if (sortedIds.length < 2) {
      return { recorded: 0, skippedReason: 'INSUFFICIENT_LISTINGS' };
    }

    const comparedDayUtc = getUtcDayString(now);
    const comparisonKey = computeComparisonSetKey(sortedIds);
    const currentViewerHash = computeViewerHmac(hmacConfig.secret, userId);
    const previousViewerHash = hmacConfig.previousSecret
      ? computeViewerHmac(hmacConfig.previousSecret, userId)
      : null;
    const nextViewerHash = hmacConfig.nextSecret
      ? computeViewerHmac(hmacConfig.nextSecret, userId)
      : null;
    const lockKey = computeComparisonAdvisoryLockKey(
      userId,
      comparisonKey,
      comparedDayUtc,
    );

    try {
      const recorded = await this.prisma.$transaction(
        async (tx) => {
          // Bound lock wait so a contention spike never blocks API threads
          await tx.$executeRawUnsafe(`SET LOCAL lock_timeout = '2000ms'`);
          await tx.$executeRaw`SELECT pg_advisory_xact_lock(${lockKey}::bigint)`;

          let insertedCount = 0;
          for (const listingId of sortedIds) {
            const count = await tx.$executeRaw`
              INSERT INTO "listing_comparison_events" (
                "id",
                "listing_id",
                "viewer_hash",
                "comparison_key",
                "key_version",
                "compared_day"
              )
              SELECT
                gen_random_uuid(),
                ${listingId}::uuid,
                ${currentViewerHash},
                ${comparisonKey},
                ${hmacConfig.keyVersion}::smallint,
                ${comparedDayUtc}::date
              WHERE NOT EXISTS (
                SELECT 1
                FROM "listing_comparison_events"
                WHERE "listing_id" = ${listingId}::uuid
                  AND "comparison_key" = ${comparisonKey}
                  AND "compared_day" = ${comparedDayUtc}::date
                  AND (
                    ("viewer_hash" = ${currentViewerHash} AND "key_version" = ${hmacConfig.keyVersion}::smallint)
                    OR (
                      ${previousViewerHash}::varchar IS NOT NULL
                      AND "viewer_hash" = ${previousViewerHash}::varchar
                      AND "key_version" = ${hmacConfig.previousKeyVersion ?? 0}::smallint
                    )
                    OR (
                      ${nextViewerHash}::varchar IS NOT NULL
                      AND "viewer_hash" = ${nextViewerHash}::varchar
                      AND "key_version" = ${hmacConfig.nextKeyVersion ?? 0}::smallint
                    )
                  )
              )
              ON CONFLICT ("listing_id", "viewer_hash", "comparison_key", "compared_day", "key_version")
              DO NOTHING
            `;
            insertedCount += Number(count || 0);
          }

          return insertedCount;
        },
        { timeout: 5000 },
      );

      return { recorded };
    } catch (err: any) {
      this.logger.warn(
        `Comparison event recording failed safely (buyer response unaffected): ${err?.message || err}`,
      );
      return { recorded: 0, skippedReason: 'DB_ERROR_OR_LOCK_TIMEOUT' };
    }
  }
}
