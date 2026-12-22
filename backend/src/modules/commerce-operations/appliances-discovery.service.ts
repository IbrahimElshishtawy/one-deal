import { Injectable, NotFoundException, Optional } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Prisma } from '@prisma/client';
import * as crypto from 'crypto';
import { PrismaService } from '../../core/database/prisma.service';
import { RedisService } from '../../core/redis/redis.service';
import { resolveCategoryDescendantIds } from '../../core/utils/category-hierarchy.util';
import {
  sanitizeAvatarUrl,
  sanitizeMediaList,
} from '../../core/utils/media-url.util';

export interface AppliancesDiscoveryQuery {
  subcategorySlug?: string;
  q?: string;
  condition?: string;
  minPrice?: number;
  maxPrice?: number;
  hasDiscount?: boolean;
  hasWarranty?: boolean;
  governorateId?: number;
  cityId?: number;
  preferredCategories?: string[];
  cursor?: string;
  limit?: number;
}

export interface DiscoveryCursorPayload {
  score: number;
  id: string;
}

export interface DiscoveryProductDto {
  id: string;
  title: string;
  description: string;
  price: number;
  originalPrice: number | null;
  discountPercent: number;
  currency: string;
  condition: string;
  availabilityStatus: string;
  categoryId: string;
  category: {
    id: string;
    slug: string;
    nameAr: string;
    nameEn: string;
    parentId: string | null;
  } | null;
  governorateName: string;
  cityName: string;
  areaName: string;
  primaryImageUrl: string | null;
  thumbnail: string | null;
  aspectRatio: number | null;
  media: any[];
  attributes: Record<string, any>;
  viewsCount: number;
  favoritesCount: number;
  sellerName: string;
  sellerType: string;
  sellerAvatarUrl: string | null;
  accountId: string | null;
  isVerified: boolean;
  isSponsored: boolean;
  discoveryScore: number;
  createdAt: Date;
  refreshedAt: Date;
}

@Injectable()
export class AppliancesDiscoveryService {
  static readonly SECTION_SLUG = 'home-appliances';
  private static readonly CACHE_TTL_SECONDS = 60;

  constructor(
    private readonly prisma: PrismaService,
    private readonly configService: ConfigService,
    @Optional() private readonly redis?: RedisService,
  ) {}

  /**
   * Resolves all category IDs belonging strictly to the Appliances & Decor section.
   */
  async resolveAppliancesCategoryIds(): Promise<string[]> {
    const root = await this.prisma.category.findFirst({
      where: {
        OR: [
          { slug: 'home-appliances' },
          { slug: 'home_appliances' },
          { slug: 'appliances-decor' },
        ],
      },
      include: { children: { select: { id: true } } },
    });
    if (!root) return [];
    return resolveCategoryDescendantIds(
      this.prisma,
      root.id,
      root.children.map((c) => c.id),
    );
  }

