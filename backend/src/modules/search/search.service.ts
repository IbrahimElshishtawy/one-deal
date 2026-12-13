import {
  Injectable,
  BadRequestException,
  Logger,
  Optional,
} from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';
import { resolveCategoryDescendantIds } from '../../core/utils/category-hierarchy.util';
import {
  sanitizeAvatarUrl,
  sanitizeMediaList,
} from '../../core/utils/media-url.util';
import { formatPublicSellerVerification } from '../accounts/verification-tier.helper';
import { SearchQueryDto } from './dto/search-query.dto';
import {
  generateArabicSearchVariants,
  normalizeArabicText,
} from './arabic-normalizer';
import { FiltersService } from '../filters/filters.service';
import {
  AllowedDefinitionMeta,
  FilterQueryBuilderService,
} from '../filters/filter-query-builder.service';
import {
  FILTER_SECURITY_LIMITS,
  getSortOptionsForRootSlug,
} from '../filters/filters.types';

@Injectable()
export class SearchService {
  private readonly logger = new Logger(SearchService.name);

  constructor(
    private readonly prisma: PrismaService,
    @Optional() private readonly filtersService?: FiltersService,
    @Optional() private readonly filterQueryBuilder?: FilterQueryBuilderService,
  ) {}

  /**
   * Performs fuzzy full-text keyword search, universal + category-specific dynamic
   * filtering (AND/OR/ranges/operators), PostGIS spatial queries, deterministic sorting,
   * and optional faceted counts.
   */
  async searchListings(queryDto: SearchQueryDto) {
    const startedAt = Date.now();
    const {
      q,
      categoryId,
      categorySlug,
      category_slug,
      subcategoryId,
      subcategorySlug,
      governorateId,
      cityId,
      areaId,
      country,
      district,
      minPrice,
      maxPrice,
      exactPrice,
      negotiable,
      freeOnly,
      currency,
      condition,
      listingKind,
      availabilityStatus,
      featured,
      verifiedSeller,
      sellerType,
      hasImages,
      hasVideo,
      publishedAfter,
      updatedAfter,
      unitOfMeasure,
      size,
      color,
      sort,
      sort_by,
      lat,
      latitude,
      lng,
      longitude,
      radiusKm,
      radius_km,
      rooms,
      baths,
      finishing,
      furnished,
      brand,
      make,
      model,
      year,
      transmission,
      fuelType,
      fuel_type,
      unitType,
      unit_type,
      attributes,
      filters,
      includeFacets,
      includeFilterConfig,
      isDemo,
      page = 1,
      limit = 20,
    } = queryDto;

    const safePage = Math.max(1, Number(page) || 1);
    const safeLimit = Math.min(50, Math.max(1, Number(limit) || 20));
    const skip = (safePage - 1) * safeLimit;

    const where: any = {
      publicationStatus: 'published',
      isAdminSuspended: false,
      deletedAt: null,
    };

    if (availabilityStatus && availabilityStatus !== 'all') {
      where.availabilityStatus = availabilityStatus;
    }

    if (listingKind) {
      where.listingKind = listingKind;
    }

    if (featured === true) {
      where.OR = [
        ...(where.OR || []),
        { promotedUntil: { gt: new Date() } },
        { isPinned: true },
      ];
    }

    if (currency) {
      where.currency = currency.toUpperCase();
    }

    if (country) {
      where.country = { equals: country.trim(), mode: 'insensitive' };
    }

    if (district) {
      where.districtName = { contains: district.trim(), mode: 'insensitive' };
    }

    if (verifiedSeller === true) {
      where.account = {
        ...(where.account || {}),
        verificationStatus: 'approved',
        isActive: true,
      };
    }

    if (sellerType) {
      where.account = {
        ...(where.account || {}),
        sellerType: sellerType.toUpperCase(),
      };
    }

    if (hasImages === true) {
      where.media = {
        some: { mediaType: 'image', processingStatus: 'ready' },
      };
    }

    if (hasVideo === true) {
      where.media = {
        some: { mediaType: 'video' },
      };
    }

    if (publishedAfter) {
      const dt = new Date(publishedAfter);
      if (Number.isNaN(dt.getTime())) {
        throw new BadRequestException('Invalid publishedAfter ISO date');
      }
      where.createdAt = { gte: dt };
    }

    if (updatedAfter) {
      const dt = new Date(updatedAfter);
      if (Number.isNaN(dt.getTime())) {
        throw new BadRequestException('Invalid updatedAfter ISO date');
      }
      where.updatedAt = { gte: dt };
    }

    const isProd = process.env.NODE_ENV === 'production';
    const enableDemo = process.env.ENABLE_DEMO_DATA === 'true';

    if (isProd && !enableDemo) {
      where.isDemo = false;
    } else if (isDemo !== undefined) {
      where.isDemo = isDemo;
    }

    // Keyword search with normalized indexed column & capped Egyptian dialect expansion
    const searchTerm = (q || queryDto.query || '').trim();
    const andFilters: any[] = [];
    if (searchTerm.length > 0) {
      const normalizedQuery = normalizeArabicText(searchTerm);
      const variants = generateArabicSearchVariants(searchTerm).slice(0, 4);
      const keywordOr: any[] = [
        {
          searchNormalizedText: {
            contains: normalizedQuery,
            mode: 'insensitive',
          },
        },
      ];
      for (const v of variants) {
        keywordOr.push({ title: { contains: v, mode: 'insensitive' } });
        keywordOr.push({ description: { contains: v, mode: 'insensitive' } });
      }
      andFilters.push({ OR: keywordOr });
    }

    // Category & Subcategory resolution + pairing validation
    const mainTarget = categoryId || categorySlug || category_slug;
    const subTarget = subcategoryId || subcategorySlug;
    let resolvedCategory: any = null;
    let rootSlug: string | null = null;

    if (mainTarget && subTarget) {
      const [mainCat, subCat] = await Promise.all([
        this.findCategoryByIdOrSlug(mainTarget),
        this.findCategoryByIdOrSlug(subTarget),
      ]);
      if (!mainCat || !subCat) {
        throw new BadRequestException('Invalid category or subcategory');
      }
      const validHierarchy =
        subCat.id === mainCat.id ||
        subCat.parentId === mainCat.id ||
        subCat.parent?.parentId === mainCat.id;
      if (!validHierarchy) {
        throw new BadRequestException(
          'Subcategory does not belong to the specified category',
        );
      }
      resolvedCategory = subCat;
      rootSlug = mainCat.parent ? mainCat.parent.slug : mainCat.slug;
    } else if (subTarget) {
      resolvedCategory = await this.findCategoryByIdOrSlug(subTarget);
    } else if (mainTarget) {
      resolvedCategory = await this.findCategoryByIdOrSlug(mainTarget);
    }

    if (resolvedCategory) {
      rootSlug =
        rootSlug ||
        (resolvedCategory.parent?.parent?.slug ??
          resolvedCategory.parent?.slug ??
          resolvedCategory.slug);
      const categoryIds = await resolveCategoryDescendantIds(
        this.prisma,
        resolvedCategory.id,
        (resolvedCategory.children || []).map((c: any) => c.id),
      );
      where.categoryId = { in: categoryIds };
    } else if (categoryId) {
      where.categoryId = categoryId;
    }

    // Non-overwriting hierarchical location filters (no GPS required)
    if (areaId) {
      where.areaId = areaId;
    } else if (cityId && governorateId) {
      where.area = { cityId, city: { governorateId } };
    } else if (cityId) {
      where.area = { cityId };
    } else if (governorateId) {
      where.area = { city: { governorateId } };
    }

    // Price filtering (min, max, exact, freeOnly, unit-aware for building materials)
    if (freeOnly === true) {
      where.price = 0;
    } else if (exactPrice !== undefined) {
      where.price = exactPrice;
    } else if (minPrice !== undefined || maxPrice !== undefined) {
      if (
        minPrice !== undefined &&
        maxPrice !== undefined &&
        minPrice > maxPrice
      ) {
        throw new BadRequestException(
          'minPrice cannot be greater than maxPrice',
        );
      }
      where.price = {};
      if (minPrice !== undefined) where.price.gte = minPrice;
      if (maxPrice !== undefined) where.price.lte = maxPrice;
    }

    if (negotiable === true) {
      andFilters.push({
        OR: [
          {
            normalizedAttributes: {
              some: { attributeKey: 'negotiable', valueBoolean: true },
            },
          },
          { attributes: { path: ['negotiable'], equals: true } },
        ],
      });
    }

    if (unitOfMeasure) {
      andFilters.push({
        OR: [
          {
            normalizedAttributes: {
              some: {
                attributeKey: 'unit_of_measure',
                valueText: { equals: unitOfMeasure, mode: 'insensitive' },
              },
            },
          },
          { attributes: { path: ['unit_of_measure'], equals: unitOfMeasure } },
        ],
      });
    }

    // Load published filter definitions for validation & response payload
    let publishedFilterConfig: any = null;
    const allowedDefsMap = new Map<string, AllowedDefinitionMeta>();
    if (
      this.filtersService &&
      (resolvedCategory || includeFilterConfig || filters)
    ) {
      try {
        publishedFilterConfig =
          await this.filtersService.getPublishedFilterConfig({
            categoryId: resolvedCategory?.id,
          });
        for (const def of publishedFilterConfig.definitions || []) {
          allowedDefsMap.set(def.key, {
            key: def.key,
            dataType: def.dataType,
            allowedOperators: def.allowedOperators || ['eq'],
            defaultOperator: def.defaultOperator || 'eq',
            uiConfig: def.uiConfig || {},
          });
        }
      } catch (err) {
        this.logger.warn(
          `Could not load published filter config: ${String(err)}`,
        );
      }
    }

    // Compile advanced structured `filters` param through validated FilterQueryBuilderService
    const appliedDynamicClauses: any[] = [];
    if (filters && this.filterQueryBuilder) {
      const { prismaWhere, appliedClauses } =
        this.filterQueryBuilder.buildAttributeWhere(filters, allowedDefsMap, {
          allowUnregisteredLegacyKeys: !resolvedCategory,
        });
      if (prismaWhere) {
        andFilters.push(prismaWhere);
      }
      appliedDynamicClauses.push(...appliedClauses);
    }

    // Legacy direct query params (100% backwards-compatible)
    if (condition) {
      andFilters.push({
        attributes: { path: ['condition'], equals: condition },
      });
    }
    if (size) {
      andFilters.push({
        attributes: { path: ['size'], equals: size },
      });
    }
    if (color) {
      andFilters.push({
        attributes: { path: ['color'], equals: color },
      });
    }
    if (rooms !== undefined) {
      andFilters.push({
        attributes: { path: ['rooms'], equals: Number(rooms) },
      });
    }
    if (baths !== undefined) {
      andFilters.push({
        attributes: { path: ['baths'], equals: Number(baths) },
      });
    }
    if (finishing) {
      andFilters.push({
        attributes: { path: ['finishing'], equals: finishing },
      });
    }
    if (furnished !== undefined) {
      andFilters.push({
        attributes: { path: ['furnished'], equals: Boolean(furnished) },
      });
    }
    const brandVal = brand || make;
    if (brandVal) {
      andFilters.push({
        OR: [
          { attributes: { path: ['brand'], equals: brandVal } },
          { attributes: { path: ['make'], equals: brandVal } },
        ],
      });
    }
    if (model) {
      andFilters.push({ attributes: { path: ['model'], equals: model } });
    }
    if (year !== undefined) {
      andFilters.push({ attributes: { path: ['year'], equals: Number(year) } });
    }
    if (transmission) {
      andFilters.push({
        attributes: { path: ['transmission'], equals: transmission },
      });
    }
    const fuelVal = fuelType || fuel_type;
    if (fuelVal) {
      andFilters.push({ attributes: { path: ['fuel_type'], equals: fuelVal } });
    }
    const unitVal = unitType || unit_type;
    if (unitVal) {
      andFilters.push({ attributes: { path: ['unit_type'], equals: unitVal } });
    }
    if (attributes) {
      try {
        const parsed =
          typeof attributes === 'string' ? JSON.parse(attributes) : attributes;
        if (parsed && typeof parsed === 'object') {
          for (const [key, val] of Object.entries(parsed)) {
            if (val !== undefined && val !== null && val !== '') {
              if (!FILTER_SECURITY_LIMITS.KEY_REGEX.test(key)) {
                throw new BadRequestException(`Invalid attribute key: ${key}`);
              }
              andFilters.push({ attributes: { path: [key], equals: val } });
            }
          }
        }
      } catch (err) {
        if (err instanceof BadRequestException) throw err;
        throw new BadRequestException(
          'Invalid JSON format for attributes filter',
        );
      }
    }

    if (andFilters.length > 0) {
      where.AND = andFilters;
    }

    // Geographic spatial radius filtering via PostGIS
    const targetLat = lat ?? latitude;
    const targetLng = lng ?? longitude;
    const targetRadius = (radiusKm ?? radius_km ?? 25) * 1000;
    if (targetLat !== undefined && targetLng !== undefined) {
      try {
        const nearbyListings = await this.prisma.$queryRaw<
          Array<{ id: string }>
        >`
          SELECT id FROM listings
          WHERE publication_status = 'published'
            AND is_admin_suspended = false
            AND deleted_at IS NULL
            AND ST_DWithin(
              display_location,
              ST_SetSRID(ST_MakePoint(${targetLng}, ${targetLat}), 4326)::geography,
              ${targetRadius}
            )
          ORDER BY display_location <-> ST_SetSRID(ST_MakePoint(${targetLng}, ${targetLat}), 4326) ASC
          LIMIT 300;
        `;
        where.id = { in: nearbyListings.map((r) => r.id) };
      } catch (err: any) {
        this.logger.warn(
          `PostGIS spatial filter fallback in search: ${err?.message || err}`,
        );
      }
    }

    // Deterministic sorting (universal + category-specific sorts)
    const sortVal = sort || sort_by || 'newest';
    let orderBy: any = [{ refreshedAt: 'desc' }, { id: 'desc' }];

    if (sortVal === 'recommended') {
      orderBy = [
        { isPinned: 'desc' },
        { priorityScore: 'desc' },
        { promotedUntil: { sort: 'desc', nulls: 'last' } },
        { refreshedAt: 'desc' },
        { id: 'desc' },
      ];
    } else if (sortVal === 'price_asc') {
      orderBy = [{ price: 'asc' }, { refreshedAt: 'desc' }, { id: 'desc' }];
    } else if (sortVal === 'price_desc') {
      orderBy = [{ price: 'desc' }, { refreshedAt: 'desc' }, { id: 'desc' }];
    } else if (sortVal === 'oldest') {
      orderBy = [{ refreshedAt: 'asc' }, { id: 'asc' }];
    } else if (sortVal === 'most_viewed') {
      orderBy = [
        { viewsCount: 'desc' },
        { refreshedAt: 'desc' },
        { id: 'desc' },
      ];
    } else if (sortVal === 'most_favorited') {
      orderBy = [
        { favorites: { _count: 'desc' } },
        { refreshedAt: 'desc' },
        { id: 'desc' },
      ];
    } else if (sortVal === 'recently_updated') {
      orderBy = [{ updatedAt: 'desc' }, { id: 'desc' }];
    } else if (sortVal === 'featured' || sortVal === 'featured_first') {
      orderBy = [
        { promotedUntil: { sort: 'desc', nulls: 'last' } },
        { refreshedAt: 'desc' },
        { id: 'desc' },
      ];
    }

    // Category-specific attribute-based sorting (price_per_sqm_asc, year_desc, mileage_asc, experience_desc)
    let items: any[] = [];
    let total = 0;

    if (
      sortVal === 'price_per_sqm_asc' ||
      sortVal === 'year_desc' ||
      sortVal === 'mileage_asc' ||
      sortVal === 'experience_desc'
    ) {
      const res = await this.executeAttributeSortedQuery(
        where,
        sortVal,
        skip,
        safeLimit,
      );
      total = res.total;
      items = res.items;
    } else {
      const [cnt, rows] = await Promise.all([
        this.prisma.listing.count({ where }),
        this.prisma.listing.findMany({
          where,
          skip,
          take: safeLimit,
          orderBy,
          include: this.getListingInclude(),
        }),
      ]);
      total = cnt;
      items = rows;
    }

    // Optional real facet counts (lightweight groupBy on indexed listing_attributes)
    let facets:
      Record<string, Array<{ value: string; count: number }>> | undefined;
    if (includeFacets && publishedFilterConfig?.definitions?.length > 0) {
      facets = await this.computeFacets(
        where,
        publishedFilterConfig.definitions,
      );
    }

    const durationMs = Date.now() - startedAt;
    if (durationMs > FILTER_SECURITY_LIMITS.SLOW_QUERY_THRESHOLD_MS) {
      this.logger.warn(
        `Slow search query detected (${durationMs}ms): category=${resolvedCategory?.slug ?? 'all'} sort=${sortVal} clauses=${appliedDynamicClauses.length}`,
      );
    }

    const now = new Date();
    const totalPages = Math.ceil(total / safeLimit);

    return {
      data: items.map((item) => this.formatListingItem(item, now)),
      meta: {
        total,
        page: safePage,
        limit: safeLimit,
        totalPages,
        hasMore: safePage < totalPages,
        query: q || '',
        sort: sortVal,
        durationMs,
      },
      appliedFilters: {
        categoryId: resolvedCategory?.id ?? categoryId ?? null,
        categorySlug:
          resolvedCategory?.slug ?? categorySlug ?? category_slug ?? null,
        minPrice: minPrice ?? null,
        maxPrice: maxPrice ?? null,
        exactPrice: exactPrice ?? null,
        unitOfMeasure: unitOfMeasure ?? null,
        governorateId: governorateId ?? null,
        cityId: cityId ?? null,
        areaId: areaId ?? null,
        listingKind: listingKind ?? null,
        condition: condition ?? null,
        verifiedSeller: verifiedSeller ?? null,
        sellerType: sellerType ?? null,
        clauses: appliedDynamicClauses,
      },
      ...(includeFilterConfig && publishedFilterConfig
        ? { availableFilters: publishedFilterConfig }
        : {}),
      ...(facets ? { facets } : {}),
      sortOptions: getSortOptionsForRootSlug(rootSlug),
    };
  }

