import { Injectable, NotFoundException, Optional } from '@nestjs/common';
import { AdPlacementMode, PromotionalAdStatus } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { SecurityAuditService } from '../../core/security/security-audit.service';
import {
  AdminListingBoostDto,
  CreatePromotionalAdDto,
  UpdateRankingRuleDto,
  UpsertAdPlacementDto,
} from './dto/ad-placements.dto';

const DEFAULT_PLACEMENTS = [
  { slotKey: 'home_top', nameAr: 'أعلى الصفحة الرئيسية', nameEn: 'Home Top Banner', screenKey: 'home', mode: AdPlacementMode.PROMOTED, maxItems: 5, sortOrder: 0 },
  { slotKey: 'home_feed_inline', nameAr: 'بين المنتجات في الرئيسية', nameEn: 'Home Inline Feed', screenKey: 'home', mode: AdPlacementMode.MIXED, maxItems: 6, sortOrder: 1 },
  { slotKey: 'recommended_feed', nameAr: 'الإعلانات المقترحة', nameEn: 'Recommended Ads', screenKey: 'home', mode: AdPlacementMode.ORGANIC, maxItems: 8, sortOrder: 2 },
  { slotKey: 'category_top', nameAr: 'داخل صفحات الأقسام', nameEn: 'Category Pages Top', screenKey: 'category', mode: AdPlacementMode.MIXED, maxItems: 6, sortOrder: 3 },
  { slotKey: 'search_results', nameAr: 'نتائج البحث', nameEn: 'Search Results', screenKey: 'search', mode: AdPlacementMode.MIXED, maxItems: 10, sortOrder: 4 },
  { slotKey: 'listing_detail', nameAr: 'صفحات تفاصيل الإعلان', nameEn: 'Listing Details Related', screenKey: 'listing_detail', mode: AdPlacementMode.MIXED, maxItems: 4, sortOrder: 5 },
  { slotKey: 'real_estate_home', nameAr: 'صفحة العقارات', nameEn: 'Real Estate Section', screenKey: 'real-estate', mode: AdPlacementMode.MIXED, maxItems: 6, sortOrder: 6 },
  { slotKey: 'cars_home', nameAr: 'صفحة السيارات', nameEn: 'Cars Section', screenKey: 'cars', mode: AdPlacementMode.MIXED, maxItems: 6, sortOrder: 7 },
  { slotKey: 'services_home', nameAr: 'صفحة الخدمات', nameEn: 'Services Section', screenKey: 'home-services', mode: AdPlacementMode.MIXED, maxItems: 6, sortOrder: 8 },
  { slotKey: 'building_materials_home', nameAr: 'صفحة مواد البناء', nameEn: 'Building Materials Section', screenKey: 'building-materials', mode: AdPlacementMode.MIXED, maxItems: 6, sortOrder: 9 },
  { slotKey: 'fashion_home', nameAr: 'صفحة الملابس والإكسسوارات', nameEn: 'Fashion & Accessories Section', screenKey: 'fashion', mode: AdPlacementMode.MIXED, maxItems: 6, sortOrder: 10 },
];

@Injectable()
export class AdPlacementsService {
  constructor(
    private readonly prisma: PrismaService,
    @Optional() private readonly securityAudit?: SecurityAuditService,
  ) {}

  async ensureDefaultPlacementsAndRanking() {
    const count = await this.prisma.adPlacement.count();
    if (count === 0) {
      for (const p of DEFAULT_PLACEMENTS) {
        await this.prisma.adPlacement.upsert({
          where: { slotKey: p.slotKey },
          update: {},
          create: p,
        });
      }
    }

    await this.prisma.adRankingRule.upsert({
      where: { name: 'default' },
      update: {},
      create: { name: 'default' },
    });
  }