  /**
   * Deterministic, explainable MVP discovery ranking score (0..100).
   * - Never invents fake ratings, sales, or engagement.
   * - Applies smooth time decay so older quality products remain discoverable.
   * - Keeps sponsored status strictly separate (isSponsored flag).
   */
  computeDiscoveryScore(
    item: any,
    options: {
      selectedCategoryId?: string | null;
      preferredCategories?: string[];
      now?: Date;
    } = {},
  ): number {
    const now = options.now ?? new Date();
    const attrs = (item.attributes as Record<string, any>) || {};

    // 1. Category relevance (0..20) + consented user interest boost (0..12)
    let categoryScore = 0;
    if (
      options.selectedCategoryId &&
      item.categoryId === options.selectedCategoryId
    ) {
      categoryScore = 20;
    }
    const itemCatSlug = String(item.category?.slug || '').trim().toLowerCase();
    if (
      itemCatSlug &&
      Array.isArray(options.preferredCategories) &&
      options.preferredCategories.includes(itemCatSlug)
    ) {
      categoryScore += 12;
    }

    // 2. Product quality & completeness (0..15)
    let completenessScore = 0;
    const desc = typeof item.description === 'string' ? item.description.trim() : '';
    if (desc.length >= 30) completenessScore += 5;
    if (typeof attrs.brand === 'string' && attrs.brand.trim().length > 0) {
      completenessScore += 5;
    }
    if (Object.keys(attrs).length >= 3) completenessScore += 5;

    // 3. Image quality & availability (0..15)
    const imageCount = Array.isArray(item.media) ? item.media.length : 0;
    let mediaScore = 0;
    if (imageCount >= 1) mediaScore += 10;
    if (imageCount >= 3) mediaScore += 5;

    // 4. Recent activity with smooth decay (0..20) — older items never drop to 0
    const refDate = item.refreshedAt
      ? new Date(item.refreshedAt)
      : item.createdAt
        ? new Date(item.createdAt)
        : now;
    const ageDays = Math.max(
      0,
      (now.getTime() - refDate.getTime()) / (1000 * 60 * 60 * 24),
    );
    const recencyScore = 20 / (1 + ageDays / 14);

    // 5. Genuine popularity & engagement (0..15)
    const favoritesCount = item._count?.favorites ?? 0;
    const viewsCount = typeof item.viewsCount === 'number' ? item.viewsCount : 0;
    const engagementScore = Math.min(
      15,
      Math.log1p(Math.max(0, favoritesCount)) * 3.5 +
        Math.log1p(Math.max(0, viewsCount)) * 1.2,
    );

    // 6. Price & real offer relevance (0..15)
    const price = Number(item.price) || 0;
    const originalPrice = Number(attrs.originalPrice) || 0;
    let offerScore = 0;
    if (originalPrice > price && price > 0) {
      const discountRatio = (originalPrice - price) / originalPrice;
      offerScore = Math.min(15, discountRatio * 30);
    }

    const total =
      categoryScore +
      completenessScore +
      mediaScore +
      recencyScore +
      engagementScore +
      offerScore;

    return Math.round(total * 100) / 100;
  }

  encodeCursor(payload: DiscoveryCursorPayload): string {
    return Buffer.from(JSON.stringify(payload), 'utf8').toString('base64url');
  }

  decodeCursor(cursor?: string): DiscoveryCursorPayload | null {
    if (!cursor || typeof cursor !== 'string') return null;
    try {
      const parsed = JSON.parse(
        Buffer.from(cursor, 'base64url').toString('utf8'),
      );
      if (
        typeof parsed?.score === 'number' &&
        typeof parsed?.id === 'string' &&
        parsed.id.length > 0
      ) {
        return { score: parsed.score, id: parsed.id };
      }
      return null;
    } catch {
      return null;
    }
  }

  private extractAspectRatio(media: any[]): number | null {
    if (!Array.isArray(media) || media.length === 0) return null;
    const first = media[0];
    const meta = (first?.metadata as Record<string, any>) || {};
    const width = Number(meta.width);
    const height = Number(meta.height);
    if (width > 0 && height > 0) {
      const ratio = width / height;
      return Math.round(Math.min(1.45, Math.max(0.65, ratio)) * 100) / 100;
    }
    return null;
  }

