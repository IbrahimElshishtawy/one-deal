import { BadRequestException, Injectable } from '@nestjs/common';
import * as crypto from 'crypto';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../../core/database/prisma.service';
import { RedisService } from '../../../core/redis/redis.service';
import { ULE_SHARED_SECTION_SLUG } from '../constants/ule-sections.constant';
import {
  UleRecommendationsQueryDto,
  UleSearchQueryDto,
} from '../dto/ule-discovery.dto';

@Injectable()
export class UleDiscoveryService {
  private static readonly SEARCH_CACHE_TTL = 45;
  private static readonly RECO_CACHE_TTL = 60;

  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
  ) {}

  /**
   * Returns published, filterable ULE attribute definitions for a section.
   */
  async getSectionFilters(sectionSlug: string) {
    const cacheKey = `ule:discovery:filters:${sectionSlug}`;
    return this.redis.getOrSet(cacheKey, 300, () =>
      this.prisma.uleAttributeDefinition.findMany({
        where: {
          sectionSlug: { in: [sectionSlug, ULE_SHARED_SECTION_SLUG] },
          isActive: true,
          isFilterable: true,
        },
        select: {
          id: true,
          key: true,
          labelAr: true,
          labelEn: true,
          dataType: true,
          unit: true,
          allowedValuesJson: true,
          sortOrder: true,
        },
        orderBy: [{ sortOrder: 'asc' }, { key: 'asc' }],
      }),
    );
  }

  /**
   * Universal Search across all 6 sections with strict visibility enforcement,
   * parameterized Prisma queries (SQL-injection safe), bounded pagination (max 50),
   * and validated dynamic attribute filtering.
   */
  async searchListings(dto: UleSearchQueryDto) {
    const page = Math.min(100, Math.max(1, dto.page ?? 1));
    const limit = Math.min(50, Math.max(1, dto.limit ?? 20));
    const skip = (page - 1) * limit;

    const parsedAttrFilters = await this.parseAndValidateAttributeFilters(
      dto.sectionSlug,
      dto.attributesJson,
    );

    const cacheFingerprint = crypto
      .createHash('sha1')
      .update(
        JSON.stringify({
          s: dto.sectionSlug ?? 'all',
          q: dto.q?.trim().toLowerCase() ?? '',
          g: dto.governorateName ?? '',
          c: dto.cityName ?? '',
          min: dto.minPrice ?? null,
          max: dto.maxPrice ?? null,
          sort: dto.sortBy ?? 'relevance',
          attrs: parsedAttrFilters,
          page,
          limit,
        }),
      )
      .digest('hex');

    const cacheKey = `ule:search:v1:${dto.sectionSlug ?? 'all'}:${cacheFingerprint}`;

    return this.redis.getOrSet(cacheKey, UleDiscoveryService.SEARCH_CACHE_TTL, async () => {
      const where: Prisma.ListingWhereInput = {
        moderationStatus: 'approved',
        publicationStatus: 'published',
        availabilityStatus: 'available',
        isAdminSuspended: false,
        deletedAt: null,
      };

      if (dto.sectionSlug) {
        where.category = {
          OR: [
            { slug: dto.sectionSlug },
            { parent: { slug: dto.sectionSlug } },
          ],
        };
      }

      if (dto.q?.trim()) {
        const term = dto.q.trim();
        where.OR = [
          { title: { contains: term, mode: 'insensitive' } },
          { description: { contains: term, mode: 'insensitive' } },
        ];
      }

      if (dto.governorateName?.trim()) {
        where.governorateName = {
          equals: dto.governorateName.trim(),
          mode: 'insensitive',
        };
      }
      if (dto.cityName?.trim()) {
        where.cityName = {
          equals: dto.cityName.trim(),
          mode: 'insensitive',
        };
      }

      if (dto.minPrice !== undefined || dto.maxPrice !== undefined) {
        where.price = {
          ...(dto.minPrice !== undefined ? { gte: dto.minPrice } : {}),
          ...(dto.maxPrice !== undefined ? { lte: dto.maxPrice } : {}),
        };
      }

      // Apply validated dynamic attribute filters via indexed `ListingAttribute`
      if (Object.keys(parsedAttrFilters).length > 0) {
        where.AND = Object.entries(parsedAttrFilters).map(([key, val]) => {
          if (typeof val === 'number') {
            return {
              normalizedAttributes: {
                some: { attributeKey: key, valueNumber: val },
              },
            };
          }
          if (typeof val === 'boolean') {
            return {
              normalizedAttributes: {
                some: { attributeKey: key, valueBoolean: val },
              },
            };
          }
          return {
            normalizedAttributes: {
              some: {
                attributeKey: key,
                valueText: { equals: String(val), mode: 'insensitive' },
              },
            },
          };
        });
      }

      const orderBy: Prisma.ListingOrderByWithRelationInput[] =
        switchOrderBy(dto.sortBy);

      const [items, total] = await Promise.all([
        this.prisma.listing.findMany({
          where,
          select: {
            id: true,
            title: true,
            price: true,
            currency: true,
            listingKind: true,
            governorateName: true,
            cityName: true,
            viewsCount: true,
            isPinned: true,
            createdAt: true,
            category: {
              select: { id: true, slug: true, nameAr: true, nameEn: true },
            },
            media: {
              where: { isPrimary: true },
              select: { publicUrl: true, thumbnailUrl: true },
              take: 1,
            },
          },
          orderBy,
          skip,
          take: limit,
        }),
        this.prisma.listing.count({ where }),
      ]);

      return {
        items: items.map((item) => ({
          id: item.id,
          title: item.title,
          price: Number(item.price),
          currency: item.currency,
          listingKind: item.listingKind,
          governorateName: item.governorateName,
          cityName: item.cityName,
          viewsCount: item.viewsCount,
          isPinned: item.isPinned,
          category: item.category,
          thumbnailUrl:
            item.media[0]?.thumbnailUrl ?? item.media[0]?.publicUrl ?? null,
        })),
        pagination: {
          page,
          limit,
          total,
          totalPages: Math.ceil(total / limit),
        },
      };
    });
  }

  /**
   * Bounded Recommendation Engine with deterministic fallback (never fabricates personalization).
   */
  async getRecommendations(
    dto: UleRecommendationsQueryDto,
    userId?: string | null,
  ) {
    const limit = Math.min(30, Math.max(1, dto.limit ?? 10));
    const mode = dto.mode ?? 'trending';

    // Recently viewed is user-specific (never placed in shared public cache)
    if (mode === 'recently_viewed' && userId) {
      const recentRows = await this.prisma.userRecentlyViewed.findMany({
        where: {
          userId,
          ...(dto.sectionSlug ? { sectionSlug: dto.sectionSlug } : {}),
        },
        orderBy: { viewedAt: 'desc' },
        take: limit,
        select: { listingId: true },
      });

      const ids = recentRows.map((r) => r.listingId);
      if (ids.length > 0) {
        const listings = await this.prisma.listing.findMany({
          where: {
            id: { in: ids },
            moderationStatus: 'approved',
            publicationStatus: 'published',
            availabilityStatus: 'available',
            isAdminSuspended: false,
            deletedAt: null,
          },
          select: {
            id: true,
            title: true,
            price: true,
            currency: true,
            listingKind: true,
            cityName: true,
            governorateName: true,
            media: {
              where: { isPrimary: true },
              select: { publicUrl: true, thumbnailUrl: true },
              take: 1,
            },
          },
          take: limit,
        });
        return {
          mode: 'recently_viewed',
          personalized: true,
          items: listings.map((item) => ({
            id: item.id,
            title: item.title,
            price: Number(item.price),
            currency: item.currency,
            listingKind: item.listingKind,
            cityName: item.cityName,
            governorateName: item.governorateName,
            thumbnailUrl:
              item.media[0]?.thumbnailUrl ?? item.media[0]?.publicUrl ?? null,
          })),
        };
      }
    }

    // Deterministic non-personalized ranking fallback (cached per section + mode + location)
    const cacheKey = `ule:reco:v1:${dto.sectionSlug ?? 'all'}:${mode}:${dto.governorateName ?? 'any'}:${limit}`;
    return this.redis.getOrSet(cacheKey, UleDiscoveryService.RECO_CACHE_TTL, async () => {
      const where: Prisma.ListingWhereInput = {
        moderationStatus: 'approved',
        publicationStatus: 'published',
        availabilityStatus: 'available',
        isAdminSuspended: false,
        deletedAt: null,
        ...(dto.sectionSlug
          ? {
              category: {
                OR: [
                  { slug: dto.sectionSlug },
                  { parent: { slug: dto.sectionSlug } },
                ],
              },
            }
          : {}),
        ...(mode === 'featured' ? { isPinned: true } : {}),
        ...(mode === 'location_popular' && dto.governorateName
          ? {
              governorateName: {
                equals: dto.governorateName.trim(),
                mode: 'insensitive',
              },
            }
          : {}),
      };

      const orderBy: Prisma.ListingOrderByWithRelationInput[] =
        mode === 'new_arrivals'
          ? [{ createdAt: 'desc' }]
          : [{ isPinned: 'desc' }, { viewsCount: 'desc' }, { refreshedAt: 'desc' }];

      const items = await this.prisma.listing.findMany({
        where,
        select: {
          id: true,
          title: true,
          price: true,
          currency: true,
          listingKind: true,
          cityName: true,
          governorateName: true,
          media: {
            where: { isPrimary: true },
            select: { publicUrl: true, thumbnailUrl: true },
            take: 1,
          },
        },
        orderBy,
        take: limit,
      });

      return {
        mode: mode === 'recently_viewed' ? 'trending_fallback' : mode,
        personalized: false,
        items: items.map((item) => ({
          id: item.id,
          title: item.title,
          price: Number(item.price),
          currency: item.currency,
          listingKind: item.listingKind,
          cityName: item.cityName,
          governorateName: item.governorateName,
          thumbnailUrl:
            item.media[0]?.thumbnailUrl ?? item.media[0]?.publicUrl ?? null,
        })),
      };
    });
  }

  /**
   * Real Admin Discovery Analytics (no fabricated metrics).
   */
  async getDiscoveryAnalytics() {
    const [totalLiveListings, totalFilterableAttributes, recentViewEventsCount] =
      await Promise.all([
        this.prisma.listing.count({
          where: {
            moderationStatus: 'approved',
            publicationStatus: 'published',
            isAdminSuspended: false,
            deletedAt: null,
          },
        }),
        this.prisma.uleAttributeDefinition.count({
          where: { isActive: true, isFilterable: true },
        }),
        this.prisma.listingViewEvent.count(),
      ]);

    return {
      totalLiveListings,
      totalFilterableAttributes,
      totalListingViewEvents: recentViewEventsCount,
    };
  }

  private async parseAndValidateAttributeFilters(
    sectionSlug?: string,
    attributesJson?: string,
  ): Promise<Record<string, string | number | boolean>> {
    if (!attributesJson?.trim()) return {};

    let raw: unknown;
    try {
      raw = JSON.parse(attributesJson);
    } catch {
      throw new BadRequestException('Invalid attributesJson format.');
    }

    if (!raw || typeof raw !== 'object' || Array.isArray(raw)) {
      throw new BadRequestException('attributesJson must be a key-value JSON object.');
    }

    const entries = Object.entries(raw as Record<string, unknown>);
    if (entries.length === 0) return {};

    if (!sectionSlug) {
      throw new BadRequestException(
        'sectionSlug is required when filtering by dynamic attributes.',
      );
    }

    const allowedDefs = await this.getSectionFilters(sectionSlug);
    const allowedKeys = new Set(allowedDefs.map((d) => d.key));

    const validated: Record<string, string | number | boolean> = {};
    for (const [key, val] of entries) {
      if (!allowedKeys.has(key)) {
        throw new BadRequestException(
          `Filter attribute "${key}" is not allowed for section "${sectionSlug}".`,
        );
      }
      if (
        typeof val === 'string' ||
        typeof val === 'number' ||
        typeof val === 'boolean'
      ) {
        validated[key] = val;
      } else {
        throw new BadRequestException(
          `Invalid filter value type for attribute "${key}".`,
        );
      }
    }

    return validated;
  }
}

function switchOrderBy(
  sortBy?: string,
): Prisma.ListingOrderByWithRelationInput[] {
  switch (sortBy) {
    case 'newest':
      return [{ createdAt: 'desc' }];
    case 'price_asc':
      return [{ price: 'asc' }];
    case 'price_desc':
      return [{ price: 'desc' }];
    case 'popular':
      return [{ viewsCount: 'desc' }, { refreshedAt: 'desc' }];
    default:
      return [{ isPinned: 'desc' }, { priorityScore: 'desc' }, { refreshedAt: 'desc' }];
  }
}
