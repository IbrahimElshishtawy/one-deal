import { Injectable, NotFoundException, Optional } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';
import { PrismaService } from '../../core/database/prisma.service';
import { resolveCategoryDescendantIds } from '../../core/utils/category-hierarchy.util';
import { RedisService } from '../../core/redis/redis.service';
import {
  sanitizeAvatarUrl,
  sanitizeMediaList,
} from '../../core/utils/media-url.util';
import { HomeQueryDto } from './dto/home-query.dto';

const SECTION_SLUG_ALIASES: Record<string, string> = {
  'real-estate': 'real-estate',
  real_estate: 'real-estate',
  'home-appliances': 'home-appliances',
  home_appliances: 'home-appliances',
  'appliances-decor': 'home-appliances',
  appliances_decor: 'home-appliances',
  services: 'services',
  'services-engineering': 'services',
  services_engineering: 'services',
  'home-services': 'services',
  'building-materials': 'building-materials',
  building_materials: 'building-materials',
  'construction-electrical': 'building-materials',
  construction_electrical: 'building-materials',
  cars: 'cars',
  'cars-maintenance': 'cars',
  cars_maintenance: 'cars',
  fashion: 'fashion',
  'fashion-accessories': 'fashion',
  fashion_accessories: 'fashion',
};

@Injectable()
export class HomeService {
  static readonly SCHEMA_VERSION = '1.0';
  static readonly PRICE_FRESHNESS_TTL_SECONDS = 60;
  constructor(
    private readonly prisma: PrismaService,
    private readonly configService: ConfigService,
    @Optional() private readonly redis?: RedisService,
  ) {}

  private buildBaseWhere(query: HomeQueryDto) {
    const where: any = {
      publicationStatus: 'published',
      deletedAt: null,
    };

    const isProd =
      this.configService.get<string>('NODE_ENV', 'development') ===
      'production';
    const enableDemo =
      this.configService.get<boolean>('ENABLE_DEMO_DATA', false) === true;

    if (isProd && !enableDemo) {
      where.isDemo = false;
    }

    if (query.cityId) {
      where.area = { cityId: query.cityId };
    } else if (query.governorateId) {
      where.area = { city: { governorateId: query.governorateId } };
    }

    return where;
  }

