import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../../../core/database/prisma.service';
import { RedisService } from '../../../core/redis/redis.service';
import {
  ULE_CACHE_KEYS,
  ULE_SHARED_SECTION_SLUG,
  UleSectionSlug,
} from '../constants/ule-sections.constant';
import {
  UleActionPolicyEvaluatorService,
  UleViewerContext,
} from './action-policy-evaluator.service';
import { UleAttributeValidatorService } from './attribute-validator.service';
import { UleSectionRegistryService } from './section-registry.service';

@Injectable()
export class UniversalListingDetailsService {
  private static readonly SECTION_CONFIG_TTL = 300;
  private static readonly PUBLIC_LISTING_TTL = 60;

  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
    private readonly sectionRegistry: UleSectionRegistryService,
    private readonly actionEvaluator: UleActionPolicyEvaluatorService,
    private readonly attributeValidator: UleAttributeValidatorService,
  ) {}

  async getSectionConfiguration(sectionSlug: string) {
    const descriptor = this.sectionRegistry.getSection(sectionSlug);
    const cacheKey = ULE_CACHE_KEYS.sectionConfig(descriptor.slug);

    return this.redis.getOrSet(
      cacheKey,
      UniversalListingDetailsService.SECTION_CONFIG_TTL,
      async () => {
        const [publishedTemplate, listingTypes, attributeGroups, definitions] =
          await Promise.all([
            this.prisma.ulePageTemplate.findFirst({
              where: {
                sectionSlug: descriptor.slug,
                status: 'PUBLISHED',
                isDefault: true,
              },
              include: {
                versions: {
                  where: { status: 'PUBLISHED' },
                  orderBy: { versionNumber: 'desc' },
                  take: 1,
                },
              },
            }),
            this.prisma.uleListingType.findMany({
              where: { sectionSlug: descriptor.slug, isActive: true },
              orderBy: [{ sortOrder: 'asc' }, { code: 'asc' }],
            }),
            this.prisma.uleAttributeGroup.findMany({
              where: {
                sectionSlug: {
                  in: [descriptor.slug, ULE_SHARED_SECTION_SLUG],
                },
                isActive: true,
              },
              orderBy: [{ sortOrder: 'asc' }, { code: 'asc' }],
            }),
            this.prisma.uleAttributeDefinition.findMany({
              where: {
                sectionSlug: {
                  in: [descriptor.slug, ULE_SHARED_SECTION_SLUG],
                },
                isActive: true,
              },
              orderBy: [{ sortOrder: 'asc' }, { key: 'asc' }],
            }),
          ]);

        const activeVersion = publishedTemplate?.versions?.[0] ?? null;

        return {
          section: descriptor,
          template: activeVersion
            ? {
                templateId: publishedTemplate!.id,
                versionId: activeVersion.id,
                versionNumber: activeVersion.versionNumber,
                layoutSchema: activeVersion.layoutSchemaJson,
                themeOverrides: activeVersion.themeOverridesJson,
              }
            : {
                templateId: null,
                versionId: null,
                versionNumber: 0,
                layoutSchema: {
                  sections: descriptor.defaultComponents.map((key, idx) => ({
                    componentKey: key,
                    sortOrder: idx,
                    visible: true,
                  })),
                },
                themeOverrides: {},
              },
          listingTypes,
          attributeGroups,
          attributeDefinitions: definitions,
        };
      },
    );
  }

  async getListingDetails(listingId: string, viewer: UleViewerContext) {
    // 1. Load safe listing core (cached only for live public listings)
    const listing = await this.loadListingCore(listingId, viewer);

    const sectionSlug = this.sectionRegistry.resolveSectionSlug(
      listing.category?.slug,
      listing.category?.parent?.slug,
    );

    // 2. Fetch section config, reviews summary, related listings, and viewer favorite in parallel (zero N+1)
    const [sectionConfig, reviewsSummary, relatedListings, isFavorite] =
      await Promise.all([
        this.getSectionConfiguration(sectionSlug),
        this.getReviewsSummary(listingId),
        this.getRelatedListings(listingId, listing.categoryId, 1, 6),
        viewer.userId
          ? this.prisma.favorite
              .findFirst({
                where: { userId: viewer.userId, listingId },
                select: { id: true },
              })
              .then(Boolean)
          : Promise.resolve(false),
      ]);

    const rawAttrs =
      listing.attributes && typeof listing.attributes === 'object'
        ? (listing.attributes as Record<string, unknown>)
        : {};

    // 3. Project dynamic attributes strictly for this section (no cross-section leakage)
    const dynamicAttributes = this.buildGroupedDynamicAttributes(
      sectionConfig.attributeGroups,
      sectionConfig.attributeDefinitions,
      rawAttrs,
    );

    // 4. Evaluate allowed actions per viewer (never cached in public cache)
    const actions = await this.actionEvaluator.evaluateActions(
      {
        id: listing.id,
        accountId: listing.accountId,
        sectionSlug,
        listingKind: listing.listingKind,
        moderationStatus: listing.moderationStatus,
        publicationStatus: listing.publicationStatus,
        availabilityStatus: listing.availabilityStatus,
        availableQuantity: listing.availableQuantity,
        isAdminSuspended: listing.isAdminSuspended,
        deletedAt: listing.deletedAt,
        attributes: rawAttrs,
      },
      viewer,
    );

    const isOwner =
      !!viewer.accountId && viewer.accountId === listing.accountId;

    return {
      id: listing.id,
      sectionSlug,
      section: sectionConfig.section,
      template: sectionConfig.template,
      basicInfo: {
        title: listing.title,
        description: listing.description,
        listingKind: listing.listingKind,
        createdAt: listing.createdAt,
        updatedAt: listing.updatedAt,
        viewsCount: listing.viewsCount,
        isPinned: listing.isPinned,
      },
      category: {
        id: listing.category.id,
        slug: listing.category.slug,
        nameAr: listing.category.nameAr,
        nameEn: listing.category.nameEn,
      },
      pricing: {
        amount: Number(listing.price),
        currency: listing.currency,
        negotiable: Boolean(rawAttrs.negotiable),
        installmentAvailable: Boolean(rawAttrs.installment_available),
      },
      availability: {
        status: listing.availabilityStatus,
        availableQuantity: sectionConfig.section.supportsQuantity
          ? listing.availableQuantity
          : null,
        expiresAt: listing.expiresAt,
      },
      location: {
        country: listing.country,
        governorateName: listing.governorateName,
        cityName: listing.cityName,
        districtName: listing.districtName,
        latitude: sectionConfig.section.supportsLocationMap
          ? listing.latitude
          : null,
        longitude: sectionConfig.section.supportsLocationMap
          ? listing.longitude
          : null,
      },
      media: listing.media,
      dynamicAttributes,
      seller: {
        accountId: listing.account.id,
        displayName: listing.account.displayName,
        accountType: listing.account.accountType,
        avatarUrl: listing.account.logoUrl,
        isVerified: listing.account.verificationStatus === 'approved',
        // Sensitive contact details intentionally omitted; use dedicated revealContact flow
      },
      delivery: sectionConfig.section.supportsDelivery
        ? {
            supported: true,
            deliveryAvailable: rawAttrs.delivery_available ?? true,
            installationAvailable: Boolean(rawAttrs.installation_available),
            returnPolicy: rawAttrs.return_policy ?? null,
          }
        : { supported: false },
      reviews: reviewsSummary,
      relatedListings: relatedListings.items,
      actions,
      viewerState: {
        isAuthenticated: Boolean(viewer.userId),
        isOwner,
        isFavorite,
      },
    };
  }

  async getRelatedListings(
    listingId: string,
    categoryId: string,
    page = 1,
    limit = 6,
  ) {
    const safePage = Math.max(1, page);
    const safeLimit = Math.min(20, Math.max(1, limit));
    const skip = (safePage - 1) * safeLimit;

    const where = {
      id: { not: listingId },
      categoryId,
      moderationStatus: 'approved',
      publicationStatus: 'published',
      availabilityStatus: 'available',
      isAdminSuspended: false,
      deletedAt: null,
    };

    const [items, total] = await Promise.all([
      this.prisma.listing.findMany({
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
        orderBy: [{ isPinned: 'desc' }, { refreshedAt: 'desc' }],
        skip,
        take: safeLimit,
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
        cityName: item.cityName,
        governorateName: item.governorateName,
        thumbnailUrl:
          item.media[0]?.thumbnailUrl ?? item.media[0]?.publicUrl ?? null,
      })),
      pagination: {
        page: safePage,
        limit: safeLimit,
        total,
        totalPages: Math.ceil(total / safeLimit),
      },
    };
  }

  async getReviewsSummary(listingId: string) {
    const [aggregate, recent] = await Promise.all([
      this.prisma.listingReview.aggregate({
        where: { listingId, moderationStatus: 'approved' },
        _avg: { rating: true },
        _count: { _all: true },
      }),
      this.prisma.listingReview.findMany({
        where: { listingId, moderationStatus: 'approved' },
        select: {
          id: true,
          rating: true,
          comment: true,
          sellerReply: true,
          createdAt: true,
        },
        orderBy: { createdAt: 'desc' },
        take: 3,
      }),
    ]);

    return {
      averageRating: Number(aggregate._avg.rating ?? 0),
      totalCount: aggregate._count._all,
      recent,
    };
  }

  async invalidateListingCache(listingId: string) {
    await this.redis.del(ULE_CACHE_KEYS.listingDetails(listingId));
  }

  private async loadListingCore(listingId: string, viewer: UleViewerContext) {
    const cacheKey = ULE_CACHE_KEYS.listingDetails(listingId);

    // 1. Always verify authoritative status & freshness from DB (1 lightweight PK lookup)
    // so cache hits can NEVER bypass authorization or serve suspended/deleted/unpublished data.
    const statusRow = await this.prisma.listing.findUnique({
      where: { id: listingId },
      select: {
        id: true,
        accountId: true,
        moderationStatus: true,
        publicationStatus: true,
        availabilityStatus: true,
        availableQuantity: true,
        isAdminSuspended: true,
        deletedAt: true,
        updatedAt: true,
      },
    });

    if (!statusRow) {
      await this.safeRedisDel(cacheKey);
      throw new NotFoundException('Listing not found.');
    }

    const isOwner =
      !!viewer.accountId && viewer.accountId === statusRow.accountId;
    const isLivePublic =
      !statusRow.deletedAt &&
      !statusRow.isAdminSuspended &&
      statusRow.moderationStatus === 'approved' &&
      statusRow.publicationStatus === 'published';

    // Strict IDOR / Visibility Protection: non-live listings are hidden from guests & other users
    if (!isLivePublic) {
      // Purge any stale public cache entry immediately
      await this.safeRedisDel(cacheKey);
      if (!isOwner && !viewer.isAdmin) {
        throw new NotFoundException('Listing not found.');
      }
    }

    // 2. Serve from Redis public cache ONLY when live, non-admin, and updatedAt matches
    if (isLivePublic && !viewer.isAdmin) {
      const cached = await this.safeRedisGet<any>(cacheKey);
      if (cached) {
        const cachedUpdatedAt = cached.updatedAt
          ? new Date(cached.updatedAt).getTime()
          : -1;
        const liveUpdatedAt = statusRow.updatedAt.getTime();
        if (
          cachedUpdatedAt === liveUpdatedAt &&
          cached.availabilityStatus === statusRow.availabilityStatus &&
          cached.availableQuantity === statusRow.availableQuantity
        ) {
          return cached;
        }
        // Stale cache detected (race condition or missed invalidation) — purge and reload
        await this.safeRedisDel(cacheKey);
      }
    }

    const listing = await this.prisma.listing.findUnique({
      where: { id: listingId },
      select: {
        id: true,
        accountId: true,
        categoryId: true,
        title: true,
        description: true,
        price: true,
        currency: true,
        listingKind: true,
        moderationStatus: true,
        publicationStatus: true,
        availabilityStatus: true,
        availableQuantity: true,
        isAdminSuspended: true,
        country: true,
        governorateName: true,
        cityName: true,
        districtName: true,
        latitude: true,
        longitude: true,
        attributes: true,
        viewsCount: true,
        isPinned: true,
        expiresAt: true,
        createdAt: true,
        updatedAt: true,
        deletedAt: true,
        category: {
          select: {
            id: true,
            slug: true,
            nameAr: true,
            nameEn: true,
            parent: { select: { slug: true } },
          },
        },
        account: {
          select: {
            id: true,
            displayName: true,
            accountType: true,
            logoUrl: true,
            verificationStatus: true,
          },
        },
        media: {
          where: { processingStatus: 'ready' },
          select: {
            id: true,
            mediaType: true,
            publicUrl: true,
            thumbnailUrl: true,
            sortOrder: true,
            isPrimary: true,
          },
          orderBy: [{ isPrimary: 'desc' }, { sortOrder: 'asc' }],
        },
      },
    });

    if (!listing) {
      throw new NotFoundException('Listing not found.');
    }

    // Only cache safe, live public listings in Redis (never private/draft/suspended)
    if (isLivePublic) {
      await this.safeRedisSet(
        cacheKey,
        listing,
        UniversalListingDetailsService.PUBLIC_LISTING_TTL,
      );
    }

    return listing;
  }

  private async safeRedisGet<T>(key: string): Promise<T | null> {
    try {
      return await this.redis.get<T>(key);
    } catch {
      return null;
    }
  }

  private async safeRedisSet(
    key: string,
    value: unknown,
    ttlSeconds: number,
  ): Promise<void> {
    try {
      await this.redis.set(key, value, ttlSeconds);
    } catch {
      // Redis failure must never break reads or bypass authorization
    }
  }

  private async safeRedisDel(key: string): Promise<void> {
    try {
      await this.redis.del(key);
    } catch {
      // Ignore transient Redis deletion errors
    }
  }

  private buildGroupedDynamicAttributes(
    groups: Array<{ id: string; code: string; nameAr: string; nameEn: string; sortOrder: number }>,
    definitions: Array<{
      key: string;
      groupId: string | null;
      labelAr: string;
      labelEn: string;
      dataType: any;
      unit: string | null;
      visibilityRulesJson: unknown;
      sortOrder: number;
    }>,
    rawAttrs: Record<string, unknown>,
  ) {
    const groupMap = new Map(
      groups.map((g) => [
        g.id,
        {
          groupId: g.id,
          code: g.code,
          nameAr: g.nameAr,
          nameEn: g.nameEn,
          sortOrder: g.sortOrder,
          items: [] as Array<Record<string, unknown>>,
        },
      ]),
    );

    const ungrouped: Array<Record<string, unknown>> = [];

    for (const def of definitions) {
      const value = rawAttrs[def.key];
      if (value === undefined || value === null || value === '') continue;

      const visible = this.attributeValidator.evaluateVisibility(
        def.visibilityRulesJson,
        rawAttrs,
      );
      if (!visible) continue;

      const item = {
        key: def.key,
        labelAr: def.labelAr,
        labelEn: def.labelEn,
        dataType: def.dataType,
        unit: def.unit,
        value,
      };

      if (def.groupId && groupMap.has(def.groupId)) {
        groupMap.get(def.groupId)!.items.push(item);
      } else {
        ungrouped.push(item);
      }
    }

    const populatedGroups = Array.from(groupMap.values())
      .filter((g) => g.items.length > 0)
      .sort((a, b) => a.sortOrder - b.sortOrder);

    return {
      groups: populatedGroups,
      ungrouped,
    };
  }
}