  private mapDiscoveryProduct(
    item: any,
    score: number,
    now: Date,
  ): DiscoveryProductDto {
    const attrs = (item.attributes as Record<string, any>) || {};
    const catSlug = item.category?.slug ?? null;
    const cleanMedia = sanitizeMediaList(item.media, catSlug);
    const primaryUrl = cleanMedia[0]?.publicUrl ?? null;
    const thumbUrl = cleanMedia[0]?.thumbnailUrl ?? primaryUrl;

    const price = Number(item.price) || 0;
    const rawOriginalPrice = Number(attrs.originalPrice);
    const hasRealDiscount =
      Number.isFinite(rawOriginalPrice) && rawOriginalPrice > price && price > 0;
    const originalPrice = hasRealDiscount ? rawOriginalPrice : null;
    const discountPercent = hasRealDiscount
      ? Math.round(((rawOriginalPrice - price) / rawOriginalPrice) * 100)
      : 0;

    return {
      id: item.id,
      title: item.title,
      description: item.description ?? '',
      price,
      originalPrice,
      discountPercent,
      currency: item.currency || 'EGP',
      condition: attrs.condition || 'NEW',
      availabilityStatus: item.availabilityStatus || 'available',
      categoryId: item.categoryId,
      category: item.category ?? null,
      governorateName: item.area?.city?.governorate?.nameAr ?? '',
      cityName: item.area?.city?.nameAr ?? '',
      areaName: item.area?.nameAr ?? '',
      primaryImageUrl: primaryUrl,
      thumbnail: thumbUrl,
      aspectRatio: this.extractAspectRatio(item.media),
      media: cleanMedia,
      attributes: attrs,
      viewsCount: item.viewsCount ?? 0,
      favoritesCount: item._count?.favorites ?? 0,
      sellerName: item.account?.displayName ?? '',
      sellerType: item.account?.accountType ?? 'individual',
      sellerAvatarUrl: sanitizeAvatarUrl(item.account?.logoUrl, catSlug),
      accountId: item.accountId ?? item.account?.id ?? null,
      isVerified: item.account?.verificationStatus === 'approved',
      isSponsored: Boolean(item.promotedUntil && new Date(item.promotedUntil) > now),
      discoveryScore: score,
      createdAt: item.createdAt,
      refreshedAt: item.refreshedAt,
    };
  }

  private readonly listingInclude = {
    category: {
      select: {
        id: true,
        slug: true,
        nameAr: true,
        nameEn: true,
        parentId: true,
      },
    },
    media: {
      where: { mediaType: 'image' },
      orderBy: { sortOrder: 'asc' as const },
      take: 4,
    },
    area: {
      include: {
        city: {
          include: { governorate: true },
        },
      },
    },
    account: {
      select: {
        id: true,
        displayName: true,
        slug: true,
        accountType: true,
        logoUrl: true,
        verificationStatus: true,
      },
    },
    _count: {
      select: { favorites: true },
    },
  };

  private buildBaseVisibilityWhere(appliancesCategoryIds: string[]): Prisma.ListingWhereInput {
    const isProd =
      this.configService.get<string>('NODE_ENV', 'development') === 'production';
    const enableDemo =
      this.configService.get<boolean>('ENABLE_DEMO_DATA', false) === true;

    return {
      deletedAt: null,
      publicationStatus: 'published',
      moderationStatus: 'approved',
      availabilityStatus: 'available',
      categoryId: { in: appliancesCategoryIds },
      ...(isProd && !enableDemo ? { isDemo: false } : {}),
    };
  }