  private async applyCategoryFilter(where: any, categorySlug?: string) {
    if (!categorySlug) return;
    const hyphenSlug = categorySlug.toLowerCase().replace(/_/g, '-');
    const underscoreSlug = categorySlug.toLowerCase().replace(/-/g, '_');
    const category = await this.prisma.category.findFirst({
      where: {
        OR: [
          { slug: hyphenSlug },
          { slug: underscoreSlug },
          { slug: categorySlug },
        ],
      },
      include: { children: { select: { id: true } } },
    });

    if (category) {
      const descendantIds = await resolveCategoryDescendantIds(
        this.prisma,
        category.id,
        category.children.map((c) => c.id),
      );
      where.categoryId = { in: descendantIds };
    }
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
      take: 3,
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

  private readonly demandListingInclude = {
    ...this.listingInclude,
    _count: {
      select: {
        favorites: true,
        bookings: true,
        purchaseRequests: true,
        conversations: true,
      },
    },
  };

  private computeDemandScore(item: any): {
    requestsCount: number;
    favoritesCount: number;
    viewsCount: number;
    refreshedTime: number;
  } {
    const bookingsCount = item._count?.bookings ?? 0;
    const purchaseRequestsCount = item._count?.purchaseRequests ?? 0;
    const conversationsCount = item._count?.conversations ?? 0;
    const contactRevealsCount = item.contactRevealsCount ?? 0;
    const favoritesCount = item._count?.favorites ?? 0;
    const viewsCount = item.viewsCount ?? 0;
    const refreshedTime = item.refreshedAt
      ? new Date(item.refreshedAt).getTime()
      : 0;

    return {
      requestsCount:
        bookingsCount +
        purchaseRequestsCount +
        conversationsCount +
        contactRevealsCount,
      favoritesCount,
      viewsCount,
      refreshedTime,
    };
  }

  private sortByDemand<T>(items: T[]): T[] {
    return [...items].sort((a, b) => {
      const da = this.computeDemandScore(a);
      const db = this.computeDemandScore(b);
      if (db.requestsCount !== da.requestsCount) {
        return db.requestsCount - da.requestsCount;
      }
      if (db.favoritesCount !== da.favoritesCount) {
        return db.favoritesCount - da.favoritesCount;
      }
      if (db.viewsCount !== da.viewsCount) {
        return db.viewsCount - da.viewsCount;
      }
      return db.refreshedTime - da.refreshedTime;
    });
  }

  private async resolveServiceCategoryIds(): Promise<string[]> {
    const servicesCategory = await this.prisma.category.findFirst({
      where: {
        OR: [
          { slug: 'services' },
          { slug: 'home-services' },
          { slug: 'services-engineering' },
        ],
        isActive: true,
      },
      include: { children: { select: { id: true } } },
    });

    if (!servicesCategory) return [];
    return resolveCategoryDescendantIds(
      this.prisma,
      servicesCategory.id,
      servicesCategory.children.map((c) => c.id),
    );
  }

  private mapListing(item: any, now: Date) {
    const attrs = (item.attributes as any) || {};
    const catSlug = item.category?.slug ?? null;
    const cleanMedia = sanitizeMediaList(item.media, catSlug);
    const primaryUrl = cleanMedia[0]?.publicUrl ?? null;
    const thumbUrl = cleanMedia[0]?.thumbnailUrl ?? primaryUrl;
    return {
      id: item.id,
      title: item.title,
      description: item.description,
      price: Number(item.price),
      currency: item.currency || 'EGP',
      condition: attrs.condition || 'USED',
      listingKind: item.listingKind,
      isDemo: item.isDemo,
      isFeatured: Boolean(item.promotedUntil && item.promotedUntil > now),
      categoryId: item.categoryId,
      category: item.category,
      governorateName: item.area?.city?.governorate?.nameAr ?? '',
      cityName: item.area?.city?.nameAr ?? '',
      areaName: item.area?.nameAr ?? '',
      location: item.area?.city
        ? `${item.area.city.nameAr}، ${item.area.city.governorate?.nameAr ?? ''}`
        : '',
      primaryImageUrl: primaryUrl,
      imageUrl: primaryUrl,
      thumbnail: thumbUrl,
      media: cleanMedia,
      attributes: attrs,
      viewsCount: item.viewsCount,
      favoritesCount: item._count?.favorites ?? 0,
      requestsCount: this.computeDemandScore(item).requestsCount,
      sellerName: item.account?.displayName ?? '',
      sellerType: item.account?.accountType ?? 'individual',
      sellerAvatarUrl: sanitizeAvatarUrl(item.account?.logoUrl, catSlug),
      isVerified: item.account?.verificationStatus === 'approved',
      refreshedAt: item.refreshedAt,
      createdAt: item.createdAt,
    };
  }

  /**
   * Returns active root categories with subcategories and aggregated live listing counts (no N+1).
   */
  async getPopularCategories() {
    const homeVer = (await this.redis?.get<number>('home:feed:ver')) ?? 1;
    const cacheKey = `home:popular-categories:v${homeVer}`;
    const compute = async () => {
      const isProd =
        this.configService.get<string>('NODE_ENV', 'development') ===
        'production';
      const enableDemo =
        this.configService.get<boolean>('ENABLE_DEMO_DATA', false) === true;

      const listingWhere: any = {
        publicationStatus: 'published',
        deletedAt: null,
      };
      if (isProd && !enableDemo) {
        listingWhere.isDemo = false;
      }

      const [rootCategories, groupedCounts] = await Promise.all([
        this.prisma.category.findMany({
          where: { parentId: null, isActive: true },
          orderBy: { sortOrder: 'asc' },
          include: {
            children: {
              where: { isActive: true },
              orderBy: { sortOrder: 'asc' },
            },
          },
        }),
        this.prisma.listing.groupBy({
          by: ['categoryId'],
          where: listingWhere,
          _count: { _all: true },
        }),
      ]);

      const countByCatId = new Map<string, number>();
      for (const row of groupedCounts) {
        countByCatId.set(row.categoryId, row._count._all);
      }

      const result = rootCategories.map((root) => {
        const childrenWithCounts = root.children.map((sub) => ({
          ...sub,
          listingsCount: countByCatId.get(sub.id) ?? 0,
        }));
        const totalCount =
          (countByCatId.get(root.id) ?? 0) +
          childrenWithCounts.reduce((acc, s) => acc + s.listingsCount, 0);

        return {
          ...root,
          listingsCount: totalCount,
          children: childrenWithCounts,
        };
      });

      return result;
    };

    if (this.redis?.getOrSet) {
      return this.redis.getOrSet(cacheKey, 120, compute);
    }
    const cached = await this.redis?.get<any[]>(cacheKey);
    if (cached) return cached;
    const result = await compute();
    await this.redis?.set(cacheKey, result, 120);
    return result;
  }

  async getFeaturedListings(query: HomeQueryDto) {
    const limit = query.limit ?? 10;
    const now = new Date();
    const where = this.buildBaseWhere(query);
    where.promotedUntil = { gt: now };
    await this.applyCategoryFilter(where, query.categorySlug);

    const items = await this.prisma.listing.findMany({
      where,
      take: limit,
      orderBy: [{ promotedUntil: 'desc' }, { refreshedAt: 'desc' }],
      include: this.listingInclude,
    });

    return items.map((item) => this.mapListing(item, now));
  }

  async getLatestListings(query: HomeQueryDto) {
    const limit = query.limit ?? 12;
    const now = new Date();
    const where = this.buildBaseWhere(query);
    await this.applyCategoryFilter(where, query.categorySlug);

    const items = await this.prisma.listing.findMany({
      where,
      take: limit,
      orderBy: [{ refreshedAt: 'desc' }, { createdAt: 'desc' }],
      include: this.listingInclude,
    });

    return items.map((item) => this.mapListing(item, now));
  }

  async getRecommendedListings(query: HomeQueryDto) {
    const limit = query.limit ?? 10;
    const now = new Date();
    const where = this.buildBaseWhere(query);
    await this.applyCategoryFilter(where, query.categorySlug);

    const items = await this.prisma.listing.findMany({
      where,
      take: limit,
      orderBy: [{ viewsCount: 'desc' }, { refreshedAt: 'desc' }],
      include: this.listingInclude,
    });

    return items.map((item) => this.mapListing(item, now));
  }

  /**
   * Most Requested Services — published service listings ranked by real demand
   * signals (bookings, purchase requests, conversations, contact reveals,
   * favorites, and views). Never fabricates items or mixes non-services.
   */
  async getMostRequestedServices(query: HomeQueryDto) {
    const limit = query.limit ?? 8;
    const now = new Date();
    const where = this.buildBaseWhere(query);
    const serviceCategoryIds = await this.resolveServiceCategoryIds();

    if (serviceCategoryIds.length > 0) {
      where.OR = [
        { listingKind: 'service' },
        { categoryId: { in: serviceCategoryIds } },
      ];
    } else {
      where.listingKind = 'service';
    }

    const candidateLimit = Math.min(Math.max(limit * 4, 24), 60);
    const candidates = await this.prisma.listing.findMany({
      where,
      take: candidateLimit,
      orderBy: [
        { contactRevealsCount: 'desc' },
        { viewsCount: 'desc' },
        { refreshedAt: 'desc' },
      ],
      include: this.demandListingInclude,
    });

    return this.sortByDemand(candidates)
      .slice(0, limit)
      .map((item) => this.mapListing(item, now));
  }

  /**
   * Most Requested Offers — published non-service marketplace offers ranked by
   * real demand/interaction signals (purchase requests, inquiries, bookings,
   * contact reveals, favorites, and views). Distinct from Featured Offers
   * (`promotedUntil > now`).
   */
  async getMostRequestedOffers(query: HomeQueryDto) {
    const limit = query.limit ?? 8;
    const now = new Date();
    const where = this.buildBaseWhere(query);
    await this.applyCategoryFilter(where, query.categorySlug);

    if (!query.categorySlug) {
      const serviceCategoryIds = await this.resolveServiceCategoryIds();
      where.listingKind = { not: 'service' };
      if (serviceCategoryIds.length > 0) {
        where.categoryId = { notIn: serviceCategoryIds };
      }
    }

    const candidateLimit = Math.min(Math.max(limit * 4, 24), 60);
    const candidates = await this.prisma.listing.findMany({
      where,
      take: candidateLimit,
      orderBy: [
        { contactRevealsCount: 'desc' },
        { viewsCount: 'desc' },
        { refreshedAt: 'desc' },
      ],
      include: this.demandListingInclude,
    });

    return this.sortByDemand(candidates)
      .slice(0, limit)
      .map((item) => this.mapListing(item, now));
  }

  /**
   * Aggregated Home Feed endpoint — fetches all sections in parallel with short-TTL Redis caching.
   */
  async getHomeFeed(query: HomeQueryDto) {
    const feedVer = (await this.redis?.get<number>('home:feed:ver')) ?? 0;
    const hash = crypto
      .createHash('sha1')
      .update(JSON.stringify(query))
      .digest('hex');
    const cacheKey = `home:feed:v${feedVer}:${hash}`;
    const compute = async () => {
      const [
        categories,
        featured,
        mostRequestedServices,
        mostRequestedOffers,
        latest,
        recommended,
      ] = await Promise.all([
        this.getPopularCategories(),
        this.getFeaturedListings({ ...query, limit: query.limit ?? 10 }),
        this.getMostRequestedServices({ ...query, limit: query.limit ?? 8 }),
        this.getMostRequestedOffers({ ...query, limit: query.limit ?? 8 }),
        this.getLatestListings({ ...query, limit: query.limit ?? 12 }),
        this.getRecommendedListings({ ...query, limit: query.limit ?? 10 }),
      ]);

      const promotions = this.getSectionPromotions('main-hub');

      return {
        schemaVersion: HomeService.SCHEMA_VERSION,
        generatedAt: new Date().toISOString(),
        priceFreshnessTtlSeconds: HomeService.PRICE_FRESHNESS_TTL_SECONDS,
        categories,
        featured,
        mostRequestedServices,
        mostRequestedOffers,
        latest,
        recommended,
        promotions,
      };
    };

    if (this.redis?.getOrSet) {
      return this.redis.getOrSet(cacheKey, 30, compute);
    }
    const cached = await this.redis?.get<any>(cacheKey);
    if (cached) return cached;
    const payload = await compute();
    await this.redis?.set(cacheKey, payload, 30);
    return payload;
  }

  /**
   * Server-driven Section Home Feed for each of the 6 independent sections.
   * Returns section metadata, subcategories with counts, promotions, live previews,
   * featured/latest/recommended listings, verified providers, and DB-driven filterConfig.
   */
  async getSectionHome(rawSlug: string, query: HomeQueryDto) {
    const normalizedInput = rawSlug.trim().toLowerCase();
    const canonicalSlug =
      SECTION_SLUG_ALIASES[normalizedInput] ??
      normalizedInput.replace(/_/g, '-');

    const feedVer = (await this.redis?.get<number>('home:feed:ver')) ?? 0;
    const hash = crypto
      .createHash('sha1')
      .update(JSON.stringify({ canonicalSlug, ...query }))
      .digest('hex');
    const cacheKey = `home:section:v${feedVer}:${canonicalSlug}:${hash}`;
    const compute = async () => {
      const rootCategory = await this.prisma.category.findFirst({
        where: { slug: canonicalSlug, isActive: true },
        include: {
          children: {
            where: { isActive: true },
            orderBy: { sortOrder: 'asc' },
            include: {
              fields: {
                where: { isActive: true, isFilterable: true },
                orderBy: { sortOrder: 'asc' },
              },
            },
          },
          fields: {
            where: { isActive: true, isFilterable: true },
            orderBy: { sortOrder: 'asc' },
          },
        },
      });

      if (!rootCategory) {
        throw new NotFoundException(`Section '${rawSlug}' not found`);
      }

      const allCategoryIds = await resolveCategoryDescendantIds(
        this.prisma,
        rootCategory.id,
        rootCategory.children.map((c) => c.id),
      );

      const baseWhere = this.buildBaseWhere(query);
      baseWhere.categoryId = { in: allCategoryIds };

      const limit = query.limit ?? 12;
      const now = new Date();

      const [groupedCounts, featuredRows, latestRows, recommendedRows] =
        await Promise.all([
          this.prisma.listing.groupBy({
            by: ['categoryId'],
            where: {
              ...this.buildBaseWhere(query),
              categoryId: { in: allCategoryIds },
            },
            _count: { _all: true },
          }),
          this.prisma.listing.findMany({
            where: { ...baseWhere, promotedUntil: { gt: now } },
            take: Math.min(limit, 10),
            orderBy: [{ promotedUntil: 'desc' }, { refreshedAt: 'desc' }],
            include: this.listingInclude,
          }),
          this.prisma.listing.findMany({
            where: baseWhere,
            take: limit,
            orderBy: [{ refreshedAt: 'desc' }, { createdAt: 'desc' }],
            include: this.listingInclude,
          }),
          this.prisma.listing.findMany({
            where: baseWhere,
            take: Math.min(limit, 10),
            orderBy: [{ viewsCount: 'desc' }, { refreshedAt: 'desc' }],
            include: this.listingInclude,
          }),
        ]);

      const countByCatId = new Map<string, number>();
      for (const row of groupedCounts) {
        countByCatId.set(row.categoryId, row._count._all);
      }

      const subcategories = rootCategory.children.map((sub) => ({
        id: sub.id,
        parentId: sub.parentId,
        slug: sub.slug,
        nameAr: sub.nameAr,
        nameEn: sub.nameEn,
        iconUrl: sub.iconUrl,
        sortOrder: sub.sortOrder,
        listingsCount: countByCatId.get(sub.id) ?? 0,
      }));

      const totalListingsCount =
        (countByCatId.get(rootCategory.id) ?? 0) +
        subcategories.reduce((acc, s) => acc + s.listingsCount, 0);

      const featured = featuredRows.map((item) => this.mapListing(item, now));
      const latest = latestRows.map((item) => this.mapListing(item, now));
      const recommended = recommendedRows.map((item) =>
        this.mapListing(item, now),
      );

      // Live previews derived from real listings with images (for Real Estate & Cars)
      const livePreviewSource = featured.length > 0 ? featured : latest;
      const livePreviews =
        canonicalSlug === 'real-estate' || canonicalSlug === 'cars'
          ? livePreviewSource.slice(0, 8).map((item) => ({
              listingId: item.id,
              title: item.title,
              price: item.price,
              currency: item.currency,
              imageUrl: item.primaryImageUrl,
              mediaCount: Math.max(item.media.length, 1),
              sellerName: item.sellerName,
              isVerified: item.isVerified,
              createdAt: item.createdAt,
            }))
          : [];

      // Aggregate unique verified providers from real section listings
      const providerMap = new Map<string, any>();
      for (const row of [...featuredRows, ...recommendedRows, ...latestRows]) {
        const acc = row.account;
        if (acc && !providerMap.has(acc.id)) {
          providerMap.set(acc.id, {
            id: acc.id,
            displayName: acc.displayName,
            slug: acc.slug,
            accountType: acc.accountType,
            logoUrl: sanitizeAvatarUrl(acc.logoUrl, canonicalSlug),
            isVerified: acc.verificationStatus === 'approved',
            specialtyAr: row.category?.nameAr ?? rootCategory.nameAr,
            specialtyEn: row.category?.nameEn ?? rootCategory.nameEn,
            listingsCount: 1,
          });
        } else if (acc && providerMap.has(acc.id)) {
          providerMap.get(acc.id).listingsCount += 1;
        }
        if (providerMap.size >= 8) break;
      }

      // Hydrate exact published listingsCount per provider in this section
      const providerIds = Array.from(providerMap.keys());
      if (providerIds.length > 0 && typeof this.prisma.listing.groupBy === 'function') {
        try {
          const providerCounts = await this.prisma.listing.groupBy({
            by: ['accountId'],
            where: {
              ...baseWhere,
              accountId: { in: providerIds },
            },
            _count: { _all: true },
          });
          for (const pc of providerCounts) {
            if (pc.accountId && providerMap.has(pc.accountId)) {
              providerMap.get(pc.accountId).listingsCount = pc._count._all;
            }
          }
        } catch {
          // Fallback to sample count if groupBy is unavailable
        }
      }

      // Build server-driven Filter Configuration from DB CategoryField rows
      const fieldMap = new Map<string, any>();
      for (const f of [
        ...rootCategory.fields,
        ...rootCategory.children.flatMap((c) => c.fields),
      ]) {
        if (!fieldMap.has(f.fieldKey)) {
          const rules = (f.validationRules as Record<string, any>) || {};
          fieldMap.set(f.fieldKey, {
            key: f.fieldKey,
            labelAr: f.labelAr,
            labelEn: f.labelEn,
            type: f.fieldType,
            options: Array.isArray(rules.options) ? rules.options : [],
            sortOrder: f.sortOrder,
          });
        }
      }

      const filterConfig = {
        sectionSlug: canonicalSlug,
        supportsPriceRange: true,
        supportsLocation: true,
        supportsCondition:
          canonicalSlug === 'home-appliances' ||
          canonicalSlug === 'cars' ||
          canonicalSlug === 'fashion',
        supportsListingKind:
          canonicalSlug === 'real-estate' || canonicalSlug === 'cars',
        listingKindOptions:
          canonicalSlug === 'real-estate' || canonicalSlug === 'cars'
            ? [
                { value: 'sale', labelAr: 'للبيع', labelEn: 'For Sale' },
                { value: 'rent', labelAr: 'للإيجار', labelEn: 'For Rent' },
              ]
            : [],
        sortOptions: [
          { value: 'newest', labelAr: 'الأحدث', labelEn: 'Newest' },
          {
            value: 'price_asc',
            labelAr: 'السعر: الأقل للأعلى',
            labelEn: 'Price: Low to High',
          },
          {
            value: 'price_desc',
            labelAr: 'السعر: الأعلى للأقل',
            labelEn: 'Price: High to Low',
          },
        ],
        fields: Array.from(fieldMap.values()).sort(
          (a, b) => a.sortOrder - b.sortOrder,
        ),
      };

      return {
        schemaVersion: HomeService.SCHEMA_VERSION,
        generatedAt: now.toISOString(),
        priceFreshnessTtlSeconds: HomeService.PRICE_FRESHNESS_TTL_SECONDS,
        section: {
          id: rootCategory.id,
          slug: rootCategory.slug,
          canonicalSlug,
          nameAr: rootCategory.nameAr,
          nameEn: rootCategory.nameEn,
          iconUrl: rootCategory.iconUrl,
          sortOrder: rootCategory.sortOrder,
          listingsCount: totalListingsCount,
          subcategories,
        },
        promotions: this.getSectionPromotions(canonicalSlug),
        livePreviews,
        featured,
        latest,
        recommended,
        providers: Array.from(providerMap.values()),
        filterConfig,
      };
    };

    if (this.redis?.getOrSet) {
      return this.redis.getOrSet(cacheKey, 30, compute);
    }
    const cached = await this.redis?.get<any>(cacheKey);
    if (cached) return cached;
    const payload = await compute();
    await this.redis?.set(cacheKey, payload, 30);
    return payload;
  }

  private getSectionPromotions(sectionSlug: string) {
    switch (sectionSlug) {
      case 'real-estate':
        return [
          {
            id: 'promo-re-1',
            badgeAr: 'عقارات مميزة',
            badgeEn: 'Featured Properties',
            titleAr: 'شقتك أو فيلتك بأفضل أنظمة تقسيط',
            titleEn: 'Apartments & Villas with Flexible Installments',
            subtitleAr: 'وحدات موثقة للبيع والإيجار من مطورين وملاك معتمدين',
            subtitleEn: 'Verified units for sale and rent across Egypt',
            ctaAr: 'تصفح العقارات',
            ctaEn: 'Browse Properties',
            categorySlug: 'real-estate',
            imageUrl:
              'https://images.unsplash.com/photo-1600596542815-ffad4c1539a9?auto=format&fit=crop&w=1000&q=80',
          },
        ];
      case 'home-appliances':
        return [
          {
            id: 'promo-app-1',
            badgeAr: 'عرض اليوم',
            badgeEn: 'Deal of the Day',
            titleAr: 'خصم يصل إلى 30% على الأجهزة الكهربائية',
            titleEn: 'Up to 30% Off Home Appliances',
            subtitleAr: 'أحدث الموديلات السمارت بضمان الوكيل وتوصيل سريع',
            subtitleEn:
              'Latest smart models with official warranty & fast delivery',
            ctaAr: 'تسوق الآن',
            ctaEn: 'Shop Now',
            categorySlug: 'home-appliances',
            imageUrl:
              'https://images.unsplash.com/photo-1556911220-bff31c812dba?auto=format&fit=crop&w=1000&q=80',
          },
        ];
      case 'services':
        return [
          {
            id: 'promo-srv-1',
            badgeAr: 'خدمة فورية معتمدة',
            badgeEn: 'Verified Instant Service',
            titleAr: 'خصم 20% على صيانة وتأسيس السباكة والتكييف',
            titleEn: '20% Off AC, Plumbing & Engineering Services',
            subtitleAr: 'فنيين معتمدين وضمان شامل على كل أعمال الصيانة',
            subtitleEn: 'Certified technicians with full service warranty',
            ctaAr: 'احجز فني الآن',
            ctaEn: 'Book Technician',
            categorySlug: 'services',
            imageUrl:
              'https://images.unsplash.com/photo-1581578731548-c64695cc6952?auto=format&fit=crop&w=1000&q=80',
          },
        ];
      case 'building-materials':
        return [
          {
            id: 'promo-bm-1',
            badgeAr: 'خصم كميات',
            badgeEn: 'Bulk Discount',
            titleAr: 'باقة تأسيس الكهرباء والسباكة ومواد البناء',
            titleEn: 'Bulk Construction & Electrical Packages',
            subtitleAr: 'خصم حتى 12% للطلبيات الكبيرة شامل الضمان وتوريد فوري',
            subtitleEn: 'Up to 12% off bulk orders with direct site delivery',
            ctaAr: 'احصل على العرض',
            ctaEn: 'Get Offer',
            categorySlug: 'building-materials',
            imageUrl:
              'https://images.unsplash.com/photo-1504307651254-35680f356dfd?auto=format&fit=crop&w=1000&q=80',
          },
        ];
      case 'cars':
        return [
          {
            id: 'promo-cars-1',
            badgeAr: 'تقسيط مرن',
            badgeEn: 'Flexible Financing',
            titleAr: 'عربية أحلامك بسعر مفيش زيه',
            titleEn: 'Drive Your Dream Car Today',
            subtitleAr: 'أفضل السيارات المستعملة والجديدة مع أنظمة تقسيط مرنة',
            subtitleEn:
              'New & certified pre-owned vehicles with easy installments',
            ctaAr: 'تصفح السيارات',
            ctaEn: 'Browse Cars',
            categorySlug: 'cars',
            imageUrl:
              'https://images.unsplash.com/photo-1549317661-bd32c8ce0db2?auto=format&fit=crop&w=1000&q=80',
          },
        ];
      case 'fashion':
        return [
          {
            id: 'promo-fash-1',
            badgeAr: 'وصول حديث',
            badgeEn: 'New Arrivals',
            titleAr: 'تشكيلة الموسم الجديد وصلت!',
            titleEn: 'New Season Collection Has Arrived!',
            subtitleAr: 'أحدث صيحات الموضة والأناقة من أشهر الماركات',
            subtitleEn:
              'Latest fashion trends, footwear, watches & accessories',
            ctaAr: 'تسوق التشكيلة',
            ctaEn: 'Shop Collection',
            categorySlug: 'fashion',
            imageUrl:
              'https://images.unsplash.com/photo-1441986300917-64674bd600d8?auto=format&fit=crop&w=1000&q=80',
          },
        ];
      default:
        return [
          {
            id: 'promo-building-materials',
            badgeAr: 'خامات التأسيس',
            badgeEn: 'Construction Essentials',
            titleAr: 'ابنِ بيتك على أساس متين',
            titleEn: 'Build Your Home on a Solid Foundation',
            subtitleAr: 'حديد، إسمنت، طوب وكافة مواد البناء بأعلى جودة',
            subtitleEn:
              'Steel, cement, bricks & building materials at best prices',
            ctaAr: 'تصفح المواد',
            ctaEn: 'Browse Materials',
            categorySlug: 'building-materials',
            imageUrl:
              'https://images.unsplash.com/photo-1504307651254-35680f356dfd?auto=format&fit=crop&w=1000&q=80',
          },
          {
            id: 'promo-real-estate',
            badgeAr: 'عقارات مميزة',
            badgeEn: 'Featured Properties',
            titleAr: 'شقتك أو فيلتك في أرقى المناطق',
            titleEn: 'Find Your Dream Home Across Egypt',
            subtitleAr:
              'شقق، فيلات، وأراضٍ للبيع والإيجار من مطورين وملاك معتمدين',
            subtitleEn: 'Apartments, villas & lands from verified sellers',
            ctaAr: 'استكشف العقارات',
            ctaEn: 'Explore Real Estate',
            categorySlug: 'real-estate',
            imageUrl:
              'https://images.unsplash.com/photo-1600596542815-ffad4c1539a9?auto=format&fit=crop&w=1000&q=80',
          },
          {
            id: 'promo-cars',
            badgeAr: 'عروض السيارات',
            badgeEn: 'Top Car Deals',
            titleAr: 'عربية أحلامك بسعر مفيش زيه',
            titleEn: 'Your Next Car at Unbeatable Value',
            subtitleAr: 'سيارات زيرو ومستعملة بحالة ممتازة وقطع غيار أصلية',
            subtitleEn: 'Verified sedans, SUVs & genuine spare parts',
            ctaAr: 'تصفح السيارات',
            ctaEn: 'Browse Cars',
            categorySlug: 'cars',
            imageUrl:
              'https://images.unsplash.com/photo-1549317661-bd32c8ce0db2?auto=format&fit=crop&w=1000&q=80',
          },
        ];
    }
  }

  private resolveDepartmentDomain(slug: string): string {
    switch (slug.trim().toLowerCase()) {
      case 'home-appliances':
        return 'commerce';
      case 'real-estate':
        return 'real_estate';
      case 'services':
        return 'service';
      default:
        return slug.trim().toLowerCase() || 'general';
    }
  }

  /**
   * Global Stores Directory ("كل المتاجر — Deal One Stores").
   * Dynamically discovers all active root departments from the database and
   * returns real, department-isolated stores with published listings in each.
   */
  async getGlobalStoresDirectory(
    opts: { q?: string; limitPerDepartment?: number } = {},
  ) {
    const limitPerDept = Math.min(Math.max(1, opts.limitPerDepartment ?? 6), 20);
    const queryText = opts.q?.trim() ?? '';

    const rootCategories = await this.prisma.category.findMany({
      where: {
        parentId: null,
        isActive: true,
      },
      orderBy: { sortOrder: 'asc' },
      select: {
        id: true,
        slug: true,
        nameAr: true,
        nameEn: true,
        iconUrl: true,
      },
    });

    const departments = await Promise.all(
      rootCategories.map(async (cat: any) => {
        const slug = String(cat.slug ?? '').trim().toLowerCase();
        const deptMatchesQuery =
          queryText.length > 0 &&
          (String(cat.nameAr ?? '').toLowerCase().includes(queryText.toLowerCase()) ||
            String(cat.nameEn ?? '').toLowerCase().includes(queryText.toLowerCase()) ||
            slug.includes(queryText.toLowerCase()));

        const storePage = await this.getSectionStores(slug, {
          q: deptMatchesQuery ? undefined : queryText,
          sort: 'products_desc',
          page: 1,
          limit: limitPerDept,
        });

        const domain = this.resolveDepartmentDomain(slug);
        return {
          id: cat.id,
          slug,
          nameAr: cat.nameAr,
          nameEn: cat.nameEn,
          iconUrl: cat.iconUrl ?? null,
          domain,
          totalStores: storePage.meta.total,
          stores: storePage.items.map((s) => ({
            ...s,
            departmentSlug: slug,
            domain,
          })),
        };
      }),
    );

    const visibleDepartments = departments.filter((d) => d.totalStores > 0);
    return {
      query: queryText || null,
      departments: visibleDepartments,
    };
  }

  /**
   * Returns paginated, department-isolated stores that have real published
   * listings in `sectionSlug`. Never returns stores from other departments or
   * fabricated ratings/counts.
   */
  async getSectionStores(
    sectionSlug: string,
    opts: { q?: string; sort?: string; page?: number; limit?: number } = {},
  ) {
    const slug = sectionSlug.trim().toLowerCase();
    const page = Math.max(1, opts.page ?? 1);
    const limit = Math.min(Math.max(1, opts.limit ?? 20), 50);
    const skip = (page - 1) * limit;

    const publishedSectionListingWhere: any = {
      deletedAt: null,
      publicationStatus: 'published',
      moderationStatus: 'approved',
      isAdminSuspended: false,
      category: {
        OR: [
          { slug },
          { parent: { slug } },
          { parent: { parent: { slug } } },
        ],
      },
    };

    const accountWhere: any = {
      isActive: true,
      deletedAt: null,
      listings: {
        some: publishedSectionListingWhere,
      },
      ...(opts.q && opts.q.trim().length > 0
        ? {
            OR: [
              { displayName: { contains: opts.q.trim(), mode: 'insensitive' } },
              { bio: { contains: opts.q.trim(), mode: 'insensitive' } },
            ],
          }
        : {}),
    };

    const [total, accounts] = await Promise.all([
      this.prisma.account.count({ where: accountWhere }),
      this.prisma.account.findMany({
        where: accountWhere,
        skip,
        take: limit,
        orderBy:
          opts.sort === 'newest'
            ? { createdAt: 'desc' }
            : { verificationStatus: 'asc' },
        select: {
          id: true,
          displayName: true,
          slug: true,
          bio: true,
          logoUrl: true,
          bannerUrl: true,
          verificationStatus: true,
          verificationTier: true,
          _count: {
            select: {
              listings: {
                where: publishedSectionListingWhere,
              },
            },
          },
        },
      }),
    ]);

    const items = accounts.map((acc: any) => ({
      id: acc.id,
      displayName: acc.displayName,
      slug: acc.slug,
      description: acc.bio ?? null,
      logoUrl: acc.logoUrl ?? null,
      bannerUrl: acc.bannerUrl ?? null,
      isVerified: acc.verificationStatus === 'approved',
      verificationTier: acc.verificationTier ?? 'NONE',
      listingsCount: acc._count?.listings ?? 0,
      avgRating: null as number | null,
      reviewsCount: 0,
    }));

    if (opts.sort === 'products_desc') {
      items.sort((a, b) => b.listingsCount - a.listingsCount);
    }

    return {
      sectionSlug: slug,
      items,
      meta: {
        total,
        page,
        limit,
        totalPages: Math.max(1, Math.ceil(total / limit)),
      },
    };
  }

  /**
   * Returns a store's public profile and its published products STRICTLY
   * isolated to `sectionSlug`. Never exposes drafts, rejected items, or
   * listings from other departments (e.g. Real Estate).
   */
  async getSectionStoreProfile(
    sectionSlug: string,
    accountId: string,
    opts: {
      q?: string;
      sort?: string;
      page?: number;
      limit?: number;
      minPrice?: number;
      maxPrice?: number;
      condition?: string;
      subcategorySlug?: string;
    } = {},
  ) {
    const slug = sectionSlug.trim().toLowerCase();
    const page = Math.max(1, opts.page ?? 1);
    const limit = Math.min(Math.max(1, opts.limit ?? 20), 50);
    const skip = (page - 1) * limit;

    const account = await this.prisma.account.findFirst({
      where: {
        id: accountId,
        isActive: true,
        deletedAt: null,
      },
      select: {
        id: true,
        displayName: true,
        slug: true,
        bio: true,
        logoUrl: true,
        bannerUrl: true,
        verificationStatus: true,
        verificationTier: true,
      },
    });

    if (!account) {
      throw new NotFoundException('Store not found');
    }

    const baseListingWhere: any = {
      accountId: account.id,
      deletedAt: null,
      publicationStatus: 'published',
      moderationStatus: 'approved',
      isAdminSuspended: false,
      category: {
        OR: [
          { slug },
          { parent: { slug } },
          { parent: { parent: { slug } } },
        ],
      },
    };

    const listingWhere: any = {
      ...baseListingWhere,
      ...(opts.subcategorySlug && opts.subcategorySlug.trim().length > 0
        ? {
            AND: [
              {
                category: {
                  OR: [
                    { slug: opts.subcategorySlug.trim() },
                    { parent: { slug: opts.subcategorySlug.trim() } },
                  ],
                },
              },
            ],
          }
        : {}),
      ...(opts.minPrice !== undefined || opts.maxPrice !== undefined
        ? {
            price: {
              ...(opts.minPrice !== undefined ? { gte: opts.minPrice } : {}),
              ...(opts.maxPrice !== undefined ? { lte: opts.maxPrice } : {}),
            },
          }
        : {}),
      ...(opts.q && opts.q.trim().length > 0
        ? {
            OR: [
              { title: { contains: opts.q.trim(), mode: 'insensitive' } },
              { description: { contains: opts.q.trim(), mode: 'insensitive' } },
            ],
          }
        : {}),
    };

    const orderBy: any =
      opts.sort === 'price_asc'
        ? { price: 'asc' }
        : opts.sort === 'price_desc'
          ? { price: 'desc' }
          : { createdAt: 'desc' };

    const [totalInSection, totalFiltered, listings] = await Promise.all([
      this.prisma.listing.count({ where: baseListingWhere }),
      this.prisma.listing.count({ where: listingWhere }),
      this.prisma.listing.findMany({
        where: listingWhere,
        skip,
        take: limit,
        orderBy,
        include: {
          category: {
            select: { id: true, slug: true, nameAr: true, nameEn: true },
          },
          media: {
            take: 1,
            orderBy: { sortOrder: 'asc' },
            select: { publicUrl: true },
          },
        },
      }),
    ]);

    return {
      sectionSlug: slug,
      store: {
        id: account.id,
        displayName: account.displayName,
        slug: account.slug,
        description: account.bio ?? null,
        logoUrl: account.logoUrl ?? null,
        bannerUrl: account.bannerUrl ?? null,
        isVerified: account.verificationStatus === 'approved',
        verificationTier: account.verificationTier ?? 'NONE',
        listingsCount: totalInSection,
        avgRating: null as number | null,
        reviewsCount: 0,
      },
      items: listings.map((l: any) => ({
        id: l.id,
        title: l.title,
        description: l.description ?? null,
        price: Number(l.price),
        currency: l.currency,
        listingKind: l.listingKind,
        availabilityStatus: l.availabilityStatus,
        availableQuantity:
          typeof l.availableQuantity === 'number' ? l.availableQuantity : null,
        categorySlug: l.category?.slug ?? slug,
        categoryNameAr: l.category?.nameAr ?? '',
        categoryNameEn: l.category?.nameEn ?? '',
        thumbnailUrl: l.media?.[0]?.publicUrl ?? null,
        createdAt: l.createdAt,
      })),
      meta: {
        total: totalFiltered,
        page,
        limit,
        totalPages: Math.max(1, Math.ceil(totalFiltered / limit)),
      },
    };
  }
}
