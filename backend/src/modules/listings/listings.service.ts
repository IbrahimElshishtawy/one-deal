import { Prisma } from '@prisma/client';
import {
  Injectable,
  NotFoundException,
  ForbiddenException,
  BadRequestException,
  HttpException,
  HttpStatus,
  Logger,
  Optional,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';
import {
  AvailabilityStatus,
  ListingKind,
  ModerationStatus,
  PublicationStatus,
} from '../../core/enums/domain.enums';
import { PrismaService } from '../../core/database/prisma.service';
import { resolveCategoryDescendantIds } from '../../core/utils/category-hierarchy.util';
import { RedisService } from '../../core/redis/redis.service';
import { SecurityAuditService } from '../../core/security/security-audit.service';
import {
  sanitizeAvatarUrl,
  sanitizeMediaList,
} from '../../core/utils/media-url.util';
import { formatPublicSellerVerification } from '../accounts/verification-tier.helper';
import { SellerCategoryPermissionsService } from '../accounts/services/seller-category-permissions.service';
import { MobileConfigService } from '../mobile-config/mobile-config.service';
import { ViewingsService } from '../viewings/viewings.service';
import { FiltersService } from '../filters/filters.service';
import { normalizeArabicText } from '../search/arabic-normalizer';
import { CreateListingDto } from './dto/create-listing.dto';
import { UpdateListingDto } from './dto/update-listing.dto';
import { FilterListingsDto } from './dto/filter-listings.dto';
import { MapListingsQueryDto } from './dto/map-listings-query.dto';
import { ListingsCacheService } from './services/listings-cache.service';
import {
  assertCanPublish,
  assertValidAvailabilityTransition,
  assertValidModerationTransition,
  assertValidPublicationTransition,
} from './listings-state-machine';

@Injectable()
export class ListingsService {
  private readonly logger = new Logger(ListingsService.name);
  private readonly publicCdnDomain: string;

  constructor(
    private readonly prisma: PrismaService,
    private readonly configService: ConfigService,
    private readonly redis: RedisService,
    private readonly securityAudit: SecurityAuditService,
    @Optional()
    private readonly sellerCategoryPermissions?: SellerCategoryPermissionsService,
    @Optional()
    private readonly mobileConfig?: MobileConfigService,
    @Optional()
    private readonly viewingsService?: ViewingsService,
    @Optional()
    private readonly filtersService?: FiltersService,
    @Optional()
    private readonly listingsCache?: ListingsCacheService,
  ) {
    this.publicCdnDomain = this.configService.get<string>(
      'R2_PUBLIC_DOMAIN',
      'https://cdn.marketspace.eg',
    );
  }

  /**
   * Creates a new listing with server-side seller verification, independent
   * category authorization, listing-kind compatibility, validated attributes,
   * ownership-isolated media, and mandatory administrator moderation.
   */
  async createListing(userId: string, dto: CreateListingDto) {
    await this.mobileConfig?.assertFeatureAllowed({
      emergencySwitch: 'disableListingCreation',
      featureFlagKey: 'listing_creation_enabled',
      userId,
    });
    const saveAsDraft = dto.saveAsDraft === true;
    const mediaKeys = dto.mediaKeys ?? [];

    // 1. Validate Category, Subcategory eligibility, and Root Marketplace Section
    let category: any;
    let rootSection: any = null;
    if (this.sellerCategoryPermissions) {
      const resolved =
        await this.sellerCategoryPermissions.resolveRootSectionForCategoryId(
          dto.categoryId,
        );
      category = resolved.category;
      rootSection = resolved.rootSection;
    } else {
      category = await this.prisma.category.findUnique({
        where: { id: dto.categoryId },
        include: { fields: { where: { isActive: true } } },
      });
      if (!category || !category.isActive) {
        throw new BadRequestException(
          'Selected category does not exist or is inactive',
        );
      }
    }

    const dynamicAttrs = dto.attributes || {};
    const resolvedListingKind = (dto.listingKind ??
      (dynamicAttrs.listingKind as ListingKind | undefined) ??
      ListingKind.SALE) as ListingKind;

    if (this.sellerCategoryPermissions && rootSection) {
      this.sellerCategoryPermissions.assertListingKindCompatible(
        resolvedListingKind,
        rootSection,
      );
    }

    // Validate required dynamic attributes (enforced when submitting for review;
    // drafts may be partially completed before final submission)
    if (!saveAsDraft) {
      for (const field of category.fields || []) {
        if (
          field.isRequired &&
          (dynamicAttrs[field.fieldKey] === undefined ||
            dynamicAttrs[field.fieldKey] === null ||
            String(dynamicAttrs[field.fieldKey]).trim() === '')
        ) {
          throw new BadRequestException(
            `Required attribute '${field.labelAr} (${field.fieldKey})' is missing`,
          );
        }
      }
    }

    // 2. Validate City
    const city = await this.prisma.city.findUnique({
      where: { id: dto.cityId },
    });
    if (!city || !city.isActive) {
      throw new BadRequestException(
        'Selected city does not exist or is inactive',
      );
    }

    // 3. Media Validation & Ownership Security Check
    for (const key of mediaKeys) {
      if (!key.includes(`/${userId}/`)) {
        throw new ForbiddenException(
          `Unauthorized media key: ${key}. You can only attach your own uploaded media.`,
        );
      }
    }

    // 4. Calculate Expiration (30 Days)
    const expiresAt = new Date(Date.now() + 30 * 24 * 60 * 60 * 1000);

    // 5. Database Transaction to verify seller & category permissions and insert listing
    return this.prisma.$transaction(async (tx) => {
      // Defense-in-depth: Require an active, approved seller account (never auto-create on the fly)
      const account = await tx.account.findFirst({
        where: {
          isActive: true,
          deletedAt: null,
          verificationStatus: 'approved',
          OR: [
            { ownerUserId: userId },
            {
              members: {
                some: {
                  userId,
                  role: { in: ['owner', 'manager', 'lister'] },
                },
              },
            },
          ],
        },
      });
      if (!account) {
        throw new ForbiddenException({
          code: 'SELLER_VERIFICATION_REQUIRED',
          message:
            'An approved, non-suspended seller account is required to create or publish listings.',
        });
      }

      // Independent Category-Level Seller Authorization Check (Rule B & E)
      if (this.sellerCategoryPermissions && rootSection) {
        await this.sellerCategoryPermissions.assertSellerCategoryAuthorized(
          account.id,
          rootSection,
        );
      }

      // Find an area in this city or fallback
      let area = await tx.area.findFirst({
        where: { cityId: dto.cityId },
      });
      if (!area) {
        area = await tx.area.findFirst();
      }

      if (!area) {
        throw new BadRequestException('No geographic area found for this city');
      }

      // Mandatory Administrator Approval (Rule D):
      // EVERY new advertisement starts as DRAFT or PENDING_REVIEW and is ALWAYS UNPUBLISHED
      // until an administrator explicitly approves it.
      const moderationStatus = saveAsDraft
        ? ModerationStatus.DRAFT
        : ModerationStatus.PENDING;
      const publicationStatus = PublicationStatus.UNPUBLISHED;

      const listing = await tx.listing.create({
        data: {
          accountId: account.id,
          categoryId: dto.categoryId,
          areaId: area.id,
          title: dto.title,
          description: dto.description,
          searchNormalizedText: normalizeArabicText(
            `${dto.title} ${dto.description}`,
          ),
          price: dto.price,
          currency: 'EGP',
          listingKind: resolvedListingKind,
          contactChannel: 'in_app',
          moderationStatus,
          publicationStatus,
          availabilityStatus: 'available',
          availableQuantity: dto.availableQuantity ?? 1,
          country: dto.country?.trim() || 'Egypt',
          governorateName: dto.governorate?.trim() || null,
          cityName: dto.city?.trim() || null,
          districtName: dto.district?.trim() || null,
          street: dto.street?.trim() || null,
          fullAddress: dto.fullAddress?.trim() || null,
          latitude: dto.latitude ?? null,
          longitude: dto.longitude ?? null,
          placeId: dto.placeId?.trim() || null,
          attributes: (dynamicAttrs as any) ?? {},
          expiresAt,
        },
      });

      if (this.filtersService && (tx as any).listingAttribute) {
        await this.filtersService.syncListingAttributes(
          listing.id,
          (dynamicAttrs as Record<string, unknown>) ?? {},
          tx,
        );
      }

      if (
        dto.latitude != null &&
        dto.longitude != null &&
        typeof (tx as any).$executeRaw === 'function'
      ) {
        await tx.$executeRaw`
          UPDATE listings
          SET physical_location = ST_SetSRID(ST_MakePoint(${dto.longitude}, ${dto.latitude}), 4326),
              display_location = ST_SetSRID(ST_MakePoint(${dto.longitude}, ${dto.latitude}), 4326)
          WHERE id = ${listing.id}::uuid
        `;
      }

      if ((tx as any).outboxEvent?.create) {
        await (tx as any).outboxEvent.create({
          data: {
            aggregateType: 'Listing',
            aggregateId: listing.id,
            eventType: saveAsDraft
              ? 'LISTING_SAVED_AS_DRAFT'
              : 'LISTING_SUBMITTED_FOR_MODERATION',
            payload: {
              listingId: listing.id,
              accountId: account.id,
              moderationStatus,
              publicationStatus,
            },
          },
        });
      }

      // Insert image media records
      const mediaRecords = mediaKeys.map((key, index) => ({
        listingId: listing.id,
        mediaType: 'image',
        storageKey: key,
        publicUrl: `${this.publicCdnDomain}/${key}`,
        sortOrder: index,
        processingStatus: 'ready',
      }));

      // Insert optional Cloudflare Stream video record if provided (defaults to pending until webhook confirms)
      if (dto.videoStreamUid) {
        // Ownership check: verify streamUid was issued to/uploaded by this account
        const videoAsset = await tx.reelVideoAsset.findUnique({
          where: { streamUid: dto.videoStreamUid },
          select: { accountId: true },
        });
        if (videoAsset && videoAsset.accountId !== account.id) {
          throw new ForbiddenException(
            'Video asset does not belong to the publishing seller account',
          );
        }

        mediaRecords.push({
          listingId: listing.id,
          mediaType: 'video',
          storageKey: `cloudflare-stream/${dto.videoStreamUid}`,
          publicUrl: `https://videodelivery.net/${dto.videoStreamUid}/manifest/video.m3u8`,
          sortOrder: mediaKeys.length,
          processingStatus: 'pending',
        });
      }

      if (mediaRecords.length > 0) {
        await tx.listingMedia.createMany({
          data: mediaRecords,
        });
      }

      await this.invalidateFeedCache();

      return tx.listing.findUnique({
        where: { id: listing.id },
        include: {
          media: { orderBy: { sortOrder: 'asc' } },
          category: {
            select: { id: true, nameAr: true, nameEn: true, slug: true },
          },
          area: {
            include: {
              city: {
                include: { governorate: true },
              },
            },
          },
        },
      });
    });
  }

  /**
   * Retrieves public listings feed with cursor-based pagination, dynamic attribute filtering, and spatial radius search.
   */
  async getListingsFeed(filters: FilterListingsDto) {
    const feedVersion =
      (await this.redis?.get?.<number>('listings:feed:ver')) ?? 1;
    const filterHash = crypto
      .createHash('sha1')
      .update(JSON.stringify(filters))
      .digest('hex');
    const cacheKey = `listings:feed:v${feedVersion}:${filterHash}`;
    const compute = async () => {
      const {
        categoryId,
        categorySlug,
        category_slug,
        q,
        sort,
        sort_by,
        governorateId,
        cityId,
        minPrice,
        maxPrice,
        condition,
        listingKind,
        featured,
        size,
        color,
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
        isDemo,
        cursor,
        limit = 20,
      } = filters;

      const where: any = {
        publicationStatus: 'published',
        deletedAt: null,
      };

      if (listingKind) {
        where.listingKind = listingKind;
      }

      if (featured === true) {
        where.promotedUntil = { gt: new Date() };
      }

      const isProd =
        this.configService.get<string>('NODE_ENV', 'development') ===
        'production';
      const enableDemo =
        this.configService.get<boolean>('ENABLE_DEMO_DATA', false) === true;

      if (isProd && !enableDemo) {
        where.isDemo = false;
      } else if (isDemo !== undefined) {
        where.isDemo = isDemo;
      }

      // Category resolution with hierarchical subcategory inclusion
      const targetSlug = categorySlug || category_slug;
      if (targetSlug && !categoryId) {
        const hyphenSlug = targetSlug.toLowerCase().replace(/_/g, '-');
        const underscoreSlug = targetSlug.toLowerCase().replace(/-/g, '_');
        const category = await this.prisma.category.findFirst({
          where: {
            OR: [
              { slug: hyphenSlug },
              { slug: underscoreSlug },
              { slug: targetSlug },
            ],
          },
          include: { children: { select: { id: true } } },
        });

        if (category) {
          const categoryIds = await resolveCategoryDescendantIds(
            this.prisma,
            category.id,
            category.children.map((c) => c.id),
          );
          where.categoryId = { in: categoryIds };
        }
      } else if (categoryId) {
        const category = await this.prisma.category.findUnique({
          where: { id: categoryId },
          include: { children: { select: { id: true } } },
        });
        if (category) {
          const categoryIds = await resolveCategoryDescendantIds(
            this.prisma,
            category.id,
            category.children.map((c) => c.id),
          );
          where.categoryId = { in: categoryIds };
        } else {
          where.categoryId = categoryId;
        }
      }

      if (cityId) where.area = { cityId };
      if (governorateId) where.area = { city: { governorateId } };

      if (minPrice !== undefined || maxPrice !== undefined) {
        where.price = {};
        if (minPrice !== undefined) where.price.gte = minPrice;
        if (maxPrice !== undefined) where.price.lte = maxPrice;
      }

      if (cursor) {
        where.refreshedAt = { lt: new Date(cursor) };
      }

      const searchTerm = (q || filters.query || '').trim();
      if (searchTerm.length > 0) {
        where.OR = [
          { title: { contains: searchTerm, mode: 'insensitive' } },
          { description: { contains: searchTerm, mode: 'insensitive' } },
        ];
      }

      // Dynamic Category Attribute Filters inside JSONB
      const andFilters: any[] = [];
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
        andFilters.push({
          attributes: { path: ['year'], equals: Number(year) },
        });
      }
      if (transmission) {
        andFilters.push({
          attributes: { path: ['transmission'], equals: transmission },
        });
      }
      const fuelVal = fuelType || fuel_type;
      if (fuelVal) {
        andFilters.push({
          attributes: { path: ['fuel_type'], equals: fuelVal },
        });
      }
      const unitVal = unitType || unit_type;
      if (unitVal) {
        andFilters.push({
          attributes: { path: ['unit_type'], equals: unitVal },
        });
      }
      if (attributes) {
        try {
          const parsed =
            typeof attributes === 'string'
              ? JSON.parse(attributes)
              : attributes;
          if (parsed && typeof parsed === 'object') {
            for (const [key, val] of Object.entries(parsed)) {
              if (val !== undefined && val !== null && val !== '') {
                andFilters.push({ attributes: { path: [key], equals: val } });
              }
            }
          }
        } catch {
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
            `PostGIS spatial filter fallback in listings feed: ${err?.message || err}`,
          );
        }
      }

      // Ordering logic
      const sortVal = sort || sort_by;
      let orderBy: any = [{ refreshedAt: 'desc' }, { id: 'desc' }];
      if (sortVal === 'price_asc') {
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
      } else if (sortVal === 'featured' || sortVal === 'featured_first') {
        orderBy = [
          { promotedUntil: { sort: 'desc', nulls: 'last' } },
          { refreshedAt: 'desc' },
          { id: 'desc' },
        ];
      }

      const items = await this.prisma.listing.findMany({
        where,
        take: limit + 1,
        orderBy,
        include: {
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
            orderBy: { sortOrder: 'asc' },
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
          _count: {
            select: { favorites: true },
          },
        },
      });

      let nextCursor: string | null = null;
      let results = items;

      if (items.length > limit) {
        const nextItem = items[items.length - 1];
        nextCursor = nextItem.refreshedAt.toISOString();
        results = items.slice(0, limit);
      }

      const now = new Date();
      const mappedData = results.map((item) => {
        const attrs = (item.attributes as any) || {};
        const catSlug = item.category?.slug ?? null;
        const cleanMedia = sanitizeMediaList(item.media, catSlug);
        const primaryUrl = cleanMedia[0]?.publicUrl ?? null;
        const thumbUrl = cleanMedia[0]?.thumbnailUrl ?? primaryUrl;
        const cleanLogoUrl = sanitizeAvatarUrl(item.account.logoUrl, catSlug);
        const seller = formatPublicSellerVerification({
          ...item.account,
          logoUrl: cleanLogoUrl,
        });
        return {
          id: item.id,
          title: item.title,
          description: item.description,
          price: Number(item.price),
          currency: item.currency || 'EGP',
          condition: attrs.condition || 'USED',
          listingKind: item.listingKind,
          contactChannel: item.contactChannel,
          moderationStatus: item.moderationStatus,
          publicationStatus: item.publicationStatus,
          availabilityStatus: item.availabilityStatus,
          availableQuantity: (item as any).availableQuantity ?? 1,
          country: (item as any).country ?? 'Egypt',
          districtName: (item as any).districtName ?? null,
          street: (item as any).street ?? null,
          fullAddress: (item as any).fullAddress ?? null,
          latitude: (item as any).latitude ?? null,
          longitude: (item as any).longitude ?? null,
          placeId: (item as any).placeId ?? null,
          isDemo: item.isDemo,
          isFeatured: Boolean(item.promotedUntil && item.promotedUntil > now),
          categoryId: item.categoryId,
          category: item.category,
          governorateName: item.area.city.governorate.nameAr,
          cityName: item.area.city.nameAr,
          areaName: item.area.nameAr,
          location: `${item.area.city.nameAr}، ${item.area.city.governorate.nameAr}`,
          primaryImageUrl: primaryUrl,
          imageUrl: primaryUrl,
          thumbnail: thumbUrl,
          media: cleanMedia,
          attributes: attrs,
          viewsCount: item.viewsCount,
          favoritesCount: (item as any)._count?.favorites ?? 0,
          contactRevealsCount: item.contactRevealsCount,
          account: {
            id: item.account.id,
            displayName: item.account.displayName,
            slug: item.account.slug,
            accountType: item.account.accountType,
            sellerType: seller.sellerType,
            logoUrl: cleanLogoUrl,
            verificationStatus: item.account.verificationStatus,
            verificationTier: seller.verificationTier,
            verificationBadge: seller.verificationBadge,
          },
          seller,
          sellerName: item.account.displayName,
          sellerPhone: null,
          sellerType: item.account.accountType,
          verificationTier: seller.verificationTier,
          verificationBadge: seller.verificationBadge,
          isVerified: seller.verificationBadge !== null,
          refreshedAt: item.refreshedAt,
          createdAt: item.createdAt,
        };
      });

      return {
        data: mappedData,
        meta: {
          nextCursor,
          next_cursor: nextCursor,
          limit,
          hasMore: !!nextCursor,
        },
      };
    };

    if (this.redis?.getOrSet) {
      return this.redis.getOrSet(cacheKey, 30, compute);
    }
    const cachedFeed = await this.redis?.get?.<any>(cacheKey);
    if (cachedFeed) {
      return cachedFeed;
    }
    const feedResponse = await compute();
    await this.redis?.set?.(cacheKey, feedResponse, 30);
    return feedResponse;
  }

  /**
   * Retrieves listing details by ID and increments view count atomically.
   */
  async getListingById(
    id: string,
    viewer?: { userId?: string; ip?: string; userAgent?: string },
  ) {
    const cacheKey = `listing:detail:v1:${id}`;
    const compute = async () => {
      const listing = await this.prisma.listing.findUnique({
        where: { id },
        include: {
          media: { orderBy: { sortOrder: 'asc' } },
          category: {
            select: { id: true, nameAr: true, nameEn: true, slug: true },
          },
          area: {
            include: {
              city: {
                include: { governorate: true },
              },
            },
          },
          account: {
            include: {
              owner: {
                select: {
                  id: true,
                  fullName: true,
                  avatarUrl: true,
                  createdAt: true,
                },
              },
            },
          },
          _count: {
            select: { favorites: true },
          },
        },
      });

      if (
        !listing ||
        listing.deletedAt !== null ||
        ['archived', 'hidden', 'unpublished', 'draft'].includes(
          listing.publicationStatus,
        )
      ) {
        throw new NotFoundException('Listing not found or has been removed');
      }

      const attrs = (listing.attributes as any) || {};
      const catSlug = listing.category?.slug ?? null;
      const cleanMedia = sanitizeMediaList(listing.media, catSlug);
      const seller = listing.account
        ? formatPublicSellerVerification({
            ...listing.account,
            logoUrl: sanitizeAvatarUrl(listing.account.logoUrl, catSlug),
          })
        : null;
      const safeAccount = listing.account
        ? {
            id: listing.account.id,
            ownerUserId: listing.account.ownerUserId,
            displayName: listing.account.displayName,
            slug: listing.account.slug,
            accountType: listing.account.accountType,
            sellerType: seller!.sellerType,
            bio: listing.account.bio,
            logoUrl: seller!.logoUrl,
            bannerUrl: listing.account.bannerUrl,
            verificationStatus: listing.account.verificationStatus,
            verificationTier: seller!.verificationTier,
            verificationBadge: seller!.verificationBadge,
            isActive: listing.account.isActive,
            createdAt: listing.account.createdAt,
            owner: listing.account.owner,
          }
        : null;

      return {
        ...listing,
        account: safeAccount,
        seller,
        media: cleanMedia,
        price: Number(listing.price),
        condition: attrs.condition || 'USED',
        isFeatured: Boolean(
          listing.promotedUntil && listing.promotedUntil > new Date(),
        ),
        favoritesCount: (listing as any)._count?.favorites ?? 0,
        governorateName: listing.area?.city?.governorate?.nameAr ?? '',
        cityName: listing.area?.city?.nameAr ?? '',
        areaName: listing.area?.nameAr ?? '',
        location: listing.area?.city
          ? `${listing.area.city.nameAr}، ${listing.area.city.governorate?.nameAr ?? ''}`
          : '',
        sellerName: listing.account?.displayName ?? '',
        sellerType: listing.account?.accountType ?? 'individual',
        verificationTier: seller?.verificationTier ?? 'NONE',
        verificationBadge: seller?.verificationBadge ?? null,
        isVerified: seller?.verificationBadge !== null && seller !== null,
        primaryImageUrl: cleanMedia[0]?.publicUrl ?? null,
      };
    };

    let result: any;
    if (this.redis?.getOrSet) {
      result = await this.redis.getOrSet(cacheKey, 60, compute);
    } else {
      const cached = await this.redis?.get?.<any>(cacheKey);
      if (cached) {
        result = cached;
      } else {
        result = await compute();
        await this.redis?.set?.(cacheKey, result, 60);
      }
    }

    // Deduplicated daily view tracking: runs only after listing existence is verified (including cache hits)
    this.recordDeduplicatedView(id, viewer).catch(() => {});
    return result;
  }

  /**
   * Updates listing lifecycle status enforcing state-machine and ownership rules.
   */
  async updateListingStatus(
    id: string,
    userId: string,
    targetStatus: PublicationStatus,
    userRole?: string,
  ) {
    const listing = await this.prisma.listing.findUnique({
      where: { id },
      include: { account: true },
    });

    if (!listing) {
      throw new NotFoundException('Listing not found');
    }

    // Ownership check (IDOR Protection)
    await this.assertSellerCanManageListing(listing, userId, userRole);

    // Enforce publication state machine transitions
    assertValidPublicationTransition(
      listing.publicationStatus as PublicationStatus,
      targetStatus,
    );

    // Mandatory administrator approval & non-suspension check before publishing (Rule D & E)
    if (targetStatus === PublicationStatus.PUBLISHED) {
      assertCanPublish(listing);
    }

    const updated = await this.prisma.listing.update({
      where: { id },
      data: { publicationStatus: targetStatus },
    });
    if (targetStatus !== PublicationStatus.PUBLISHED) {
      await this.viewingsService?.cancelActiveViewingsForProperty(
        id,
        'PROPERTY_UNPUBLISHED',
      );
    }
    await this.invalidateFeedCache();
    await this.invalidateSellerStatsCache(userId, listing.account?.ownerUserId);

    // Record immutable security audit log
    await this.securityAudit.logEvent({
      action: 'LISTING_STATUS_UPDATED',
      targetEntity: 'Listing',
      targetId: id,
      actorId: userId,
      actorType: userRole === 'SUPER_ADMIN' ? 'staff' : 'user',
      metadata: {
        previousStatus: listing.publicationStatus,
        newStatus: targetStatus,
      },
    });

    return updated;
  }

  /**
   * Records contact action (Call / WhatsApp click) and reveals seller phone number.
   * Enforces IP rate limiting against phone scraping and logs security audit trail.
   */
  async recordContactAction(
    id: string,
    ipAddress?: string,
    userAgent?: string,
    userId?: string,
  ) {
    // 1. Rate Limiting (Anti-Scraping): prefer userId when authenticated (CGNAT-safe), fallback to IP
    const rateLimitScope = userId
      ? `user:${userId}`
      : ipAddress
        ? `ip:${ipAddress}`
        : null;
    const rateLimitMax = userId ? 30 : 60;
    if (rateLimitScope) {
      const rateLimitKey = `contact:ratelimit:${rateLimitScope}`;
      const { allowed } = await this.redis.checkRateLimit(
        rateLimitKey,
        rateLimitMax,
        3600,
      );
      if (!allowed) {
        await this.securityAudit.logEvent({
          action: 'CONTACT_REVEAL_RATE_LIMIT_EXCEEDED',
          targetEntity: 'Listing',
          targetId: id,
          ipAddress,
          userAgent,
          actorId: userId,
          metadata: { ipAddress, scope: userId ? 'user' : 'ip' },
        });
        throw new HttpException(
          'Too many contact requests. Please wait before retrying.',
          HttpStatus.TOO_MANY_REQUESTS,
        );
      }
    }

    const listing = await this.prisma.listing.findUnique({
      where: { id },
      include: {
        account: {
          include: {
            owner: { select: { phone: true, fullName: true } },
          },
        },
      },
    });

    if (!listing || listing.deletedAt) {
      throw new NotFoundException({
        statusCode: HttpStatus.NOT_FOUND,
        code: 'LISTING_NOT_FOUND',
        message: 'Listing not found',
      });
    }

    if (listing.publicationStatus !== 'published') {
      throw new NotFoundException({
        statusCode: HttpStatus.NOT_FOUND,
        code: 'LISTING_NOT_AVAILABLE',
        message: 'Listing is not published or unavailable for contact',
      });
    }

    // Prevent owner from revealing contact for their own listing
    if (userId && listing.account.ownerUserId === userId) {
      throw new BadRequestException({
        statusCode: HttpStatus.BAD_REQUEST,
        code: 'OWN_LISTING_CONTACT',
        message: 'Cannot reveal contact info for your own listing',
      });
    }

    const rawPhone = listing.account.owner?.phone?.trim();
    if (!rawPhone) {
      throw new NotFoundException({
        statusCode: HttpStatus.NOT_FOUND,
        code: 'SELLER_PHONE_UNAVAILABLE',
        message: 'Seller phone number is not registered',
      });
    }

    const DAILY_LIMIT = 5;
    let remainingDailyQuota = DAILY_LIMIT;

    // Enforce daily quota in Africa/Cairo timezone if authenticated
    if (userId) {
      const cairoDateStr = new Intl.DateTimeFormat('en-CA', {
        timeZone: 'Africa/Cairo',
      }).format(new Date());
      const usageDate = new Date(`${cairoDateStr}T00:00:00.000Z`);

      const callerAccount = await this.prisma.account.findFirst({
        where: {
          OR: [{ ownerUserId: userId }, { members: { some: { userId } } }],
        },
        orderBy: { createdAt: 'asc' },
      });

      if (callerAccount) {
        const existingQuota = await this.prisma.dailyQuota.findUnique({
          where: {
            uq_account_quota_date: {
              accountId: callerAccount.id,
              quotaType: 'contact_reveal',
              usageDate,
            },
          },
        });

        if (existingQuota && existingQuota.usedCount >= DAILY_LIMIT) {
          throw new HttpException(
            {
              statusCode: HttpStatus.FORBIDDEN,
              message:
                'Daily contact reveal quota exceeded (5/5). Resets at midnight Cairo time.',
              code: 'DAILY_QUOTA_EXCEEDED',
              remainingDailyQuota: 0,
              dailyLimit: DAILY_LIMIT,
            },
            HttpStatus.FORBIDDEN,
          );
        }

        const updatedQuota = await this.prisma.dailyQuota.upsert({
          where: {
            uq_account_quota_date: {
              accountId: callerAccount.id,
              quotaType: 'contact_reveal',
              usageDate,
            },
          },
          create: {
            accountId: callerAccount.id,
            quotaType: 'contact_reveal',
            usageDate,
            usedCount: 1,
            limitSnapshot: DAILY_LIMIT,
          },
          update: {
            usedCount: { increment: 1 },
          },
        });

        remainingDailyQuota = Math.max(0, DAILY_LIMIT - updatedQuota.usedCount);
      }
    }

    // Atomically increment contact reveals count
    await this.prisma.listing.update({
      where: { id },
      data: { contactRevealsCount: { increment: 1 } },
    });

    // Record security audit event
    await this.securityAudit.logEvent({
      action: 'CONTACT_REVEALED',
      targetEntity: 'Listing',
      targetId: id,
      ipAddress,
      userAgent,
      actorId: userId,
      metadata: {
        sellerAccountId: listing.accountId,
        remainingDailyQuota,
      },
    });

    const phone = rawPhone;
    const cleanDigits = phone.replace(/[^0-9]/g, '');
    const whatsappUrl = cleanDigits ? `https://wa.me/${cleanDigits}` : '';

    return {
      phone,
      sellerName: listing.account.displayName || listing.account.owner.fullName,
      whatsapp: whatsappUrl,
      whatsappUrl,
      remainingDailyQuota,
      dailyLimit: DAILY_LIMIT,
    };
  }

  /**
   * Updates an existing listing (title, description, price, attributes, media).
   */
  async updateListing(
    id: string,
    userId: string,
    dto: UpdateListingDto,
    userRole?: string,
  ) {
    const listing = await this.prisma.listing.findUnique({
      where: { id },
      include: { account: true, media: true },
    });

    if (!listing || listing.deletedAt) {
      throw new NotFoundException('Listing not found');
    }

    await this.assertSellerCanManageListing(
      listing,
      userId,
      userRole,
      'You do not have permission to edit this listing',
    );

    if ((listing as any).isAdminSuspended && userRole !== 'SUPER_ADMIN') {
      throw new ForbiddenException(
        'This listing was suspended by an administrator and cannot be modified until restored.',
      );
    }

    const updateData: any = {};
    if (dto.title !== undefined) updateData.title = dto.title;
    if (dto.description !== undefined) updateData.description = dto.description;
    if (dto.title !== undefined || dto.description !== undefined) {
      updateData.searchNormalizedText = normalizeArabicText(
        `${dto.title ?? listing.title} ${dto.description ?? listing.description}`,
      );
    }
    if (dto.price !== undefined) updateData.price = dto.price;
    if (dto.attributes !== undefined || dto.condition !== undefined) {
      updateData.attributes = {
        ...((listing.attributes as any) || {}),
        ...(dto.attributes || {}),
        ...(dto.condition !== undefined ? { condition: dto.condition } : {}),
      };
    }

    // Rule D: Approved / published advertisements must NOT be silently modified
    // in ways that bypass administrator moderation.
    const hasSubstantiveContentEdit =
      dto.title !== undefined ||
      dto.description !== undefined ||
      dto.price !== undefined ||
      dto.attributes !== undefined ||
      dto.condition !== undefined ||
      dto.mediaKeys !== undefined;
    const requiresReModeration =
      userRole !== 'SUPER_ADMIN' &&
      hasSubstantiveContentEdit &&
      (listing.moderationStatus === ModerationStatus.APPROVED ||
        listing.publicationStatus === PublicationStatus.PUBLISHED);
    if (requiresReModeration) {
      updateData.moderationStatus = ModerationStatus.PENDING;
      updateData.publicationStatus = PublicationStatus.UNPUBLISHED;
    }

    const existingMediaKeys = new Set(
      (listing.media ?? []).map((m) => m.storageKey),
    );

    return this.prisma.$transaction(async (tx) => {
      if (dto.mediaKeys !== undefined) {
        for (const key of dto.mediaKeys) {
          if (!key.includes(`/${userId}/`) && !existingMediaKeys.has(key)) {
            throw new ForbiddenException(
              `Forbidden: Media asset '${key}' belongs to another user`,
            );
          }
        }

        await tx.listingMedia.deleteMany({ where: { listingId: id } });
        if (dto.mediaKeys.length > 0) {
          const mediaRecords = dto.mediaKeys.map((key, index) => ({
            listingId: id,
            mediaType: 'image',
            storageKey: key,
            publicUrl: `${this.publicCdnDomain}/${key}`,
            sortOrder: index,
            isPrimary: index === 0,
            processingStatus: 'ready',
          }));
          await tx.listingMedia.createMany({ data: mediaRecords });
        }
      }

      if (dto.country !== undefined) updateData.country = dto.country.trim();
      if (dto.governorate !== undefined) {
        updateData.governorateName = dto.governorate.trim() || null;
      }
      if (dto.city !== undefined) {
        updateData.cityName = dto.city.trim() || null;
      }
      if (dto.district !== undefined) {
        updateData.districtName = dto.district.trim() || null;
      }
      if (dto.street !== undefined) {
        updateData.street = dto.street.trim() || null;
      }
      if (dto.fullAddress !== undefined) {
        updateData.fullAddress = dto.fullAddress.trim() || null;
      }
      if (dto.latitude !== undefined) updateData.latitude = dto.latitude;
      if (dto.longitude !== undefined) updateData.longitude = dto.longitude;
      if (dto.placeId !== undefined) {
        updateData.placeId = dto.placeId.trim() || null;
      }
      if (dto.availableQuantity !== undefined) {
        updateData.availableQuantity = dto.availableQuantity;
      }

      const updated = await tx.listing.update({
        where: { id },
        data: updateData,
        include: {
          media: { orderBy: { sortOrder: 'asc' } },
          category: {
            select: { id: true, nameAr: true, nameEn: true, slug: true },
          },
          area: {
            include: {
              city: { include: { governorate: true } },
            },
          },
        },
      });

      if (
        this.filtersService &&
        dto.attributes !== undefined &&
        (tx as any).listingAttribute
      ) {
        await this.filtersService.syncListingAttributes(
          id,
          (updated.attributes as Record<string, unknown>) ?? {},
          tx,
        );
      }

      if (
        dto.latitude != null &&
        dto.longitude != null &&
        typeof (tx as any).$executeRaw === 'function'
      ) {
        await tx.$executeRaw`
          UPDATE listings
          SET physical_location = ST_SetSRID(ST_MakePoint(${dto.longitude}, ${dto.latitude}), 4326),
              display_location = ST_SetSRID(ST_MakePoint(${dto.longitude}, ${dto.latitude}), 4326)
          WHERE id = ${id}::uuid
        `;
      }

      await this.securityAudit.logEvent({
        action: 'LISTING_UPDATED',
        targetEntity: 'Listing',
        targetId: id,
        actorId: userId,
        actorType: userRole === 'SUPER_ADMIN' ? 'staff' : 'user',
        metadata: { updatedFields: Object.keys(updateData) },
      });

      await this.invalidateFeedCache();
      await this.invalidateSellerStatsCache(
        userId,
        listing.account?.ownerUserId,
      );
      return updated;
    });
  }

  /**
   * Soft-deletes a listing (sets deletedAt and updates publication status to archived).
   */
  async deleteListing(id: string, userId: string, userRole?: string) {
    const listing = await this.prisma.listing.findUnique({
      where: { id },
      include: { account: true },
    });

    if (!listing || listing.deletedAt) {
      throw new NotFoundException('Listing not found');
    }

    await this.assertSellerCanManageListing(
      listing,
      userId,
      userRole,
      'You do not have permission to delete this listing',
    );

    await this.prisma.listing.update({
      where: { id },
      data: {
        deletedAt: new Date(),
        publicationStatus: 'archived',
      },
    });
    await this.viewingsService?.cancelActiveViewingsForProperty(
      id,
      'PROPERTY_DELETED',
    );

    await this.securityAudit.logEvent({
      action: 'LISTING_DELETED',
      targetEntity: 'Listing',
      targetId: id,
      actorId: userId,
      actorType: userRole === 'SUPER_ADMIN' ? 'staff' : 'user',
    });

    await this.invalidateFeedCache();
    await this.invalidateSellerStatsCache(userId, listing.account?.ownerUserId);
    return { success: true, message: 'Listing successfully deleted' };
  }

  /**
   * Updates availability status (available, reserved, sold, rented, out_of_stock, discontinued).
   */
  async updateAvailability(
    id: string,
    userId: string,
    availabilityStatus: string,
    userRole?: string,
  ) {
    const listing = await this.prisma.listing.findUnique({
      where: { id },
      include: { account: true },
    });

    if (!listing || listing.deletedAt) {
      throw new NotFoundException('Listing not found');
    }

    await this.assertSellerCanManageListing(
      listing,
      userId,
      userRole,
      'You do not have permission to modify this listing',
    );

    if (listing.availabilityStatus !== availabilityStatus) {
      assertValidAvailabilityTransition(
        listing.availabilityStatus as AvailabilityStatus,
        availabilityStatus as AvailabilityStatus,
      );
    }

    const updated = await this.prisma.listing.update({
      where: { id },
      data: { availabilityStatus },
    });
    if (availabilityStatus !== 'available') {
      await this.viewingsService?.cancelActiveViewingsForProperty(
        id,
        `PROPERTY_${availabilityStatus.toUpperCase()}`,
      );
    }

    await this.securityAudit.logEvent({
      action: 'LISTING_AVAILABILITY_UPDATED',
      targetEntity: 'Listing',
      targetId: id,
      actorId: userId,
      metadata: {
        previousAvailabilityStatus: listing.availabilityStatus,
        availabilityStatus,
      },
    });

    await this.invalidateFeedCache();
    await this.invalidateSellerStatsCache(userId, listing.account?.ownerUserId);
    return updated;
  }

  /**
   * Submits a draft or rejected listing for moderation review.
   */
  async submitForModeration(id: string, userId: string) {
    const listing = await this.prisma.listing.findUnique({
      where: { id },
      include: { account: true },
    });

    if (!listing || listing.deletedAt) {
      throw new NotFoundException('Listing not found');
    }

    await this.assertSellerCanManageListing(
      listing,
      userId,
      undefined,
      'You do not have permission to submit this listing',
    );

    if ((listing as any).isAdminSuspended) {
      throw new ForbiddenException(
        'This listing was suspended by an administrator and cannot be resubmitted directly.',
      );
    }

    // Verify independent category permission is still APPROVED before submitting
    if (this.sellerCategoryPermissions) {
      const { rootSection } =
        await this.sellerCategoryPermissions.resolveRootSectionForCategoryId(
          listing.categoryId,
        );
      await this.sellerCategoryPermissions.assertSellerCategoryAuthorized(
        listing.accountId,
        rootSection,
      );
    }

    assertValidModerationTransition(
      listing.moderationStatus as ModerationStatus,
      ModerationStatus.PENDING,
    );

    const updated = await this.prisma.$transaction(async (tx) => {
      const saved = await tx.listing.update({
        where: { id },
        data: {
          moderationStatus: ModerationStatus.PENDING,
          publicationStatus: PublicationStatus.UNPUBLISHED,
        },
      });

      if ((tx as any).listingModerationHistory?.create) {
        const isResubmission =
          listing.moderationStatus === ModerationStatus.REJECTED ||
          listing.moderationStatus === ModerationStatus.CHANGES_REQUIRED;
        await (tx as any).listingModerationHistory.create({
          data: {
            listingId: id,
            reviewerId: null,
            decision: isResubmission ? 'RESUBMITTED' : 'SUBMITTED',
            rejectionReason: null,
            adminNotes: null,
            previousStatus: listing.moderationStatus,
            newStatus: ModerationStatus.PENDING,
          },
        });
      }

      if ((tx as any).notification?.create) {
        await (tx as any).notification.create({
          data: {
            userId,
            type: 'listing_submitted',
            title: 'تم إرسال إعلانك للمراجعة',
            body: `تم استلام إعلانك "${listing.title}" وجاري مراجعته من الإدارة.`,
            payload: {
              listingId: id,
              route: '/seller-center?tab=1&filter=pending',
            },
          },
        });
      }

      if ((tx as any).outboxEvent?.create) {
        await (tx as any).outboxEvent.create({
          data: {
            aggregateType: 'Listing',
            aggregateId: id,
            eventType: 'LISTING_SUBMITTED_FOR_MODERATION',
            payload: { listingId: id, userId },
          },
        });
      }

      return saved;
    });

    await this.securityAudit.logEvent({
      action: 'LISTING_SUBMITTED_FOR_MODERATION',
      targetEntity: 'Listing',
      targetId: id,
      actorId: userId,
    });

    await this.invalidateFeedCache();
    await this.invalidateSellerStatsCache(userId, listing.account?.ownerUserId);
    return updated;
  }

  /**
   * Authoritative batch price & availability snapshot for up to 50 listings.
   * Uses minimal column projection + short-TTL Redis caching to avoid N+1 client requests.
   */
  async getBatchPrices(ids: string[]) {
    if (this.listingsCache) {
      return this.listingsCache.getBatchPrices(ids);
    }
    const uniqueIds = Array.from(new Set(ids)).slice(0, 50);
    if (uniqueIds.length === 0) {
      return {
        generatedAt: new Date().toISOString(),
        priceFreshnessTtlSeconds: 60,
        items: [],
      };
    }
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
    return {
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
  }

  /**
   * Records a deduplicated daily view per unique viewer (hashed userId or IP+UA)
   * so page refreshes never inflate viewsCount and 7d/30d charts reflect real reach.
   */
  private async recordDeduplicatedView(
    listingId: string,
    viewer?: { userId?: string; ip?: string; userAgent?: string },
  ): Promise<void> {
    const rawKey = viewer?.userId
      ? `u:${viewer.userId}`
      : `g:${viewer?.ip || 'anon'}:${(viewer?.userAgent || '').slice(0, 80)}`;
    const viewerHash = crypto
      .createHash('sha256')
      .update(`${listingId}:${rawKey}`)
      .digest('hex');

    const now = new Date();
    const viewDay = new Date(
      Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()),
    );

    const viewModel = (this.prisma as any).listingViewEvent;
    if (viewModel?.createMany) {
      const inserted = await viewModel.createMany({
        data: [{ listingId, viewerHash, viewDay }],
        skipDuplicates: true,
      });
      if ((inserted?.count ?? 0) > 0) {
        await this.prisma.listing.update({
          where: { id: listingId },
          data: { viewsCount: { increment: 1 } },
        });
      }
      return;
    }

    await this.prisma.listing.update({
      where: { id: listingId },
      data: { viewsCount: { increment: 1 } },
    });
  }

  private async assertSellerCanManageListing(
    listing: { accountId: string; account?: { ownerUserId: string } | null },
    userId: string,
    userRole?: string,
    errorMessage = 'You do not have permission to modify this listing',
  ): Promise<void> {
    if (userRole === 'SUPER_ADMIN') return;
    if (listing.account?.ownerUserId === userId) return;

    const memberModel = (this.prisma as any).accountMember;
    if (memberModel?.findFirst) {
      const membership = await memberModel.findFirst({
        where: {
          accountId: listing.accountId,
          userId,
          role: { in: ['owner', 'manager', 'lister'] },
        },
        select: { id: true },
      });
      if (membership) return;
    }

    throw new ForbiddenException(errorMessage);
  }

  private async invalidateSellerStatsCache(
    ...userIds: Array<string | null | undefined>
  ): Promise<void> {
    if (!this.redis?.del) return;
    const unique = Array.from(
      new Set(userIds.filter((u): u is string => Boolean(u))),
    );
    await Promise.all(
      unique.map((uid) =>
        this.redis.del(`seller:ads:stats:${uid}`).catch(() => undefined),
      ),
    );
  }

  async getMapListings(query: MapListingsQueryDto) {
    const {
      minLat,
      maxLat,
      minLng,
      maxLng,
      zoom = 12,
      listingKind,
      categorySlug,
      minPrice,
      maxPrice,
      q,
      page = 1,
      limit = 100,
    } = query;

    if (minLat > maxLat || minLng > maxLng) {
      throw new BadRequestException(
        'Invalid bounding box: minLat/minLng must be <= maxLat/maxLng',
      );
    }

    const ver = (await this.redis?.get?.('listings:feed:ver').catch(() => null)) || '1';
    const cacheKey = `listings:map:v${ver}:${minLat.toFixed(3)}:${maxLat.toFixed(3)}:${minLng.toFixed(3)}:${maxLng.toFixed(3)}:z${Math.round(zoom)}:${listingKind ?? ''}:${categorySlug ?? ''}:${minPrice ?? ''}:${maxPrice ?? ''}:${q ?? ''}:p${page}:l${limit}`;
    const cached = await this.redis?.get?.(cacheKey).catch(() => null);
    if (cached) {
      try {
        return JSON.parse(cached);
      } catch {
        // ignore cache parse error
      }
    }

    const conditions: Prisma.Sql[] = [
      Prisma.sql`l.publication_status = 'published'`,
      Prisma.sql`l.moderation_status = 'approved'`,
      Prisma.sql`l.deleted_at IS NULL`,
      Prisma.sql`l.display_location && ST_MakeEnvelope(${minLng}, ${minLat}, ${maxLng}, ${maxLat}, 4326)`,
    ];

    if (listingKind) {
      conditions.push(Prisma.sql`l.listing_kind = ${listingKind}`);
    }
    if (categorySlug) {
      conditions.push(
        Prisma.sql`EXISTS (SELECT 1 FROM categories c WHERE c.id = l.category_id AND c.slug = ${categorySlug})`,
      );
    }
    if (minPrice !== undefined) {
      conditions.push(Prisma.sql`l.price >= ${minPrice}`);
    }
    if (maxPrice !== undefined) {
      conditions.push(Prisma.sql`l.price <= ${maxPrice}`);
    }
    if (q && q.trim().length > 0) {
      const pattern = `%${q.trim()}%`;
      conditions.push(
        Prisma.sql`(l.title ILIKE ${pattern} OR l.full_address ILIKE ${pattern})`,
      );
    }

    const whereSql = Prisma.join(conditions, ' AND ');
    const offset = (page - 1) * limit;

    let items: any[] = [];
    const clustered = zoom < 14;

    if (clustered) {
      // Grid size scales inversely with zoom level
      const gridSize = Math.max(0.002, 0.5 / Math.pow(2, Math.max(1, zoom - 6)));
      const rows = await this.prisma.$queryRaw<any[]>`
        SELECT
          COUNT(*)::int AS count,
          AVG(ST_Y(l.display_location))::float AS latitude,
          AVG(ST_X(l.display_location))::float AS longitude,
          MIN(l.price)::float AS "minPrice",
          MAX(l.price)::float AS "maxPrice",
          CASE WHEN COUNT(*) = 1 THEN MAX(l.id::text) ELSE NULL END AS id,
          CASE WHEN COUNT(*) = 1 THEN MAX(l.title) ELSE NULL END AS title,
          CASE WHEN COUNT(*) = 1 THEN MAX(l.price)::float ELSE NULL END AS price,
          CASE WHEN COUNT(*) = 1 THEN MAX(l.currency) ELSE NULL END AS currency,
          CASE WHEN COUNT(*) = 1 THEN MAX(l.listing_kind) ELSE NULL END AS "listingKind",
          CASE WHEN COUNT(*) = 1 THEN MAX(l.full_address) ELSE NULL END AS address
        FROM listings l
        WHERE ${whereSql}
        GROUP BY ST_SnapToGrid(l.display_location, ${gridSize})
        LIMIT ${limit} OFFSET ${offset}
      `;
      items = rows.map((r) => ({
        isCluster: r.count > 1,
        count: r.count,
        latitude: r.latitude,
        longitude: r.longitude,
        minPrice: r.minPrice,
        maxPrice: r.maxPrice,
        ...(r.count === 1
          ? {
              id: r.id,
              title: r.title,
              price: r.price,
              currency: r.currency,
              listingKind: r.listingKind,
              address: r.address,
            }
          : {}),
      }));
    } else {
      const rows = await this.prisma.$queryRaw<any[]>`
        SELECT
          l.id::text AS id,
          l.title AS title,
          l.price::float AS price,
          l.currency AS currency,
          l.listing_kind AS "listingKind",
          ST_Y(l.display_location)::float AS latitude,
          ST_X(l.display_location)::float AS longitude,
          l.full_address AS address,
          (SELECT m.storage_key FROM listing_media m WHERE m.listing_id = l.id ORDER BY m.sort_order ASC LIMIT 1) AS "thumbnailKey"
        FROM listings l
        WHERE ${whereSql}
        ORDER BY l.created_at DESC
        LIMIT ${limit} OFFSET ${offset}
      `;
      items = rows.map((r) => ({
        isCluster: false,
        count: 1,
        id: r.id,
        title: r.title,
        price: r.price,
        currency: r.currency,
        listingKind: r.listingKind,
        latitude: r.latitude,
        longitude: r.longitude,
        address: r.address,
        thumbnailUrl: r.thumbnailKey ?? null,
      }));
    }

    const result = {
      data: items,
      meta: {
        page,
        limit,
        zoom,
        clustered,
        count: items.length,
      },
    };

    await this.redis
      ?.set?.(cacheKey, JSON.stringify(result), 60)
      .catch(() => undefined);

    return result;
  }

  private async invalidateFeedCache(listingId?: string): Promise<void> {
    if (this.listingsCache) {
      return this.listingsCache.invalidateFeedCache(listingId);
    }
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
}