  private async executeAttributeSortedQuery(
    where: any,
    sortVal:
      'price_per_sqm_asc' | 'year_desc' | 'mileage_asc' | 'experience_desc',
    skip: number,
    take: number,
  ) {
    const attrKey =
      sortVal === 'price_per_sqm_asc'
        ? 'area_sqm'
        : sortVal === 'year_desc'
          ? 'year'
          : sortVal === 'mileage_asc'
            ? 'mileage_km'
            : 'experience_years';

    // Run count and candidate fetch in parallel; only select fields needed for sorting
    const [total, candidates] = await Promise.all([
      this.prisma.listing.count({ where }),
      this.prisma.listing.findMany({
        where,
        select: {
          id: true,
          ...(sortVal === 'price_per_sqm_asc' ? { price: true } : {}),
          normalizedAttributes: {
            where: { attributeKey: attrKey },
            select: { valueNumber: true },
            take: 1,
          },
        },
        take: 1000,
      }),
    ]);

    if (total === 0 || skip >= candidates.length) {
      return { total, items: [] };
    }

    candidates.sort((a, b) => {
      const aNum = a.normalizedAttributes[0]?.valueNumber
        ? Number(a.normalizedAttributes[0].valueNumber)
        : null;
      const bNum = b.normalizedAttributes[0]?.valueNumber
        ? Number(b.normalizedAttributes[0].valueNumber)
        : null;

      if (sortVal === 'price_per_sqm_asc') {
        const aRatio =
          aNum && aNum > 0 ? Number(a.price) / aNum : Number.POSITIVE_INFINITY;
        const bRatio =
          bNum && bNum > 0 ? Number(b.price) / bNum : Number.POSITIVE_INFINITY;
        if (aRatio !== bRatio) return aRatio - bRatio;
      } else if (sortVal === 'year_desc' || sortVal === 'experience_desc') {
        const av = aNum ?? Number.NEGATIVE_INFINITY;
        const bv = bNum ?? Number.NEGATIVE_INFINITY;
        if (av !== bv) return bv - av;
      } else if (sortVal === 'mileage_asc') {
        const av = aNum ?? Number.POSITIVE_INFINITY;
        const bv = bNum ?? Number.POSITIVE_INFINITY;
        if (av !== bv) return av - bv;
      }

      // Deterministic secondary tie-breaker
      return b.id.localeCompare(a.id);
    });

    const pageIds = candidates.slice(skip, skip + take).map((c) => c.id);
    if (pageIds.length === 0) return { total, items: [] };

    const rows = await this.prisma.listing.findMany({
      where: { id: { in: pageIds } },
      include: this.getListingInclude(),
    });

    const rowMap = new Map(rows.map((r) => [r.id, r]));
    const ordered = pageIds
      .map((id) => rowMap.get(id))
      .filter((r): r is NonNullable<typeof r> => Boolean(r));

    return { total, items: ordered };
  }

