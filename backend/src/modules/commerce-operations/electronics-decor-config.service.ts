import { BadRequestException, Injectable } from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import {
  DEFAULT_ELECTRONICS_DECOR_CONFIG,
  ELECTRONICS_DECOR_SETTING_KEY,
  ElectronicsDecorConfig,
} from './electronics-decor-config.types';

const CACHE_TTL_MS = 30_000;

@Injectable()
export class ElectronicsDecorConfigService {
  private cachedConfig: ElectronicsDecorConfig | null = null;
  private cacheExpiresAt = 0;

  constructor(private readonly prisma: PrismaService) {}

  invalidateCache(): void {
    this.cachedConfig = null;
    this.cacheExpiresAt = 0;
  }

  async getConfig(): Promise<ElectronicsDecorConfig> {
    if (this.cachedConfig && Date.now() < this.cacheExpiresAt) {
      return this.cachedConfig;
    }

    const row = await this.prisma.platformSetting.findUnique({
      where: { key: ELECTRONICS_DECOR_SETTING_KEY },
    });

    const merged = this.mergeWithDefaults(
      (row?.value as Partial<ElectronicsDecorConfig> | null) ?? null,
      row?.updatedAt?.toISOString(),
    );

    this.cachedConfig = merged;
    this.cacheExpiresAt = Date.now() + CACHE_TTL_MS;
    return merged;
  }

  async getAdminConfigWithHistory() {
    const [config, auditHistory] = await Promise.all([
      this.getConfig(),
      this.prisma.auditLog.findMany({
        where: {
          action: {
            in: [
              'ELECTRONICS_DECOR_CONFIG_UPDATED',
              'PLATFORM_SETTING_UPDATED',
            ],
          },
          targetEntity: 'electronics_decor_config',
        },
        orderBy: { createdAt: 'desc' },
        take: 20,
      }),
    ]);

    return {
      config,
      auditHistory,
    };
  }

  async getAdminOverview() {
    const config = await this.getConfig();
    const lowStockThreshold = config.commercialSettings.lowStockThreshold;

    const categoryIds = await this.getSectionCategoryIds();

    const listingScope: Prisma.ListingWhereInput = {
      deletedAt: null,
      ...(categoryIds.length > 0 ? { categoryId: { in: categoryIds } } : {}),
    };

    const [
      totalProducts,
      activeProducts,
      pendingReviewProducts,
      outOfStockProducts,
      lowStockProducts,
      verifiedStores,
      recentOrdersCount,
    ] = await Promise.all([
      this.prisma.listing.count({ where: listingScope }),
      this.prisma.listing.count({
        where: {
          ...listingScope,
          moderationStatus: 'approved',
          publicationStatus: 'published',
          isAdminSuspended: false,
        },
      }),
      this.prisma.listing.count({
        where: { ...listingScope, moderationStatus: 'pending' },
      }),
      this.prisma.listing.count({
        where: {
          ...listingScope,
          OR: [
            { availableQuantity: { lte: 0 } },
            { availabilityStatus: 'out_of_stock' },
          ],
        },
      }),
      this.prisma.listing.count({
        where: {
          ...listingScope,
          availableQuantity: { gt: 0, lte: lowStockThreshold },
        },
      }),
      this.prisma.account.count({
        where: { verificationStatus: 'verified' },
      }),
      this.prisma.order.count({
        where: {
          status: { in: ['PENDING_SELLER', 'CONFIRMED', 'PROCESSING'] },
        },
      }),
    ]);

    return {
      sectionSlug: config.sectionSlug,
      totalProducts,
      activeProducts,
      pendingReviewProducts,
      outOfStockProducts,
      lowStockProducts,
      verifiedStores,
      recentOrdersCount,
      lowStockThreshold,
      generatedAt: new Date().toISOString(),
    };
  }

  async updateConfig(
    staffId: string,
    patch: Partial<ElectronicsDecorConfig>,
    requestId?: string,
  ): Promise<ElectronicsDecorConfig> {
    const current = await this.getConfig();
    const next = this.mergeWithDefaults(
      {
        ...current,
        ...patch,
        heroBanner: {
          ...current.heroBanner,
          ...(patch.heroBanner ?? {}),
        },
        storeStories: {
          ...current.storeStories,
          ...(patch.storeStories ?? {}),
        },
        productPolicies: {
          ...current.productPolicies,
          ...(patch.productPolicies ?? {}),
        },
        commercialSettings: {
          ...current.commercialSettings,
          ...(patch.commercialSettings ?? {}),
        },
        featureFlags: {
          ...current.featureFlags,
          ...(patch.featureFlags ?? {}),
        },
      },
      new Date().toISOString(),
    );

    this.validateConfig(next);
    next.version = (current.version ?? 1) + 1;

    await this.prisma.$transaction(async (tx) => {
      await tx.platformSetting.upsert({
        where: { key: ELECTRONICS_DECOR_SETTING_KEY },
        update: {
          value: next as unknown as Prisma.InputJsonValue,
          updatedByStaffId: staffId,
          updatedAt: new Date(),
          description:
            'Centralized Electronics & Home Decor marketplace configuration',
        },
        create: {
          key: ELECTRONICS_DECOR_SETTING_KEY,
          value: next as unknown as Prisma.InputJsonValue,
          updatedByStaffId: staffId,
          description:
            'Centralized Electronics & Home Decor marketplace configuration',
        },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'staff',
          actorId: staffId,
          action: 'ELECTRONICS_DECOR_CONFIG_UPDATED',
          targetEntity: 'electronics_decor_config',
          requestId: requestId ?? null,
          diffPayload: {
            previousVersion: current.version,
            newVersion: next.version,
            previous: current as unknown as Prisma.InputJsonValue,
            next: next as unknown as Prisma.InputJsonValue,
          },
        },
      });
    });