  async getDiscoveryFeed(query: AppliancesDiscoveryQuery = {}) {
    const limit = Math.min(Math.max(Number(query.limit) || 20, 1), 40);
    const feedVersion =
      (await this.redis?.get?.<number>('listings:feed:ver')) ?? 1;
    const hash = crypto
      .createHash('sha1')
      .update(JSON.stringify({ ...query, limit }))
      .digest('hex');
    const cacheKey = `appliances:discovery:v${feedVersion}:${hash}`;

    const compute = async () => {
      const appliancesIds = await this.resolveAppliancesCategoryIds();
      if (appliancesIds.length === 0) {
        return {
          sectionSlug: AppliancesDiscoveryService.SECTION_SLUG,
          items: [],
          nextCursor: null,
          hasMore: false,
          totalCandidates: 0,
        };
      }

      const where: Prisma.ListingWhereInput =
        this.buildBaseVisibilityWhere(appliancesIds);
      let selectedCategoryId: string | null = null;

      if (
        query.subcategorySlug &&
        query.subcategorySlug.trim().length > 0 &&
        query.subcategorySlug !== 'home-appliances' &&
        query.subcategorySlug !== 'all'
      ) {
        const slug = query.subcategorySlug.trim().toLowerCase();
        const sub = await this.prisma.category.findFirst({
          where: {
            id: { in: appliancesIds },
            OR: [
              { slug },
              { slug: slug.replace(/_/g, '-') },
              { slug: slug.replace(/-/g, '_') },
            ],
          },
          include: { children: { select: { id: true } } },
        });
        if (!sub) {
          // Strict section isolation: unknown/foreign category returns empty
          return {
            sectionSlug: AppliancesDiscoveryService.SECTION_SLUG,
            items: [],
            nextCursor: null,
            hasMore: false,
            totalCandidates: 0,
          };
        }
        selectedCategoryId = sub.id;
        const subIds = await resolveCategoryDescendantIds(
          this.prisma,
          sub.id,
          sub.children.map((c) => c.id),
        );
        // Intersect with appliancesIds to guarantee strict isolation
        const allowedSet = new Set(appliancesIds);
        const safeSubIds = subIds.filter((id) => allowedSet.has(id));
        where.categoryId = { in: safeSubIds };
      }

      if (query.cityId) {
        where.area = { cityId: query.cityId };
      } else if (query.governorateId) {
        where.area = { city: { governorateId: query.governorateId } };
      }

      if (
        (typeof query.minPrice === 'number' && !Number.isNaN(query.minPrice)) ||
        (typeof query.maxPrice === 'number' && !Number.isNaN(query.maxPrice))
      ) {
        where.price = {};
        if (typeof query.minPrice === 'number' && !Number.isNaN(query.minPrice)) {
          where.price.gte = query.minPrice;
        }
        if (typeof query.maxPrice === 'number' && !Number.isNaN(query.maxPrice)) {
          where.price.lte = query.maxPrice;
        }
      }

      const searchTerm = (query.q || '').trim();
      if (searchTerm.length > 0) {
        where.OR = [
          { title: { contains: searchTerm, mode: 'insensitive' } },
          { description: { contains: searchTerm, mode: 'insensitive' } },
        ];
      }

      // Fetch a bounded candidate pool for deterministic MVP ranking
      const candidates = await this.prisma.listing.findMany({
        where,
        include: this.listingInclude,
        orderBy: [{ refreshedAt: 'desc' }, { id: 'desc' }],
        take: 250,
      });

      const now = new Date();
      let filtered = candidates;

      if (query.condition && query.condition.trim().length > 0) {
        const targetCond = query.condition.trim().toUpperCase();
        filtered = filtered.filter((item) => {
          const attrs = (item.attributes as Record<string, any>) || {};
          const cond = String(attrs.condition || 'NEW').trim().toUpperCase();
          return cond === targetCond;
        });
      }

      if (query.hasDiscount) {
        filtered = filtered.filter((item) => {
          const attrs = (item.attributes as Record<string, any>) || {};
          const orig = Number(attrs.originalPrice);
          return Number.isFinite(orig) && orig > Number(item.price);
        });
      }

      if (query.hasWarranty) {
        filtered = filtered.filter((item) => {
          const attrs = (item.attributes as Record<string, any>) || {};
          return (
            attrs.hasWarranty === true ||
            (typeof attrs.warrantyMonths === 'number' && attrs.warrantyMonths > 0)
          );
        });
      }

      const preferredCategories = Array.isArray(query.preferredCategories)
        ? query.preferredCategories
            .map((s) => s.trim().toLowerCase())
            .filter(Boolean)
            .slice(0, 8)
        : [];

      const scored = filtered
        .map((item) => ({
          item,
          score: this.computeDiscoveryScore(item, {
            selectedCategoryId,
            preferredCategories,
            now,
          }),
        }))
        .sort((a, b) => {
          if (b.score !== a.score) return b.score - a.score;
          return b.item.id.localeCompare(a.item.id);
        });

      const decodedCursor = this.decodeCursor(query.cursor);
      let afterCursor = scored;
      if (decodedCursor) {
        afterCursor = scored.filter(
          (entry) =>
            entry.score < decodedCursor.score ||
            (entry.score === decodedCursor.score &&
              entry.item.id.localeCompare(decodedCursor.id) < 0),
        );
      }

      const pageSlice = afterCursor.slice(0, limit + 1);
      const hasMore = pageSlice.length > limit;
      const pageItems = hasMore ? pageSlice.slice(0, limit) : pageSlice;

      const mapped = pageItems.map((entry) =>
        this.mapDiscoveryProduct(entry.item, entry.score, now),
      );
      const last = pageItems[pageItems.length - 1];
      const nextCursor =
        hasMore && last
          ? this.encodeCursor({ score: last.score, id: last.item.id })
          : null;

      return {
        sectionSlug: AppliancesDiscoveryService.SECTION_SLUG,
        items: mapped,
        nextCursor,
        hasMore,
        totalCandidates: scored.length,
      };
    };

    if (this.redis?.getOrSet) {
      return this.redis.getOrSet(
        cacheKey,
        AppliancesDiscoveryService.CACHE_TTL_SECONDS,
        compute,
      );
    }
    return compute();
  }