  private async computeFacets(
    where: any,
    definitions: any[],
  ): Promise<Record<string, Array<{ value: string; count: number }>>> {
    const facetKeys = definitions
      .filter((d) =>
        [
          'single_select',
          'multi_select',
          'searchable_select',
          'boolean',
          'color_selector',
          'size_selector',
        ].includes(d.controlType),
      )
      .slice(0, 6)
      .map((d) => d.key);

    if (facetKeys.length === 0) return {};

    const grouped = await this.prisma.listingAttribute.groupBy({
      by: ['attributeKey', 'valueText'],
      where: {
        attributeKey: { in: facetKeys },
        valueText: { not: null },
        listing: where,
      },
      _count: { _all: true },
    });

    const facets: Record<string, Array<{ value: string; count: number }>> = {};
    for (const row of grouped) {
      if (!row.valueText) continue;
      if (!facets[row.attributeKey]) facets[row.attributeKey] = [];
      facets[row.attributeKey].push({
        value: row.valueText,
        count: row._count._all,
      });
    }
    for (const key of Object.keys(facets)) {
      facets[key].sort((a, b) => b.count - a.count);
    }
    return facets;
  }

  private async findCategoryByIdOrSlug(idOrSlug: string) {
    const raw = idOrSlug.trim();
    const isUuid =
      /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(
        raw,
      );
    if (isUuid) {
      return this.prisma.category.findUnique({
        where: { id: raw },
        include: {
          children: { select: { id: true } },
          parent: { include: { parent: true } },
        },
      });
    }
    const hyphen = raw.toLowerCase().replace(/_/g, '-');
    const underscore = raw.toLowerCase().replace(/-/g, '_');
    return this.prisma.category.findFirst({
      where: {
        OR: [{ slug: hyphen }, { slug: underscore }, { slug: raw }],
      },
      include: {
        children: { select: { id: true } },
        parent: { include: { parent: true } },
      },
    });
  }