    this.invalidateCache();
    return this.getConfig();
  }

  private validateConfig(cfg: ElectronicsDecorConfig): void {
    const cs = cfg.commercialSettings;
    if (cs.maxDiscountPercent < 0 || cs.maxDiscountPercent > 90) {
      throw new BadRequestException(
        'maxDiscountPercent must be between 0 and 90',
      );
    }
    if (cs.defaultShippingFeeEgp < 0) {
      throw new BadRequestException('defaultShippingFeeEgp must be >= 0');
    }
    if (cs.freeShippingThresholdEgp < 0) {
      throw new BadRequestException('freeShippingThresholdEgp must be >= 0');
    }
    if (cs.returnWindowDays < 0 || cs.returnWindowDays > 60) {
      throw new BadRequestException(
        'returnWindowDays must be between 0 and 60',
      );
    }
    if (cs.lowStockThreshold < 1 || cs.lowStockThreshold > 500) {
      throw new BadRequestException(
        'lowStockThreshold must be between 1 and 500',
      );
    }
    if (cs.commissionPercent < 0 || cs.commissionPercent > 50) {
      throw new BadRequestException(
        'commissionPercent must be between 0 and 50',
      );
    }

    const pp = cfg.productPolicies;
    if (pp.minImages < 1 || pp.maxImages < pp.minImages || pp.maxImages > 20) {
      throw new BadRequestException(
        'minImages must be >= 1 and maxImages must be between minImages and 20',
      );
    }

    const hero = cfg.heroBanner;
    if (hero.imageUrl && hero.imageUrl.trim().length > 0) {
      const trimmed = hero.imageUrl.trim();
      if (
        !trimmed.startsWith('https://') &&
        !trimmed.startsWith('http://') &&
        !trimmed.startsWith('/')
      ) {
        throw new BadRequestException(
          'heroBanner.imageUrl must be a valid http(s) URL or relative path',
        );
      }
    }

    const stories = cfg.storeStories;
    if (stories.maxItems < 1 || stories.maxItems > 30) {
      throw new BadRequestException(
        'storeStories.maxItems must be between 1 and 30',
      );
    }
  }

  private mergeWithDefaults(
    raw: Partial<ElectronicsDecorConfig> | null,
    updatedAt?: string,
  ): ElectronicsDecorConfig {
    const base = DEFAULT_ELECTRONICS_DECOR_CONFIG;
    if (!raw) {
      return { ...base, updatedAt };
    }
    return {
      version: typeof raw.version === 'number' ? raw.version : base.version,
      sectionSlug: raw.sectionSlug || base.sectionSlug,
      defaultCategorySlug:
        raw.defaultCategorySlug || base.defaultCategorySlug,
      heroBanner: {
        ...base.heroBanner,
        ...(raw.heroBanner ?? {}),
      },
      storeStories: {
        ...base.storeStories,
        ...(raw.storeStories ?? {}),
        pinnedStoreIds: Array.isArray(raw.storeStories?.pinnedStoreIds)
          ? raw.storeStories.pinnedStoreIds.filter(
              (id): id is string => typeof id === 'string' && id.length > 0,
            )
          : base.storeStories.pinnedStoreIds,
        hiddenStoreIds: Array.isArray(raw.storeStories?.hiddenStoreIds)
          ? raw.storeStories.hiddenStoreIds.filter(
              (id): id is string => typeof id === 'string' && id.length > 0,
            )
          : base.storeStories.hiddenStoreIds,
      },
      quickCategories:
        Array.isArray(raw.quickCategories) && raw.quickCategories.length > 0
          ? [...raw.quickCategories].sort((a, b) => a.sortOrder - b.sortOrder)
          : base.quickCategories,
      homeSections:
        Array.isArray(raw.homeSections) && raw.homeSections.length > 0
          ? [...raw.homeSections].sort((a, b) => a.sortOrder - b.sortOrder)
          : base.homeSections,
      productPolicies: {
        ...base.productPolicies,
        ...(raw.productPolicies ?? {}),
      },
      commercialSettings: {
        ...base.commercialSettings,
        ...(raw.commercialSettings ?? {}),
      },
      featureFlags: {
        ...base.featureFlags,
        ...(raw.featureFlags ?? {}),
      },
      updatedAt,
    };
  }

  async getAdminStores() {
    const accounts = await this.prisma.account.findMany({
      where: {
        deletedAt: null,
        isActive: true,
        accountType: { in: ['store', 'company', 'showroom', 'merchant'] },
      },
      select: {
        id: true,
        displayName: true,
        slug: true,
        accountType: true,
        logoUrl: true,
        verificationStatus: true,
        _count: {
          select: { listings: true },
        },
      },
      orderBy: [{ verificationStatus: 'desc' }, { createdAt: 'desc' }],
      take: 60,
    });

    return accounts.map((acc) => ({
      id: acc.id,
      displayName: acc.displayName,
      slug: acc.slug,
      accountType: acc.accountType,
      logoUrl: acc.logoUrl,
      isVerified: acc.verificationStatus === 'verified',
      listingsCount: acc._count.listings,
    }));
  }

  private async getSectionCategoryIds(): Promise<string[]> {
    const root = await this.prisma.category.findFirst({
      where: {
        slug: { in: ['home-appliances', 'appliances-decor', 'electronics'] },
      },
      select: { id: true },
    });
    if (!root) return [];

    const children = await this.prisma.category.findMany({
      where: { OR: [{ id: root.id }, { parentId: root.id }] },
      select: { id: true },
    });
    return children.map((c) => c.id);
  }
}