  /**
   * Public/Client Placement Resolver.
   * Strictly separates platform PromotionalAds from seller Organic Listings,
   * and ALWAYS enforces moderationStatus='approved' & publicationStatus='published'.
   */
  async resolveSlot(
    slotKey: string,
    options?: { categorySlug?: string; audience?: string },
  ) {
    const placement = await this.prisma.adPlacement.findUnique({
      where: { slotKey },
    });
    if (!placement || !placement.isActive) {
      return { slotKey, active: false, promotionalAds: [], organicListings: [] };
    }

    const now = new Date();
    if (
      (placement.startsAt && placement.startsAt > now) ||
      (placement.endsAt && placement.endsAt < now)
    ) {
      return { slotKey, active: false, promotionalAds: [], organicListings: [] };
    }

    const audience = options?.audience || 'all';
    if (
      placement.targetAudience !== 'all' &&
      placement.targetAudience !== audience
    ) {
      return { slotKey, active: false, promotionalAds: [], organicListings: [] };
    }

    let promotionalAds: any[] = [];
    if (placement.allowPromoted && placement.mode !== AdPlacementMode.ORGANIC) {
      const promos = await this.prisma.promotionalAd.findMany({
        where: {
          placementId: placement.id,
          status: PromotionalAdStatus.ACTIVE,
          AND: [
            { OR: [{ startsAt: null }, { startsAt: { lte: now } }] },
            { OR: [{ endsAt: null }, { endsAt: { gte: now } }] },
          ],
        },
        orderBy: [{ priority: 'desc' }, { createdAt: 'desc' }],
        take: placement.maxItems,
      });

      promotionalAds = promos.filter(
        (ad) =>
          (ad.maxImpressions == null || ad.impressionsCount < ad.maxImpressions) &&
          (ad.targetAudience === 'all' || ad.targetAudience === audience),
      );
    }

    let organicListings: any[] = [];
    if (placement.allowOrganic && placement.mode !== AdPlacementMode.PROMOTED) {
      const ranking = await this.getRankingRule();
      const allowedCats = placement.allowedCategories ?? [];
      const where: any = {
        moderationStatus: 'approved',
        publicationStatus: 'published',
        availabilityStatus: { not: 'sold' },
      };

      if (options?.categorySlug) {
        where.category = { slug: options.categorySlug };
      } else if (allowedCats.length > 0) {
        where.category = { slug: { in: allowedCats } };
      }

      const rawListings = await this.prisma.listing.findMany({
        where,
        take: placement.maxItems * 2,
        orderBy: [
          { isPinned: 'desc' },
          { priorityScore: 'desc' },
          { promotedUntil: 'desc' },
          { createdAt: 'desc' },
        ],
        select: {
          id: true,
          title: true,
          price: true,
          currency: true,
          isPinned: true,
          priorityScore: true,
          promotedUntil: true,
          viewsCount: true,
          createdAt: true,
          category: { select: { id: true, slug: true, nameAr: true, nameEn: true } },
          media: {
            where: { isPrimary: true },
            take: 1,
            select: { publicUrl: true },
          },
        },
      });

      organicListings = this.rankListings(rawListings, ranking, now).slice(
        0,
        placement.maxItems,
      );
    }

    return {
      slotKey: placement.slotKey,
      nameAr: placement.nameAr,
      nameEn: placement.nameEn,
      active: true,
      mode: placement.mode,
      maxItems: placement.maxItems,
      frequencyCapPerUser: placement.frequencyCapPerUser,
      promotionalAds,
      organicListings,
    };
  }

  private rankListings(listings: any[], rule: any, now: Date) {
    const nowMs = now.getTime();
    return [...listings]
      .map((item) => {
        const isFeatured =
          item.promotedUntil && new Date(item.promotedUntil).getTime() > nowMs;
        const ageHours = Math.max(
          0,
          (nowMs - new Date(item.createdAt).getTime()) / 3_600_000,
        );
        const recencyFactor = Math.max(0, 1 - ageHours / (24 * 30));
        const score =
          (item.isPinned ? rule.pinnedWeight : 0) +
          (isFeatured ? rule.featuredWeight : 0) +
          recencyFactor * rule.recencyWeight +
          (item.priorityScore || 0) * (rule.priorityWeight / 10);
        return { ...item, _rankScore: Math.round(score * 100) / 100 };
      })
      .sort((a, b) => b._rankScore - a._rankScore);
  }

  async trackPromotionalImpression(adId: string) {
    await this.prisma.promotionalAd.update({
      where: { id: adId },
      data: { impressionsCount: { increment: 1 } },
    });
    return { tracked: true };
  }

  async trackPromotionalClick(adId: string) {
    await this.prisma.promotionalAd.update({
      where: { id: adId },
      data: { clicksCount: { increment: 1 } },
    });
    return { tracked: true };
  }

  // -------------------------------------------------------------
  // ADMIN MANAGEMENT METHODS
  // -------------------------------------------------------------

  async listPlacements() {
    await this.ensureDefaultPlacementsAndRanking();
    return this.prisma.adPlacement.findMany({
      orderBy: [{ sortOrder: 'asc' }, { createdAt: 'asc' }],
      include: { _count: { select: { promotionalAds: true } } },
    });
  }