  private getListingInclude() {
    return {
      category: {
        select: { id: true, slug: true, nameAr: true, nameEn: true },
      },
      media: {
        where: { mediaType: 'image' },
        orderBy: { sortOrder: 'asc' as const },
        take: 5,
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
          sellerType: true,
          logoUrl: true,
          verificationStatus: true,
          verificationTier: true,
          isActive: true,
        },
      },
    };
  }

  private formatListingItem(item: any, now: Date) {
    const catSlug = item.category?.slug ?? null;
    const cleanMedia = sanitizeMediaList(item.media, catSlug);
    const primaryUrl = cleanMedia[0]?.publicUrl ?? null;
    const cleanLogoUrl = item.account
      ? sanitizeAvatarUrl(item.account.logoUrl, catSlug)
      : null;
    const seller = item.account
      ? formatPublicSellerVerification({
          ...item.account,
          logoUrl: cleanLogoUrl,
        })
      : null;
    return {
      id: item.id,
      title: item.title,
      description: item.description,
      price: Number(item.price),
      currency: item.currency || 'EGP',
      condition: (item.attributes as any)?.condition || 'USED',
      listingKind: item.listingKind,
      availabilityStatus: item.availabilityStatus,
      categoryId: item.categoryId,
      category: item.category,
      governorateName: item.area?.city?.governorate?.nameAr ?? '',
      cityName: item.area?.city?.nameAr ?? '',
      areaName: item.area?.nameAr ?? '',
      location: item.area?.city
        ? `${item.area.city.nameAr}، ${item.area.city.governorate.nameAr}`
        : '',
      primaryImageUrl: primaryUrl,
      imageUrl: primaryUrl,
      thumbnail: cleanMedia[0]?.thumbnailUrl ?? primaryUrl,
      media: cleanMedia,
      attributes: (item.attributes as any) || {},
      viewsCount: item.viewsCount,
      isFeatured: Boolean(item.promotedUntil && item.promotedUntil > now),
      account: item.account
        ? {
            id: item.account.id,
            displayName: item.account.displayName,
            slug: item.account.slug ?? null,
            accountType: item.account.accountType,
            sellerType: seller!.sellerType,
            logoUrl: cleanLogoUrl,
            verificationStatus: item.account.verificationStatus,
            verificationTier: seller!.verificationTier,
            verificationBadge: seller!.verificationBadge,
          }
        : null,
      seller,
      sellerName: item.account?.displayName ?? '',
      sellerPhone: null,
      sellerType: item.account?.accountType ?? 'individual',
      verificationTier: seller?.verificationTier ?? 'NONE',
      verificationBadge: seller?.verificationBadge ?? null,
      isVerified: seller?.verificationBadge !== null && seller !== null,
      isDemo: item.isDemo,
      refreshedAt: item.refreshedAt,
      createdAt: item.createdAt,
    };
  }

  /**
   * Fast autocomplete suggestions combining matching categories and published listing titles.
   */
  async getSuggestions(
    rawQuery: string,
    categorySlug?: string,
    limit: number = 8,
  ) {
    const term = rawQuery.trim();
    if (term.length < 2) {
      return { query: term, suggestions: [] };
    }

    const normalized = normalizeArabicText(term);
    const listingWhere: any = {
      publicationStatus: 'published',
      isAdminSuspended: false,
      deletedAt: null,
      OR: [
        { searchNormalizedText: { contains: normalized, mode: 'insensitive' } },
        { title: { contains: term, mode: 'insensitive' } },
      ],
    };

    const isProd = process.env.NODE_ENV === 'production';
    const enableDemo = process.env.ENABLE_DEMO_DATA === 'true';
    if (isProd && !enableDemo) {
      listingWhere.isDemo = false;
    }

    if (categorySlug) {
      const cat = await this.prisma.category.findFirst({
        where: { slug: categorySlug.toLowerCase().replace(/_/g, '-') },
        include: { children: { select: { id: true } } },
      });
      if (cat) {
        listingWhere.categoryId = {
          in: [cat.id, ...cat.children.map((c) => c.id)],
        };
      }
    }

    const [categories, listings] = await Promise.all([
      this.prisma.category.findMany({
        where: {
          isActive: true,
          OR: [
            { nameAr: { contains: term, mode: 'insensitive' } },
            { nameEn: { contains: term, mode: 'insensitive' } },
          ],
        },
        select: { slug: true, nameAr: true, nameEn: true },
        take: 3,
      }),
      this.prisma.listing.findMany({
        where: listingWhere,
        select: { id: true, title: true, category: { select: { slug: true } } },
        orderBy: [{ viewsCount: 'desc' }, { refreshedAt: 'desc' }],
        take: limit,
      }),
    ]);

    const seen = new Set<string>();
    const suggestions: Array<{
      text: string;
      type: 'category' | 'listing';
      categorySlug?: string;
      listingId?: string;
    }> = [];

    for (const c of categories) {
      if (!seen.has(c.nameAr)) {
        seen.add(c.nameAr);
        suggestions.push({
          text: c.nameAr,
          type: 'category',
          categorySlug: c.slug,
        });
      }
    }

    for (const l of listings) {
      if (suggestions.length >= limit) break;
      if (!seen.has(l.title)) {
        seen.add(l.title);
        suggestions.push({
          text: l.title,
          type: 'listing',
          categorySlug: l.category?.slug,
          listingId: l.id,
        });
      }
    }

    return { query: term, suggestions };
  }
}