  /**
   * Lists Editorial Collections for Appliances & Decor backed by Admin-managed RoomCategory records.
   */
  async listEditorialCollections(limit = 10) {
    const safeLimit = Math.min(Math.max(Number(limit) || 10, 1), 24);
    const rooms = await this.prisma.roomCategory.findMany({
      where: {
        sectionSlug: AppliancesDiscoveryService.SECTION_SLUG,
        isActive: true,
        deletedAt: null,
      },
      include: {
        _count: {
          select: { listings: true },
        },
      },
      orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }],
      take: safeLimit,
    });

    return rooms.map((room) => ({
      id: room.id,
      slug: room.slug,
      titleAr: room.nameAr,
      titleEn: room.nameEn,
      descriptionAr: room.descriptionAr ?? '',
      descriptionEn: room.descriptionEn ?? '',
      coverImageUrl: room.coverImageUrl ?? null,
      productsCount: room._count?.listings ?? 0,
      linkedCategorySlugs: Array.isArray(room.linkedCategorySlugs)
        ? room.linkedCategorySlugs
        : [],
    }));
  }

  /**
   * Returns an Editorial Collection with cursor-paginated ranked products strictly in Appliances & Decor.
   */
  async getCollectionDetails(
    slug: string,
    query: { cursor?: string; limit?: number } = {},
  ) {
    const room = await this.prisma.roomCategory.findFirst({
      where: {
        slug,
        sectionSlug: AppliancesDiscoveryService.SECTION_SLUG,
        isActive: true,
        deletedAt: null,
      },
    });
    if (!room) {
      throw new NotFoundException(`Collection '${slug}' not found`);
    }

    const limit = Math.min(Math.max(Number(query.limit) || 20, 1), 40);
    const appliancesIds = await this.resolveAppliancesCategoryIds();
    if (appliancesIds.length === 0) {
      return {
        collection: {
          id: room.id,
          slug: room.slug,
          titleAr: room.nameAr,
          titleEn: room.nameEn,
          descriptionAr: room.descriptionAr ?? '',
          descriptionEn: room.descriptionEn ?? '',
          coverImageUrl: room.coverImageUrl ?? null,
        },
        items: [],
        nextCursor: null,
        hasMore: false,
      };
    }

    const linkedSlugs = Array.isArray(room.linkedCategorySlugs)
      ? (room.linkedCategorySlugs as string[]).filter(
          (s) => typeof s === 'string' && s.trim().length > 0,
        )
      : [];

    const matchOr: Prisma.ListingWhereInput[] = [
      { roomListings: { some: { roomId: room.id } } },
    ];
    if (linkedSlugs.length > 0) {
      matchOr.push({
        category: {
          OR: [
            { slug: { in: linkedSlugs } },
            { parent: { slug: { in: linkedSlugs } } },
          ],
        },
      });
    }

    const where: Prisma.ListingWhereInput = {
      ...this.buildBaseVisibilityWhere(appliancesIds),
      OR: matchOr,
    };

    const candidates = await this.prisma.listing.findMany({
      where,
      include: this.listingInclude,
      orderBy: [{ refreshedAt: 'desc' }, { id: 'desc' }],
      take: 200,
    });

    const now = new Date();
    const scored = candidates
      .map((item) => ({
        item,
        score: this.computeDiscoveryScore(item, { now }),
      }))
      .sort((a, b) => {
        if (b.score !== a.score) return b.score - a.score;
        return b.item.id.localeCompare(a.item.id);
      });

    const decodedCursor = this.decodeCursor(query.cursor);
    const afterCursor = decodedCursor
      ? scored.filter(
          (entry) =>
            entry.score < decodedCursor.score ||
            (entry.score === decodedCursor.score &&
              entry.item.id.localeCompare(decodedCursor.id) < 0),
        )
      : scored;

    const pageSlice = afterCursor.slice(0, limit + 1);
    const hasMore = pageSlice.length > limit;
    const pageItems = hasMore ? pageSlice.slice(0, limit) : pageSlice;
    const last = pageItems[pageItems.length - 1];

    return {
      collection: {
        id: room.id,
        slug: room.slug,
        titleAr: room.nameAr,
        titleEn: room.nameEn,
        descriptionAr: room.descriptionAr ?? '',
        descriptionEn: room.descriptionEn ?? '',
        coverImageUrl: room.coverImageUrl ?? null,
      },
      items: pageItems.map((entry) =>
        this.mapDiscoveryProduct(entry.item, entry.score, now),
      ),
      nextCursor:
        hasMore && last
          ? this.encodeCursor({ score: last.score, id: last.item.id })
          : null,
      hasMore,
    };
  }

  /**
   * Returns similar products ("منتجات ممكن تعجبك") strictly isolated to Appliances & Decor.
   */
  async getSimilarProducts(productId: string, limit = 12) {
    const safeLimit = Math.min(Math.max(Number(limit) || 12, 1), 24);
    const appliancesIds = await this.resolveAppliancesCategoryIds();
    if (appliancesIds.length === 0) return { items: [] };

    const target = await this.prisma.listing.findFirst({
      where: {
        id: productId,
        deletedAt: null,
      },
      include: {
        category: { select: { id: true, parentId: true } },
      },
    });

    if (!target || !appliancesIds.includes(target.categoryId)) {
      // Strict section isolation: never mix Real Estate or other sections
      return { items: [] };
    }

    const candidates = await this.prisma.listing.findMany({
      where: {
        ...this.buildBaseVisibilityWhere(appliancesIds),
        id: { not: productId },
      },
      include: this.listingInclude,
      orderBy: [{ refreshedAt: 'desc' }],
      take: 100,
    });

    const now = new Date();
    const targetPrice = Number(target.price) || 0;
    const targetAttrs = (target.attributes as Record<string, any>) || {};
    const targetBrand = String(targetAttrs.brand || '').trim().toLowerCase();

    const scored = candidates
      .map((item) => {
        let simScore = this.computeDiscoveryScore(item, { now }) * 0.3;
        if (item.categoryId === target.categoryId) {
          simScore += 40;
        } else if (
          target.category?.parentId &&
          item.category?.parentId === target.category.parentId
        ) {
          simScore += 20;
        }

        const itemPrice = Number(item.price) || 0;
        if (targetPrice > 0 && itemPrice > 0) {
          const diffRatio = Math.abs(itemPrice - targetPrice) / targetPrice;
          if (diffRatio <= 0.4) {
            simScore += 20 * (1 - diffRatio / 0.4);
          }
        }

        const itemAttrs = (item.attributes as Record<string, any>) || {};
        const itemBrand = String(itemAttrs.brand || '').trim().toLowerCase();
        if (targetBrand && itemBrand && targetBrand === itemBrand) {
          simScore += 15;
        }

        return { item, score: Math.round(simScore * 100) / 100 };
      })
      .sort((a, b) => b.score - a.score)
      .slice(0, safeLimit);

    return {
      items: scored.map((entry) =>
        this.mapDiscoveryProduct(entry.item, entry.score, now),
      ),
    };
  }

  /**
   * Returns daily engagement highlights strictly isolated to Appliances & Decor:
   * - dailyDiscoveries: deterministic daily-rotated high-quality picks (seeded by YYYY-MM-DD)
   * - trendingProducts: ranked by genuine engagement (favorites + views + recency)
   * - newArrivals: newest published products
   * Guarantees zero duplicate product IDs across the 3 sections.
   */
  async getDailyHighlights(limit = 6) {
    const safeLimit = Math.min(Math.max(Number(limit) || 6, 2), 12);
    const now = new Date();
    const dateKey = now.toISOString().slice(0, 10);
    const feedVersion =
      (await this.redis?.get?.<number>('listings:feed:ver')) ?? 1;
    const cacheKey = `appliances:daily-highlights:v${feedVersion}:${dateKey}:${safeLimit}`;

    const compute = async () => {
      const appliancesIds = await this.resolveAppliancesCategoryIds();
      if (appliancesIds.length === 0) {
        return {
          dateKey,
          dailyDiscoveries: [],
          trendingProducts: [],
          newArrivals: [],
        };
      }

      const candidates = await this.prisma.listing.findMany({
        where: this.buildBaseVisibilityWhere(appliancesIds),
        include: this.listingInclude,
        orderBy: [{ createdAt: 'desc' }],
        take: 150,
      });

      const usedIds = new Set<string>();

      // 1. Daily Discoveries: quality items with deterministic daily rotation
      const qualityPool = candidates
        .filter((item) => Array.isArray(item.media) && item.media.length > 0)
        .map((item) => {
          const baseScore = this.computeDiscoveryScore(item, { now });
          const dailyHash = crypto
            .createHash('sha1')
            .update(`${dateKey}:${item.id}`)
            .digest()
            .readUInt16BE(0);
          const dailyTieBreaker = (dailyHash % 1000) / 100; // 0..9.99
          return { item, score: baseScore, dailyRank: baseScore * 0.7 + dailyTieBreaker };
        })
        .sort((a, b) => b.dailyRank - a.dailyRank);

      const dailyDiscoveries: DiscoveryProductDto[] = [];
      for (const entry of qualityPool) {
        if (dailyDiscoveries.length >= safeLimit) break;
        if (!usedIds.has(entry.item.id)) {
          usedIds.add(entry.item.id);
          dailyDiscoveries.push(
            this.mapDiscoveryProduct(entry.item, entry.score, now),
          );
        }
      }

      // 2. Trending Products: genuine engagement signals only (favorites + views)
      const trendingPool = candidates
        .filter((item) => !usedIds.has(item.id))
        .map((item) => {
          const favs = item._count?.favorites ?? 0;
          const views = typeof item.viewsCount === 'number' ? item.viewsCount : 0;
          const engagement = favs * 3 + views * 0.5;
          const score = this.computeDiscoveryScore(item, { now });
          return { item, engagement, score };
        })
        .sort((a, b) => {
          if (b.engagement !== a.engagement) return b.engagement - a.engagement;
          return b.score - a.score;
        });

      const trendingProducts: DiscoveryProductDto[] = [];
      for (const entry of trendingPool) {
        if (trendingProducts.length >= safeLimit) break;
        if (!usedIds.has(entry.item.id)) {
          usedIds.add(entry.item.id);
          trendingProducts.push(
            this.mapDiscoveryProduct(entry.item, entry.score, now),
          );
        }
      }

      // 3. New Arrivals: newest published items not already shown above
      const newArrivals: DiscoveryProductDto[] = [];
      for (const item of candidates) {
        if (newArrivals.length >= safeLimit) break;
        if (!usedIds.has(item.id)) {
          usedIds.add(item.id);
          const score = this.computeDiscoveryScore(item, { now });
          newArrivals.push(this.mapDiscoveryProduct(item, score, now));
        }
      }

      return {
        dateKey,
        dailyDiscoveries,
        trendingProducts,
        newArrivals,
      };
    };

    if (this.redis?.getOrSet) {
      return this.redis.getOrSet(
        cacheKey,
        AppliancesDiscoveryService.CACHE_TTL_SECONDS,
        compute,
      );
    }
    return compute();
  }
}