  async upsertPlacement(
    dto: UpsertAdPlacementDto,
    staffId: string,
    ipAddress?: string,
  ) {
    const existing = await this.prisma.adPlacement.findUnique({
      where: { slotKey: dto.slotKey },
    });

    const data: any = {
      slotKey: dto.slotKey,
      nameAr: dto.nameAr,
      nameEn: dto.nameEn,
      screenKey: dto.screenKey,
      isActive: dto.isActive ?? existing?.isActive ?? true,
      mode: dto.mode ?? existing?.mode ?? AdPlacementMode.MIXED,
      allowOrganic: dto.allowOrganic ?? existing?.allowOrganic ?? true,
      allowPromoted: dto.allowPromoted ?? existing?.allowPromoted ?? true,
      prioritizeFeatured:
        dto.prioritizeFeatured ?? existing?.prioritizeFeatured ?? true,
      allowedCategories:
        dto.allowedCategories ?? existing?.allowedCategories ?? [],
      maxItems: dto.maxItems ?? existing?.maxItems ?? 6,
      sortOrder: dto.sortOrder ?? existing?.sortOrder ?? 0,
      sortMethod: dto.sortMethod ?? existing?.sortMethod ?? 'RANKED',
      targetAudience: dto.targetAudience ?? existing?.targetAudience ?? 'all',
      startsAt:
        dto.startsAt !== undefined
          ? dto.startsAt
            ? new Date(dto.startsAt)
            : null
          : existing?.startsAt ?? null,
      endsAt:
        dto.endsAt !== undefined
          ? dto.endsAt
            ? new Date(dto.endsAt)
            : null
          : existing?.endsAt ?? null,
      maxImpressions:
        dto.maxImpressions !== undefined
          ? dto.maxImpressions
          : existing?.maxImpressions ?? null,
      frequencyCapPerUser:
        dto.frequencyCapPerUser !== undefined
          ? dto.frequencyCapPerUser
          : existing?.frequencyCapPerUser ?? null,
      targetingRules: (dto.targetingRules ?? existing?.targetingRules ?? {}) as any,
    };

    const saved = await this.prisma.adPlacement.upsert({
      where: { slotKey: dto.slotKey },
      update: data,
      create: data,
    });

    await this.securityAudit?.logEvent({
      action: existing ? 'AD_PLACEMENT_UPDATED' : 'AD_PLACEMENT_CREATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'ad_placement',
      targetId: saved.id,
      ipAddress,
      oldValue: existing ? { isActive: existing.isActive, mode: existing.mode, maxItems: existing.maxItems } : null,
      newValue: { isActive: saved.isActive, mode: saved.mode, maxItems: saved.maxItems },
    });

    return saved;
  }

  async listPromotionalAds() {
    return this.prisma.promotionalAd.findMany({
      orderBy: [{ createdAt: 'desc' }],
      include: {
        placement: { select: { id: true, slotKey: true, nameAr: true, nameEn: true } },
      },
    });
  }

  async createPromotionalAd(
    dto: CreatePromotionalAdDto,
    staffId: string,
    ipAddress?: string,
  ) {
    const placement = await this.prisma.adPlacement.findUnique({
      where: { id: dto.placementId },
    });
    if (!placement) {
      throw new NotFoundException('Target ad placement not found');
    }

    const created = await this.prisma.promotionalAd.create({
      data: {
        placementId: dto.placementId,
        titleAr: dto.titleAr,
        titleEn: dto.titleEn,
        subtitleAr: dto.subtitleAr ?? null,
        subtitleEn: dto.subtitleEn ?? null,
        imageUrl: dto.imageUrl ?? null,
        actionUrl: dto.actionUrl ?? null,
        targetSectionSlug: dto.targetSectionSlug ?? null,
        targetAudience: dto.targetAudience ?? 'all',
        priority: dto.priority ?? 0,
        status: dto.status ?? PromotionalAdStatus.ACTIVE,
        startsAt: dto.startsAt ? new Date(dto.startsAt) : null,
        endsAt: dto.endsAt ? new Date(dto.endsAt) : null,
        maxImpressions: dto.maxImpressions ?? null,
        createdByStaffId: staffId,
      },
    });

    await this.securityAudit?.logEvent({
      action: 'PROMOTIONAL_AD_CREATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'promotional_ad',
      targetId: created.id,
      ipAddress,
      newValue: { titleEn: created.titleEn, status: created.status, placementId: created.placementId },
    });

    return created;
  }

  async updatePromotionalAdStatus(
    adId: string,
    status: PromotionalAdStatus,
    staffId: string,
    ipAddress?: string,
  ) {
    const existing = await this.prisma.promotionalAd.findUnique({
      where: { id: adId },
    });
    if (!existing) throw new NotFoundException('Promotional ad not found');

    const updated = await this.prisma.promotionalAd.update({
      where: { id: adId },
      data: { status },
    });

    await this.securityAudit?.logEvent({
      action: 'PROMOTIONAL_AD_STATUS_UPDATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'promotional_ad',
      targetId: adId,
      ipAddress,
      oldValue: { status: existing.status },
      newValue: { status: updated.status },
    });

    return updated;
  }

  async getRankingRule() {
    await this.ensureDefaultPlacementsAndRanking();
    return this.prisma.adRankingRule.findUnique({ where: { name: 'default' } });
  }

  async updateRankingRule(
    dto: UpdateRankingRuleDto,
    staffId: string,
    ipAddress?: string,
  ) {
    const previous = await this.getRankingRule();
    const updated = await this.prisma.adRankingRule.update({
      where: { name: 'default' },
      data: {
        ...(dto.pinnedWeight !== undefined ? { pinnedWeight: dto.pinnedWeight } : {}),
        ...(dto.featuredWeight !== undefined ? { featuredWeight: dto.featuredWeight } : {}),
        ...(dto.recencyWeight !== undefined ? { recencyWeight: dto.recencyWeight } : {}),
        ...(dto.priorityWeight !== undefined ? { priorityWeight: dto.priorityWeight } : {}),
        ...(dto.categoryAffinityWeight !== undefined
          ? { categoryAffinityWeight: dto.categoryAffinityWeight }
          : {}),
        ...(dto.geoProximityWeight !== undefined
          ? { geoProximityWeight: dto.geoProximityWeight }
          : {}),
        ...(dto.userActivityWeight !== undefined
          ? { userActivityWeight: dto.userActivityWeight }
          : {}),
        updatedByStaffId: staffId,
      },
    });

    await this.securityAudit?.logEvent({
      action: 'AD_RANKING_RULE_UPDATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'ad_ranking_rule',
      targetId: updated.id,
      ipAddress,
      reason: dto.reason,
      oldValue: previous,
      newValue: updated,
    });

    return updated;
  }

  /**
   * Admin Listing Boost / Pin / Feature / Extend Expiry / Priority.
   * Never alters moderationStatus or bypasses moderation rules.
   */
  async updateListingPromotionControls(
    listingId: string,
    dto: AdminListingBoostDto,
    staffId: string,
    ipAddress?: string,
  ) {
    const existing = await this.prisma.listing.findUnique({
      where: { id: listingId },
      select: {
        id: true,
        title: true,
        isPinned: true,
        priorityScore: true,
        promotedUntil: true,
        expiresAt: true,
      },
    });
    if (!existing) throw new NotFoundException('Listing not found');

    const now = new Date();
    const data: any = {};
    if (dto.isPinned !== undefined) data.isPinned = dto.isPinned;
    if (dto.priorityScore !== undefined) data.priorityScore = dto.priorityScore;
    if (dto.extendDays !== undefined) {
      const base =
        existing.expiresAt && existing.expiresAt > now ? existing.expiresAt : now;
      data.expiresAt = new Date(
        base.getTime() + dto.extendDays * 24 * 60 * 60 * 1000,
      );
    }
    if (dto.featureDays !== undefined) {
      data.promotedUntil =
        dto.featureDays === 0
          ? null
          : new Date(now.getTime() + dto.featureDays * 24 * 60 * 60 * 1000);
    }

    const updated = await this.prisma.listing.update({
      where: { id: listingId },
      data,
    });

    await this.securityAudit?.logEvent({
      action: 'LISTING_PROMOTION_CONTROLS_UPDATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'listing',
      targetId: listingId,
      ipAddress,
      reason: dto.reason,
      oldValue: {
        isPinned: existing.isPinned,
        priorityScore: existing.priorityScore,
        promotedUntil: existing.promotedUntil,
        expiresAt: existing.expiresAt,
      },
      newValue: {
        isPinned: updated.isPinned,
        priorityScore: updated.priorityScore,
        promotedUntil: updated.promotedUntil,
        expiresAt: updated.expiresAt,
      },
    });

    return updated;
  }
}
