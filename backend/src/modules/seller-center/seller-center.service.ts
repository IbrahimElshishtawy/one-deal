import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
  Optional,
} from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';
import { RedisService } from '../../core/redis/redis.service';
import { SecurityAuditService } from '../../core/security/security-audit.service';
import {
  AvailabilityStatus,
  ModerationStatus,
  PublicationStatus,
  VerificationStatus,
} from '../../core/enums/domain.enums';
import {
  assertCanPublish,
  computeListingCompleteness,
  computeSellerAllowedActions,
} from '../listings/listings-state-machine';
import { SellerCategoryPermissionsService } from '../accounts/services/seller-category-permissions.service';
import {
  BulkListingsActionDto,
  CreateSellerDealDto,
  SellerAnalyticsQueryDto,
  SellerConversationsQueryDto,
  SellerDealsQueryDto,
  SellerDealStatus,
  SellerDepartmentQueryDto,
  SellerInteractionsQueryDto,
  SellerListingsQueryDto,
  UpdateSellerDealDto,
} from './dto/seller-center.dto';

@Injectable()
export class SellerCenterService {
  constructor(
    private readonly prisma: PrismaService,
    @Optional() private readonly securityAudit?: SecurityAuditService,
    @Optional()
    private readonly sellerCategoryPermissions?: SellerCategoryPermissionsService,
    @Optional() private readonly redis?: RedisService,
  ) {}

  /**
   * Resolves all active approved seller account IDs owned or managed by `userId`.
   * Strictly enforces object-level seller isolation so a seller can NEVER read or
   * mutate another seller's management records.
   */
  async getAuthorizedSellerAccountIds(userId: string): Promise<string[]> {
    const accounts = await this.prisma.account.findMany({
      where: {
        isActive: true,
        deletedAt: null,
        verificationStatus: VerificationStatus.APPROVED,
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
      select: { id: true },
    });

    if (accounts.length === 0) {
      throw new ForbiddenException({
        code: 'SELLER_ACCOUNT_NOT_APPROVED',
        message:
          'An active approved seller account is required to access the Seller Center.',
      });
    }

    return accounts.map((a) => a.id);
  }

  /**
   * Resolves and enforces department-level seller isolation.
   * When a section/categorySlug is requested, verifies that at least one of the
   * seller's authorized accounts holds an APPROVED SellerCategoryPermission for
   * that department, and returns a Prisma listing category filter so data from
   * other departments is never mixed or leaked.
   */
  async resolveDepartmentScope(
    accountIds: string[],
    rawSection?: string | null,
  ): Promise<{
    sectionSlug: string | null;
    listingCategoryWhere: Record<string, any> | null;
  }> {
    const trimmed = rawSection?.trim();
    if (!trimmed) {
      return { sectionSlug: null, listingCategoryWhere: null };
    }

    const fallbackNormalize = (value: string): string | null => {
      const aliases: Record<string, string> = {
        'real-estate': 'real-estate',
        real_estate: 'real-estate',
        realestate: 'real-estate',
        'building-materials': 'building-materials',
        building_materials: 'building-materials',
        construction: 'building-materials',
        materials: 'building-materials',
        services: 'services',
        'home-services': 'services',
        home_services: 'services',
        engineering: 'services',
        'home-appliances': 'home-appliances',
        home_appliances: 'home-appliances',
        appliances: 'home-appliances',
        decor: 'home-appliances',
        cars: 'cars',
        automotive: 'cars',
        vehicles: 'cars',
        fashion: 'fashion',
        clothes: 'fashion',
        accessories: 'fashion',
      };
      return aliases[value.toLowerCase()] ?? null;
    };

    const sectionSlug =
      this.sellerCategoryPermissions?.normalizeSectionSlug(trimmed) ??
      fallbackNormalize(trimmed);

    if (!sectionSlug) {
      throw new BadRequestException({
        code: 'INVALID_DEPARTMENT_SECTION',
        message: `Unsupported marketplace department: '${trimmed}'.`,
      });
    }

    const permissionDelegate = (this.prisma as any).sellerCategoryPermission;
    if (permissionDelegate?.findFirst) {
      const approved = await permissionDelegate.findFirst({
        where: {
          accountId: { in: accountIds },
          categorySlug: sectionSlug,
          status: 'APPROVED',
        },
        select: { id: true },
      });

      if (!approved) {
        throw new ForbiddenException({
          code: 'DEPARTMENT_SELLER_ACCESS_DENIED',
          message: `You do not have approved seller access for department '${sectionSlug}'.`,
          departmentSlug: sectionSlug,
        });
      }
    }

    const listingCategoryWhere = {
      category: {
        OR: [
          { slug: sectionSlug },
          { parent: { slug: sectionSlug } },
          { parent: { parent: { slug: sectionSlug } } },
        ],
      },
    };

    return { sectionSlug, listingCategoryWhere };
  }

  /**
   * Resolves the Prisma filter for account-wide queries, strictly restricting
   * results to departments where the seller holds an APPROVED SellerCategoryPermission.
   */
  async resolveApprovedDepartmentsScope(accountIds: string[]): Promise<{
    approvedSlugs: string[];
    listingCategoryWhere: Record<string, any> | null;
  }> {
    const permissionDelegate = (this.prisma as any).sellerCategoryPermission;
    if (!permissionDelegate?.findMany) {
      return { approvedSlugs: [], listingCategoryWhere: null };
    }

    const perms = await permissionDelegate.findMany({
      where: {
        accountId: { in: accountIds },
        status: 'APPROVED',
      },
      select: { categorySlug: true },
    });

    const approvedSlugs = Array.from(
      new Set<string>(
        (perms ?? [])
          .map((p: any) => String(p.categorySlug ?? '').trim())
          .filter((s: string) => s.length > 0),
      ),
    );

    if (approvedSlugs.length === 0) {
      return {
        approvedSlugs: [],
        listingCategoryWhere: { id: { in: [] } },
      };
    }

    return {
      approvedSlugs,
      listingCategoryWhere: {
        category: {
          OR: [
            { slug: { in: approvedSlugs } },
            { parent: { slug: { in: approvedSlugs } } },
            { parent: { parent: { slug: { in: approvedSlugs } } } },
          ],
        },
      },
    };
  }

  /**
   * Resolves the authoritative root department from a listing's category tree.
   */
  private resolveListingRootDepartment(category: any): {
    departmentSlug: string;
    departmentNameAr: string;
    departmentNameEn: string;
    productDomain: string;
  } {
    const root = category?.parent?.parent ?? category?.parent ?? category;
    const rawSlug = String(root?.slug ?? '').trim().toLowerCase();
    const departmentSlug =
      this.sellerCategoryPermissions?.normalizeSectionSlug(rawSlug) ?? rawSlug;
    const productDomain =
      departmentSlug === 'home-appliances'
        ? 'commerce'
        : departmentSlug === 'real-estate'
          ? 'real_estate'
          : departmentSlug === 'services'
            ? 'service'
            : departmentSlug || 'general';
    return {
      departmentSlug,
      departmentNameAr: root?.nameAr ?? '',
      departmentNameEn: root?.nameEn ?? '',
      productDomain,
    };
  }

  /**
   * Unified Seller Center Dashboard summary backed strictly by real database records.
   * When `query.categorySlug` or `query.section` is provided, strictly isolates all
   * KPIs, listings, favorites, conversations, bookings, and deals to that department.
   */
  async getDashboard(userId: string, query?: SellerDepartmentQueryDto) {
    const accountIds = await this.getAuthorizedSellerAccountIds(userId);
    const { sectionSlug, listingCategoryWhere } =
      await this.resolveDepartmentScope(
        accountIds,
        query?.categorySlug ?? query?.section,
      );

    const listingWhere: any = {
      accountId: { in: accountIds },
      deletedAt: null,
      ...(listingCategoryWhere ?? {}),
    };
    const [
      totalAds,
      activeAds,
      listingTotals,
      listingStatusCounts,
      listings,
      favoritesCount,
      conversations,
      pendingBookingsCount,
      deals,
    ] = await Promise.all([
      this.prisma.listing.count({ where: listingWhere }),
      this.prisma.listing.count({
        where: {
          ...listingWhere,
          publicationStatus: 'published',
          availabilityStatus: 'available',
        },
      }),
      this.prisma.listing.aggregate({
        where: listingWhere,
        _sum: {
          viewsCount: true,
          contactRevealsCount: true,
        },
      }),
      this._getSellerListingsStatusStats(accountIds, listingCategoryWhere),
      this.prisma.listing.findMany({
        where: listingWhere,
        select: {
          id: true,
          title: true,
          price: true,
          currency: true,
          publicationStatus: true,
          moderationStatus: true,
          availabilityStatus: true,
          viewsCount: true,
          contactRevealsCount: true,
          createdAt: true,
          media: {
            take: 1,
            orderBy: { sortOrder: 'asc' },
            select: { publicUrl: true },
          },
          _count: {
            select: { favorites: true, conversations: true },
          },
        },
        orderBy: { viewsCount: 'desc' },
        take: 5,
      }),
      this.prisma.favorite.count({
        where: { listing: listingWhere },
      }),
      this.prisma.conversation.findMany({
        where: {
          sellerAccountId: { in: accountIds },
          ...(listingCategoryWhere ? { listing: listingCategoryWhere } : {}),
        },
        orderBy: { lastMessageAt: 'desc' },
        take: 10,
        include: {
          listing: { select: { id: true, title: true, price: true } },
          buyer: { select: { id: true, fullName: true, avatarUrl: true } },
          messages: {
            where: { senderUserId: { not: userId }, status: { not: 'read' } },
            select: { id: true },
          },
        },
      }),
      this.prisma.booking.count({
        where: {
          providerAccountId: { in: accountIds },
          status: 'pending',
          ...(listingCategoryWhere ? { listing: listingCategoryWhere } : {}),
        },
      }),
      this.prisma.sellerDeal.findMany({
        where: {
          sellerAccountId: { in: accountIds },
          ...(listingCategoryWhere ? { listing: listingCategoryWhere } : {}),
        },
        orderBy: { updatedAt: 'desc' },
        take: 20,
        include: {
          listing: { select: { id: true, title: true } },
        },
      }),
    ]);

    const totalViews = listingTotals._sum.viewsCount ?? 0;
    const totalContacts = listingTotals._sum.contactRevealsCount ?? 0;
    const unreadConversationsCount = conversations.filter(
      (c) => c.messages.length > 0,
    ).length;
    const completedDealsCount = deals.filter(
      (d) => d.status === SellerDealStatus.COMPLETED,
    ).length;

    const topListings = listings.map((l) => ({
      id: l.id,
      title: l.title,
      price: Number(l.price),
      currency: l.currency,
      publicationStatus: l.publicationStatus,
      availabilityStatus: l.availabilityStatus,
      viewsCount: l.viewsCount,
      favoritesCount: l._count.favorites,
      inquiriesCount: l._count.conversations + l.contactRevealsCount,
      thumbnailUrl: l.media[0]?.publicUrl ?? null,
    }));

    const recentConversations = conversations.slice(0, 5).map((c) => ({
      id: c.id,
      listingId: c.listingId,
      listingTitle: c.listing?.title ?? '',
      customerName: c.buyer?.fullName ?? 'Customer',
      customerAvatarUrl: c.buyer?.avatarUrl ?? null,
      lastMessageText: c.lastMessageText ?? '',
      lastMessageAt: c.lastMessageAt,
      unreadCount: c.messages.length,
    }));

    const recentActivities = [
      ...deals.slice(0, 5).map((d) => ({
        id: `deal-${d.id}`,
        type: 'deal',
        title: d.listing?.title ?? d.customerName,
        subtitle: `${d.customerName} • ${d.status}`,
        timestamp: d.updatedAt,
      })),
      ...recentConversations.slice(0, 3).map((c) => ({
        id: `conv-${c.id}`,
        type: 'inquiry',
        title: c.listingTitle,
        subtitle: `${c.customerName}: ${c.lastMessageText}`,
        timestamp: c.lastMessageAt ?? new Date(),
      })),
    ]
      .sort(
        (a, b) =>
          new Date(b.timestamp).getTime() - new Date(a.timestamp).getTime(),
      )
      .slice(0, 8);

    return {
      summary: {
        totalAds,
        activeAds,
        pendingAds: listingStatusCounts.pending,
        rejectedAds: listingStatusCounts.rejected,
        soldOrRentedAds: listingStatusCounts.sold,
        draftAds: listingStatusCounts.draft,
        totalViews,
        totalFavorites: favoritesCount,
        totalContacts,
        totalConversations: conversations.length,
        unreadConversations: unreadConversationsCount,
        pendingInquiries: unreadConversationsCount + pendingBookingsCount,
        completedDealsCount,
        totalDealsCount: deals.length,
      },
      topListings,
      recentConversations,
      recentActivities,
      capabilities: {
        hasDedicatedSocialPosts: false,
        v1SalesCrmSellerReportedOnly: true,
      },
    };
  }

  /**
   * Paginated seller advertisements with real metrics, sort & filters.
   */
  async getSellerListings(userId: string, query: SellerListingsQueryDto) {
    const accountIds = await this.getAuthorizedSellerAccountIds(userId);
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const skip = (page - 1) * limit;

    const where: any = {
      accountId: { in: accountIds },
      deletedAt: null,
    };

    if (query.status && query.status !== 'all') {
      const s = query.status.toLowerCase();
      if (s === 'rejected') {
        where.moderationStatus = { in: ['rejected', 'changes_required'] };
        where.publicationStatus = { not: 'archived' };
      } else if (s === 'changes_required') {
        where.moderationStatus = 'changes_required';
        where.publicationStatus = { not: 'archived' };
      } else if (s === 'pending' || s === 'pending_review') {
        where.moderationStatus = 'pending';
        where.publicationStatus = { not: 'archived' };
      } else if (s === 'draft') {
        where.moderationStatus = 'draft';
        where.publicationStatus = { not: 'archived' };
      } else if (s === 'published' || s === 'active') {
        where.moderationStatus = 'approved';
        where.publicationStatus = 'published';
        where.isAdminSuspended = false;
      } else if (s === 'paused' || s === 'hidden') {
        where.moderationStatus = 'approved';
        where.publicationStatus = 'hidden';
        where.isAdminSuspended = false;
      } else if (s === 'admin_suspended') {
        where.isAdminSuspended = true;
      } else if (s === 'sold' || s === 'completed') {
        where.availabilityStatus = { in: ['sold', 'rented'] };
        where.publicationStatus = { not: 'archived' };
      } else {
        where.publicationStatus = s;
      }
    }

    if (query.availability && query.availability !== 'all') {
      where.availabilityStatus = query.availability;
    }

    const requestedDept = query.categorySlug ?? query.section;
    if (requestedDept && requestedDept.trim().length > 0) {
      const { listingCategoryWhere } = await this.resolveDepartmentScope(
        accountIds,
        requestedDept,
      );
      if (listingCategoryWhere) {
        where.AND = [...(where.AND ?? []), listingCategoryWhere];
      }
    } else {
      const { listingCategoryWhere } =
        await this.resolveApprovedDepartmentsScope(accountIds);
      if (listingCategoryWhere) {
        where.AND = [...(where.AND ?? []), listingCategoryWhere];
      }
    }

    if (query.subcategoryId) {
      where.categoryId = query.subcategoryId;
    } else if (query.categoryId) {
      where.AND = [
        ...(where.AND ?? []),
        {
          OR: [
            { categoryId: query.categoryId },
            { category: { parentId: query.categoryId } },
          ],
        },
      ];
    }

    if (query.minPrice !== undefined || query.maxPrice !== undefined) {
      where.price = {
        ...(query.minPrice !== undefined ? { gte: query.minPrice } : {}),
        ...(query.maxPrice !== undefined ? { lte: query.maxPrice } : {}),
      };
    }

    if (query.createdFrom || query.createdTo) {
      where.createdAt = {
        ...(query.createdFrom ? { gte: new Date(query.createdFrom) } : {}),
        ...(query.createdTo ? { lte: new Date(query.createdTo) } : {}),
      };
    }

    if (query.expiresBefore) {
      where.expiresAt = { lte: new Date(query.expiresBefore) };
    }

    if (query.search && query.search.trim().length > 0) {
      const q = query.search.trim();
      const isUuid =
        /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(
          q,
        );
      where.AND = [
        ...(where.AND ?? []),
        {
          OR: [
            ...(isUuid ? [{ id: q }] : []),
            { title: { contains: q, mode: 'insensitive' } },
            { description: { contains: q, mode: 'insensitive' } },
            { cityName: { contains: q, mode: 'insensitive' } },
            { governorateName: { contains: q, mode: 'insensitive' } },
            { category: { nameAr: { contains: q, mode: 'insensitive' } } },
            { category: { nameEn: { contains: q, mode: 'insensitive' } } },
            { area: { nameAr: { contains: q, mode: 'insensitive' } } },
            { area: { nameEn: { contains: q, mode: 'insensitive' } } },
          ],
        },
      ];
    }

    const orderBy: any =
      query.sort === 'oldest'
        ? { createdAt: 'asc' }
        : query.sort === 'recently_updated'
          ? { updatedAt: 'desc' }
          : query.sort === 'highest_price'
            ? { price: 'desc' }
            : query.sort === 'lowest_price'
              ? { price: 'asc' }
              : query.sort === 'most_viewed'
                ? { viewsCount: 'desc' }
                : query.sort === 'least_viewed'
                  ? { viewsCount: 'asc' }
                  : { createdAt: 'desc' };

    const [total, items] = await Promise.all([
      this.prisma.listing.count({ where }),
      this.prisma.listing.findMany({
        where,
        skip,
        take: limit,
        orderBy,
        include: {
          category: {
            select: {
              id: true,
              slug: true,
              nameAr: true,
              nameEn: true,
              parentId: true,
              parent: {
                select: {
                  id: true,
                  slug: true,
                  nameAr: true,
                  nameEn: true,
                  parent: {
                    select: { id: true, slug: true, nameAr: true, nameEn: true },
                  },
                },
              },
            },
          },
          area: {
            select: {
              nameAr: true,
              nameEn: true,
              city: {
                select: {
                  nameAr: true,
                  nameEn: true,
                  governorate: { select: { nameAr: true, nameEn: true } },
                },
              },
            },
          },
          media: {
            take: 1,
            orderBy: { sortOrder: 'asc' },
            select: { publicUrl: true },
          },
          _count: {
            select: {
              favorites: true,
              conversations: true,
              bookings: true,
              media: true,
            },
          },
        },
      }),
    ]);

    return {
      items: items.map((l: any) => {
        const mediaCount = l._count?.media ?? l.media?.length ?? 0;
        const resolvedCity =
          l.cityName || l.area?.city?.nameAr || l.area?.nameAr || null;
        const resolvedGov =
          l.governorateName || l.area?.city?.governorate?.nameAr || null;
        const resolvedDept = this.resolveListingRootDepartment(l.category);
        return {
          id: l.id,
          title: l.title,
          description: l.description ?? null,
          price: Number(l.price),
          currency: l.currency,
          listingKind: l.listingKind,
          moderationStatus: l.moderationStatus,
          publicationStatus: l.publicationStatus,
          availabilityStatus: l.availabilityStatus,
          availableQuantity:
            typeof l.availableQuantity === 'number' ? l.availableQuantity : null,
          isAdminSuspended: Boolean(l.isAdminSuspended),
          adminSuspensionReason: l.adminSuspensionReason ?? null,
          rejectionReason: l.rejectionReason ?? null,
          moderationNotes: l.moderationNotes ?? null,
          departmentSlug: resolvedDept.departmentSlug,
          departmentNameAr: resolvedDept.departmentNameAr,
          departmentNameEn: resolvedDept.departmentNameEn,
          productDomain: resolvedDept.productDomain,
          categoryId: l.category?.id ?? l.categoryId ?? null,
          categorySlug: l.category?.slug ?? '',
          categoryNameAr: l.category?.nameAr ?? '',
          categoryNameEn: l.category?.nameEn ?? '',
          parentCategoryId: l.category?.parent?.id ?? l.category?.parentId ?? null,
          parentCategorySlug: l.category?.parent?.slug ?? null,
          parentCategoryNameAr: l.category?.parent?.nameAr ?? null,
          parentCategoryNameEn: l.category?.parent?.nameEn ?? null,
          cityName: resolvedCity,
          governorateName: resolvedGov,
          areaName: l.area?.nameAr ?? null,
          thumbnailUrl: l.media?.[0]?.publicUrl ?? null,
          mediaCount,
          viewsCount: l.viewsCount,
          favoritesCount: l._count?.favorites ?? 0,
          contactRevealsCount: l.contactRevealsCount,
          inquiriesCount:
            (l._count?.conversations ?? 0) + (l._count?.bookings ?? 0),
          completenessScore: computeListingCompleteness({
            title: l.title,
            description: l.description,
            price: l.price,
            mediaCount,
            cityName: resolvedCity,
            areaId: l.areaId,
            attributes: l.attributes,
          }),
          allowedActions: computeSellerAllowedActions({
            moderationStatus: l.moderationStatus,
            publicationStatus: l.publicationStatus,
            availabilityStatus: l.availabilityStatus,
            listingKind: l.listingKind,
            isAdminSuspended: Boolean(l.isAdminSuspended),
          }),
          createdAt: l.createdAt,
          updatedAt: l.updatedAt,
          expiresAt: l.expiresAt ?? null,
        };
      }),
      meta: {
        total,
        page,
        limit,
        totalPages: Math.ceil(total / limit),
      },
    };
  }

  /**
   * Seller-owned listing detail (supports ALL statuses: draft, pending, rejected,
   * paused, sold, expired, archived, active). Strictly enforces ownership isolation.
   */
  async getSellerListingDetail(userId: string, listingId: string) {
    const accountIds = await this.getAuthorizedSellerAccountIds(userId);
    const listing: any = await this.prisma.listing.findFirst({
      where: {
        id: listingId,
        accountId: { in: accountIds },
        deletedAt: null,
      },
      include: {
        category: {
          select: {
            id: true,
            slug: true,
            nameAr: true,
            nameEn: true,
            parentId: true,
            parent: {
              select: {
                id: true,
                slug: true,
                nameAr: true,
                nameEn: true,
                parent: {
                  select: { id: true, slug: true, nameAr: true, nameEn: true },
                },
              },
            },
          },
        },
        area: {
          select: {
            id: true,
            nameAr: true,
            nameEn: true,
            city: {
              select: {
                id: true,
                nameAr: true,
                nameEn: true,
                governorate: { select: { nameAr: true, nameEn: true } },
              },
            },
          },
        },
        media: {
          orderBy: { sortOrder: 'asc' },
          select: {
            id: true,
            mediaType: true,
            storageKey: true,
            publicUrl: true,
            thumbnailUrl: true,
            sortOrder: true,
            isPrimary: true,
          },
        },
        _count: {
          select: {
            favorites: true,
            conversations: true,
            bookings: true,
            propertyViewings: true,
          },
        },
      },
    });

    if (!listing) {
      throw new NotFoundException('Advertisement not found');
    }

    const resolvedDept = this.resolveListingRootDepartment(listing.category);
    if (resolvedDept.departmentSlug) {
      await this.resolveDepartmentScope(accountIds, resolvedDept.departmentSlug);
    }

    const historyModel = (this.prisma as any).listingModerationHistory;
    const moderationHistory = historyModel?.findMany
      ? await historyModel.findMany({
          where: { listingId },
          orderBy: { createdAt: 'desc' },
          take: 25,
        })
      : [];

    const mediaCount = listing.media?.length ?? 0;
    const resolvedCity =
      listing.cityName ||
      listing.area?.city?.nameAr ||
      listing.area?.nameAr ||
      null;
    const resolvedGov =
      listing.governorateName ||
      listing.area?.city?.governorate?.nameAr ||
      null;

    return {
      id: listing.id,
      title: listing.title,
      description: listing.description ?? '',
      price: Number(listing.price),
      currency: listing.currency,
      listingKind: listing.listingKind,
      contactChannel: listing.contactChannel,
      availableQuantity: listing.availableQuantity ?? 1,
      moderationStatus: listing.moderationStatus,
      publicationStatus: listing.publicationStatus,
      availabilityStatus: listing.availabilityStatus,
      isAdminSuspended: Boolean(listing.isAdminSuspended),
      departmentSlug: resolvedDept.departmentSlug,
      departmentNameAr: resolvedDept.departmentNameAr,
      departmentNameEn: resolvedDept.departmentNameEn,
      productDomain: resolvedDept.productDomain,
      adminSuspensionReason: listing.adminSuspensionReason ?? null,
      adminSuspendedAt: listing.adminSuspendedAt ?? null,
      rejectionReason: listing.rejectionReason ?? null,
      moderationNotes: listing.moderationNotes ?? null,
      categoryId: listing.category?.id ?? listing.categoryId,
      categorySlug: listing.category?.slug ?? '',
      categoryNameAr: listing.category?.nameAr ?? '',
      categoryNameEn: listing.category?.nameEn ?? '',
      parentCategoryId:
        listing.category?.parent?.id ?? listing.category?.parentId ?? null,
      parentCategorySlug: listing.category?.parent?.slug ?? null,
      parentCategoryNameAr: listing.category?.parent?.nameAr ?? null,
      parentCategoryNameEn: listing.category?.parent?.nameEn ?? null,
      areaId: listing.areaId,
      cityName: resolvedCity,
      governorateName: resolvedGov,
      districtName: listing.districtName ?? null,
      street: listing.street ?? null,
      fullAddress: listing.fullAddress ?? null,
      areaName: listing.area?.nameAr ?? null,
      latitude: listing.latitude ?? null,
      longitude: listing.longitude ?? null,
      attributes: listing.attributes ?? {},
      media: listing.media ?? [],
      thumbnailUrl: listing.media?.[0]?.publicUrl ?? null,
      mediaCount,
      viewsCount: listing.viewsCount,
      favoritesCount: listing._count?.favorites ?? 0,
      contactRevealsCount: listing.contactRevealsCount,
      inquiriesCount:
        (listing._count?.conversations ?? 0) + (listing._count?.bookings ?? 0),
      viewingsCount: listing._count?.propertyViewings ?? 0,
      completenessScore: computeListingCompleteness({
        title: listing.title,
        description: listing.description,
        price: listing.price,
        mediaCount,
        cityName: resolvedCity,
        areaId: listing.areaId,
        attributes: listing.attributes,
      }),
      allowedActions: computeSellerAllowedActions({
        moderationStatus: listing.moderationStatus,
        publicationStatus: listing.publicationStatus,
        availabilityStatus: listing.availabilityStatus,
        listingKind: listing.listingKind,
        isAdminSuspended: Boolean(listing.isAdminSuspended),
      }),
      moderationHistory: moderationHistory.map((h: any) => ({
        id: h.id,
        reviewerId: h.reviewerId ?? null,
        decision: h.decision,
        rejectionReason: h.rejectionReason ?? null,
        adminNotes: h.adminNotes ?? null,
        previousStatus: h.previousStatus,
        newStatus: h.newStatus,
        createdAt: h.createdAt,
      })),
      createdAt: listing.createdAt,
      updatedAt: listing.updatedAt,
      expiresAt: listing.expiresAt ?? null,
      approvedAt: listing.approvedAt ?? null,
    };
  }

  /**
   * Real server-side status counts for My Ads in a single lightweight query.
   */
  async getSellerListingsStats(userId: string, query?: SellerDepartmentQueryDto) {
    const accountIds = await this.getAuthorizedSellerAccountIds(userId);
    const { sectionSlug, listingCategoryWhere } =
      await this.resolveDepartmentScope(
        accountIds,
        query?.categorySlug ?? query?.section,
      );
    const cacheKey = `seller:ads:stats:${userId}:${sectionSlug ?? 'all'}`;
    if (this.redis?.get) {
      try {
        const cached = await this.redis.get(cacheKey);
        if (cached) return JSON.parse(cached);
      } catch {}
    }

    const stats = await this._getSellerListingsStatusStats(
      accountIds,
      listingCategoryWhere,
    );

    if (this.redis?.set) {
      await this.redis
        .set(cacheKey, JSON.stringify(stats), 20)
        .catch(() => undefined);
    }

    return stats;
  }

  private async _getSellerListingsStatusStats(
    accountIds: string[],
    listingCategoryWhere?: Record<string, any> | null,
  ) {
    const rows = await this.prisma.listing.groupBy({
      where: {
        accountId: { in: accountIds },
        deletedAt: null,
        ...(listingCategoryWhere ?? {}),
      },
      by: [
        'moderationStatus',
        'publicationStatus',
        'availabilityStatus',
        'isAdminSuspended',
      ],
      _count: { _all: true },
    });

    let published = 0;
    let pending = 0;
    let draft = 0;
    let rejected = 0;
    let changesRequired = 0;
    let archived = 0;
    let expired = 0;
    let paused = 0;
    let sold = 0;
    let adminSuspended = 0;

    for (const r of rows) {
      const count = r._count._all;
      const mod = (r.moderationStatus || '').toLowerCase();
      const pub = (r.publicationStatus || '').toLowerCase();
      const avail = (r.availabilityStatus || '').toLowerCase();
      const suspended = Boolean(r.isAdminSuspended);

      if (suspended) {
        adminSuspended += count;
      }

      if (
        pub !== 'archived' &&
        (avail === AvailabilityStatus.SOLD || avail === AvailabilityStatus.RENTED)
      ) {
        sold += count;
      }

      if (pub === 'archived') {
        archived += count;
      } else if (pub === 'expired') {
        expired += count;
      } else if (mod === 'draft') {
        draft += count;
      } else if (mod === 'pending') {
        pending += count;
      } else if (mod === 'rejected') {
        rejected += count;
      } else if (mod === 'changes_required') {
        changesRequired += count;
        rejected += count;
      } else if (mod === 'approved' && pub === 'hidden' && !suspended) {
        paused += count;
      } else if (mod === 'approved' && pub === 'published' && !suspended) {
        published += count;
      }
    }

    return {
      all: rows.reduce((sum, row) => sum + row._count._all, 0),
      published,
      pending,
      draft,
      rejected,
      changesRequired,
      archived,
      expired,
      paused,
      sold,
      adminSuspended,
    };
  }

  /**
   * Isolated per-listing analytics (7d/30d real deduplicated views, daily chart,
   * favorites, inquiries, contact reveals, and full moderation history).
   */
  async getListingAnalytics(userId: string, listingId: string) {
    const accountIds = await this.getAuthorizedSellerAccountIds(userId);
    const listing = await this.prisma.listing.findFirst({
      where: {
        id: listingId,
        accountId: { in: accountIds },
        deletedAt: null,
      },
      select: {
        id: true,
        title: true,
        viewsCount: true,
        contactRevealsCount: true,
        moderationStatus: true,
        publicationStatus: true,
        rejectionReason: true,
        moderationNotes: true,
        expiresAt: true,
        createdAt: true,
        updatedAt: true,
        _count: {
          select: { favorites: true, conversations: true, bookings: true },
        },
      },
    });

    if (!listing) {
      throw new NotFoundException('Advertisement not found');
    }

    const now = new Date();
    const start30d = new Date(now);
    start30d.setUTCHours(0, 0, 0, 0);
    start30d.setUTCDate(start30d.getUTCDate() - 29);

    const start7d = new Date(now);
    start7d.setUTCHours(0, 0, 0, 0);
    start7d.setUTCDate(start7d.getUTCDate() - 6);

    const viewModel = (this.prisma as any).listingViewEvent;
    const historyModel = (this.prisma as any).listingModerationHistory;

    const [viewEvents30d, uniqueViewerGroups, moderationHistory] =
      await Promise.all([
        viewModel?.findMany
          ? viewModel.findMany({
              where: { listingId, viewDay: { gte: start30d } },
              select: { viewDay: true },
            })
          : Promise.resolve([]),
        viewModel?.groupBy
          ? viewModel.groupBy({
              by: ['viewerHash'],
              where: { listingId },
            })
          : Promise.resolve([]),
        historyModel?.findMany
          ? historyModel.findMany({
              where: { listingId },
              orderBy: { createdAt: 'desc' },
              take: 25,
            })
          : Promise.resolve([]),
      ]);

    const dailyMap = new Map<string, number>();
    for (let i = 6; i >= 0; i--) {
      const d = new Date(now);
      d.setUTCHours(0, 0, 0, 0);
      d.setUTCDate(d.getUTCDate() - i);
      dailyMap.set(d.toISOString().slice(0, 10), 0);
    }

    let viewsLast7Days = 0;
    const viewsLast30Days = viewEvents30d.length;
    for (const ev of viewEvents30d) {
      const day = new Date(ev.viewDay);
      const key = day.toISOString().slice(0, 10);
      if (day >= start7d) {
        viewsLast7Days++;
        if (dailyMap.has(key)) {
          dailyMap.set(key, (dailyMap.get(key) ?? 0) + 1);
        }
      }
    }

    return {
      listingId: listing.id,
      title: listing.title,
      totalViews: listing.viewsCount,
      uniqueViews: uniqueViewerGroups.length,
      viewsLast7Days,
      viewsLast30Days,
      favoritesCount: listing._count.favorites,
      inquiriesCount: listing._count.conversations + listing._count.bookings,
      contactRevealsCount: listing.contactRevealsCount,
      dailyViews: Array.from(dailyMap.entries()).map(([date, views]) => ({
        date,
        views,
      })),
      moderationHistory: moderationHistory.map((h: any) => ({
        id: h.id,
        reviewerId: h.reviewerId ?? null,
        decision: h.decision,
        rejectionReason: h.rejectionReason ?? null,
        adminNotes: h.adminNotes ?? null,
        previousStatus: h.previousStatus,
        newStatus: h.newStatus,
        createdAt: h.createdAt,
      })),
    };
  }

  /**
   * Safely copies an owned advertisement into a brand-new Draft.
   * Never copies ID, publication/moderation status, views, favorites, or moderation history.
   */
  async duplicateListingAsDraft(userId: string, listingId: string) {
    const accountIds = await this.getAuthorizedSellerAccountIds(userId);
    const source = await this.prisma.listing.findFirst({
      where: {
        id: listingId,
        accountId: { in: accountIds },
        deletedAt: null,
      },
      include: {
        media: { orderBy: { sortOrder: 'asc' } },
      },
    });

    if (!source) {
      throw new NotFoundException('Advertisement not found');
    }

    if (this.sellerCategoryPermissions) {
      const { rootSection } =
        await this.sellerCategoryPermissions.resolveRootSectionForCategoryId(
          source.categoryId,
        );
      await this.sellerCategoryPermissions.assertSellerCategoryAuthorized(
        source.accountId,
        rootSection,
      );
    }

    const renewalDays = Number(process.env.LISTING_DEFAULT_EXPIRY_DAYS || 30);
    const expiresAt = new Date(
      Date.now() + Math.max(7, renewalDays) * 24 * 60 * 60 * 1000,
    );

    const created = await this.prisma.$transaction(async (tx) => {
      const draft = await tx.listing.create({
        data: {
          accountId: source.accountId,
          categoryId: source.categoryId,
          areaId: source.areaId,
          branchId: source.branchId,
          projectId: source.projectId,
          title: source.title.slice(0, 200),
          description: source.description,
          price: source.price,
          currency: source.currency,
          listingKind: source.listingKind,
          contactChannel: source.contactChannel,
          attributes: source.attributes ?? {},
          moderationStatus: ModerationStatus.DRAFT,
          publicationStatus: PublicationStatus.UNPUBLISHED,
          availabilityStatus: 'available',
          viewsCount: 0,
          contactRevealsCount: 0,
          rejectionReason: null,
          moderationNotes: null,
          approvedAt: null,
          expiresAt,
        },
      });

      if (source.media.length > 0 && (tx as any).listingMedia?.createMany) {
        await (tx as any).listingMedia.createMany({
          data: source.media.map((m, idx) => ({
            listingId: draft.id,
            mediaType: m.mediaType,
            storageKey: m.storageKey,
            publicUrl: m.publicUrl,
            thumbnailUrl: m.thumbnailUrl,
            sortOrder: m.sortOrder ?? idx,
            isPrimary: m.isPrimary,
            processingStatus: m.processingStatus,
          })),
        });
      }

      return draft;
    });

    if (this.redis?.del) {
      await this.redis.del(`seller:ads:stats:${userId}`).catch(() => undefined);
    }

    return {
      id: created.id,
      title: created.title,
      moderationStatus: created.moderationStatus,
      publicationStatus: created.publicationStatus,
      availabilityStatus: created.availabilityStatus,
      createdAt: created.createdAt,
    };
  }

  /**
   * Executes ownership-verified bulk actions (`archive` or `delete_drafts`)
   * returning transparent per-item results without bypassing moderation rules.
   */
  async bulkListingAction(userId: string, dto: BulkListingsActionDto) {
    const accountIds = await this.getAuthorizedSellerAccountIds(userId);
    const uniqueIds = Array.from(new Set(dto.listingIds));

    const ownedListings = await this.prisma.listing.findMany({
      where: {
        id: { in: uniqueIds },
        accountId: { in: accountIds },
        deletedAt: null,
      },
      select: {
        id: true,
        moderationStatus: true,
        publicationStatus: true,
        availabilityStatus: true,
        isAdminSuspended: true,
      },
    });
    const ownedMap = new Map(ownedListings.map((l) => [l.id, l as any]));

    const results: Array<{ id: string; success: boolean; error?: string }> = [];
    let succeeded = 0;
    let failed = 0;

    for (const id of uniqueIds) {
      const listing = ownedMap.get(id);
      if (!listing) {
        failed++;
        results.push({
          id,
          success: false,
          error: 'Listing not found or not owned by seller',
        });
        continue;
      }

      if (dto.action === 'delete_drafts') {
        if (listing.moderationStatus !== ModerationStatus.DRAFT) {
          failed++;
          results.push({
            id,
            success: false,
            error: 'Only draft listings can be deleted in bulk',
          });
          continue;
        }
        await this.prisma.listing.update({
          where: { id },
          data: {
            deletedAt: new Date(),
            publicationStatus: PublicationStatus.ARCHIVED,
          },
        });
        succeeded++;
        results.push({ id, success: true });
      } else if (dto.action === 'pause') {
        if (
          listing.moderationStatus !== ModerationStatus.APPROVED ||
          listing.publicationStatus !== PublicationStatus.PUBLISHED
        ) {
          failed++;
          results.push({
            id,
            success: false,
            error: 'Only active published listings can be paused',
          });
          continue;
        }
        await this.prisma.listing.update({
          where: { id },
          data: { publicationStatus: PublicationStatus.HIDDEN },
        });
        succeeded++;
        results.push({ id, success: true });
      } else if (dto.action === 'resume') {
        if (listing.isAdminSuspended) {
          failed++;
          results.push({
            id,
            success: false,
            error: 'Admin-suspended listings cannot be reactivated by seller',
          });
          continue;
        }
        if (
          listing.moderationStatus !== ModerationStatus.APPROVED ||
          listing.publicationStatus !== PublicationStatus.HIDDEN ||
          listing.availabilityStatus === AvailabilityStatus.SOLD ||
          listing.availabilityStatus === AvailabilityStatus.DISCONTINUED
        ) {
          failed++;
          results.push({
            id,
            success: false,
            error: 'Listing is not eligible for reactivation',
          });
          continue;
        }
        await this.prisma.listing.update({
          where: { id },
          data: { publicationStatus: PublicationStatus.PUBLISHED },
        });
        succeeded++;
        results.push({ id, success: true });
      } else {
        if (listing.publicationStatus === PublicationStatus.ARCHIVED) {
          failed++;
          results.push({
            id,
            success: false,
            error: 'Listing is already archived',
          });
          continue;
        }
        await this.prisma.listing.update({
          where: { id },
          data: { publicationStatus: PublicationStatus.ARCHIVED },
        });
        succeeded++;
        results.push({ id, success: true });
      }
    }

    if (this.redis?.del) {
      await this.redis.del(`seller:ads:stats:${userId}`).catch(() => undefined);
    }
    if (this.redis?.incr) {
      await Promise.all([
        this.redis.incr('listings:feed:ver').catch(() => undefined),
        this.redis.incr('home:feed:ver').catch(() => undefined),
      ]);
    }

    return {
      action: dto.action,
      succeeded,
      failed,
      results,
    };
  }

  /**
   * Renews an eligible approved (expired or published) advertisement,
   * extending expiresAt by configurable duration and recording an audit trail.
   */
  async renewListing(userId: string, listingId: string) {
    const accountIds = await this.getAuthorizedSellerAccountIds(userId);
    const listing = await this.prisma.listing.findFirst({
      where: {
        id: listingId,
        accountId: { in: accountIds },
        deletedAt: null,
      },
    });

    if (!listing) {
      throw new NotFoundException('Advertisement not found');
    }

    if ((listing as any).isAdminSuspended) {
      throw new ForbiddenException(
        'This listing was suspended by an administrator and cannot be renewed until restored.',
      );
    }

    if (listing.moderationStatus !== ModerationStatus.APPROVED) {
      throw new BadRequestException(
        'Only approved advertisements can be renewed. Rejected or draft listings must go through moderation review.',
      );
    }

    if (listing.publicationStatus === PublicationStatus.ARCHIVED) {
      throw new BadRequestException('Archived advertisements cannot be renewed');
    }

    assertCanPublish(listing);

    const renewalDays = Math.max(
      7,
      Number(process.env.LISTING_RENEWAL_DAYS || 30),
    );
    const now = new Date();
    const baseTime =
      listing.expiresAt && listing.expiresAt > now ? listing.expiresAt : now;
    const newExpiresAt = new Date(
      baseTime.getTime() + renewalDays * 24 * 60 * 60 * 1000,
    );

    const updated = await this.prisma.$transaction(async (tx) => {
      const saved = await tx.listing.update({
        where: { id: listingId },
        data: {
          publicationStatus: PublicationStatus.PUBLISHED,
          refreshedAt: now,
          expiresAt: newExpiresAt,
        },
      });

      if ((tx as any).auditLog?.create) {
        await (tx as any).auditLog.create({
          data: {
            actorType: 'user',
            actorId: userId,
            action: 'LISTING_RENEWED',
            targetEntity: 'listing',
            targetId: listingId,
            diffPayload: {
              previousExpiresAt: listing.expiresAt,
              newExpiresAt,
              renewalDays,
            },
          },
        });
      }

      if ((tx as any).notification?.create) {
        await (tx as any).notification.create({
          data: {
            userId,
            type: 'listing_renewed',
            title: 'تم تجديد إعلانك بنجاح',
            body: `تم تمديد صلاحية إعلانك "${listing.title}" لمدة ${renewalDays} يوماً.`,
            payload: {
              listingId,
              expiresAt: newExpiresAt.toISOString(),
              route: `/listings/${listingId}`,
            },
          },
        });
      }

      return saved;
    });

    if (this.redis?.del) {
      await this.redis.del(`seller:ads:stats:${userId}`).catch(() => undefined);
    }
    if (this.redis?.incr) {
      await Promise.all([
        this.redis.incr('listings:feed:ver').catch(() => undefined),
        this.redis.incr('home:feed:ver').catch(() => undefined),
      ]);
    }

    return {
      id: updated.id,
      publicationStatus: updated.publicationStatus,
      refreshedAt: updated.refreshedAt,
      expiresAt: updated.expiresAt,
    };
  }

  /**
   * Unified seller interactions center (inquiries, bookings, favorites)
   * exposing only safe, authorized customer display fields (zero private PII).
   */
  async getInteractions(userId: string, query: SellerInteractionsQueryDto) {
    const accountIds = await this.getAuthorizedSellerAccountIds(userId);
    const { listingCategoryWhere } = await this.resolveDepartmentScope(
      accountIds,
      query.categorySlug ?? query.section,
    );
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const typeFilter = (query.type || 'all').toLowerCase();

    const dateFilter: any = {};
    if (query.from) {
      const parsed = new Date(query.from);
      if (!Number.isNaN(parsed.getTime())) dateFilter.gte = parsed;
    }
    if (query.to) {
      const parsed = new Date(query.to);
      if (!Number.isNaN(parsed.getTime())) dateFilter.lte = parsed;
    }
    const hasDateFilter = Object.keys(dateFilter).length > 0;

    const listingScope: any = {
      accountId: { in: accountIds },
      deletedAt: null,
      ...(query.listingId ? { id: query.listingId } : {}),
      ...(listingCategoryWhere ?? {}),
    };

    const [listingTotals, conversations, bookings, favorites] =
      await Promise.all([
        this.prisma.listing.aggregate({
          where: listingScope,
          _sum: { viewsCount: true, contactRevealsCount: true },
        }),
        typeFilter === 'all' || typeFilter === 'inquiry'
          ? this.prisma.conversation.findMany({
              where: {
                sellerAccountId: { in: accountIds },
                ...(query.listingId ? { listingId: query.listingId } : {}),
                ...(listingCategoryWhere
                  ? { listing: listingCategoryWhere }
                  : {}),
                ...(hasDateFilter ? { createdAt: dateFilter } : {}),
              },
              orderBy: { createdAt: 'desc' },
              take: 50,
              include: {
                listing: { select: { id: true, title: true } },
                buyer: { select: { fullName: true } },
              },
            })
          : Promise.resolve([]),
        typeFilter === 'all' || typeFilter === 'booking'
          ? this.prisma.booking.findMany({
              where: {
                providerAccountId: { in: accountIds },
                ...(query.listingId ? { listingId: query.listingId } : {}),
                ...(listingCategoryWhere
                  ? { listing: listingCategoryWhere }
                  : {}),
                ...(hasDateFilter ? { createdAt: dateFilter } : {}),
              },
              orderBy: { createdAt: 'desc' },
              take: 50,
              include: {
                listing: { select: { id: true, title: true } },
                user: { select: { fullName: true } },
              },
            })
          : Promise.resolve([]),
        typeFilter === 'all' || typeFilter === 'favorite'
          ? this.prisma.favorite.findMany({
              where: {
                listing: listingScope,
                ...(hasDateFilter ? { createdAt: dateFilter } : {}),
              },
              orderBy: { createdAt: 'desc' },
              take: 50,
              select: {
                id: true,
                listingId: true,
                createdAt: true,
                listing: { select: { id: true, title: true } },
                user: { select: { fullName: true } },
              },
            })
          : Promise.resolve([]),
      ]);

    const combined = [
      ...conversations.map((c) => ({
        id: `inquiry-${c.id}`,
        type: 'inquiry',
        listingId: c.listingId,
        listingTitle: c.listing?.title ?? '',
        actorName: c.buyer?.fullName ?? 'Customer',
        summary: c.lastMessageText || 'Started a conversation',
        createdAt: c.lastMessageAt ?? c.createdAt,
      })),
      ...bookings.map((b) => ({
        id: `booking-${b.id}`,
        type: 'booking',
        listingId: b.listingId,
        listingTitle: b.listing?.title ?? b.reference,
        actorName: b.user?.fullName ?? 'Customer',
        summary: `Booking request (${b.status})`,
        createdAt: b.createdAt,
      })),
      ...favorites.map((f) => ({
        id: `favorite-${f.id}`,
        type: 'favorite',
        listingId: f.listingId,
        listingTitle: f.listing?.title ?? '',
        actorName: f.user?.fullName ?? 'Marketplace User',
        summary: 'Saved listing to favorites',
        createdAt: f.createdAt,
      })),
    ].sort(
      (a, b) =>
        new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime(),
    );

    const start = (page - 1) * limit;
    const paged = combined.slice(start, start + limit);

    return {
      summary: {
        views: listingTotals._sum.viewsCount ?? 0,
        contactRequests: listingTotals._sum.contactRevealsCount ?? 0,
        favorites: favorites.length,
        inquiries: conversations.length,
        bookings: bookings.length,
        comments: 0,
        shares: 0,
      },
      items: paged,
      meta: {
        total: combined.length,
        page,
        limit,
        totalPages: Math.ceil(combined.length / limit),
      },
    };
  }

  /**
   * Seller-scoped inbox conversations with unread count, search, and listing filter.
   */
  async getSellerConversations(
    userId: string,
    query: SellerConversationsQueryDto,
  ) {
    const accountIds = await this.getAuthorizedSellerAccountIds(userId);
    const { listingCategoryWhere } = await this.resolveDepartmentScope(
      accountIds,
      query.categorySlug ?? query.section,
    );
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;

    const conversations = await this.prisma.conversation.findMany({
      where: {
        sellerAccountId: { in: accountIds },
        ...(query.listingId ? { listingId: query.listingId } : {}),
        ...(listingCategoryWhere ? { listing: listingCategoryWhere } : {}),
        ...(query.search && query.search.trim().length > 0
          ? {
              OR: [
                {
                  buyer: {
                    fullName: {
                      contains: query.search.trim(),
                      mode: 'insensitive',
                    },
                  },
                },
                {
                  listing: {
                    title: {
                      contains: query.search.trim(),
                      mode: 'insensitive',
                    },
                  },
                },
                {
                  lastMessageText: {
                    contains: query.search.trim(),
                    mode: 'insensitive',
                  },
                },
              ],
            }
          : {}),
      },
      orderBy: { lastMessageAt: 'desc' },
      include: {
        listing: {
          select: {
            id: true,
            title: true,
            price: true,
            media: {
              take: 1,
              orderBy: { sortOrder: 'asc' },
              select: { publicUrl: true },
            },
          },
        },
        buyer: { select: { id: true, fullName: true, avatarUrl: true } },
        messages: {
          where: { senderUserId: { not: userId }, status: { not: 'read' } },
          select: { id: true },
        },
      },
    });

    const mapped = conversations
      .map((c) => ({
        id: c.id,
        listingId: c.listingId,
        listingTitle: c.listing?.title ?? '',
        listingPrice: Number(c.listing?.price ?? 0),
        listingThumbnailUrl: c.listing?.media?.[0]?.publicUrl ?? null,
        customerUserId: c.buyerUserId,
        customerName: c.buyer?.fullName ?? 'Customer',
        customerAvatarUrl: c.buyer?.avatarUrl ?? null,
        lastMessageText: c.lastMessageText ?? '',
        lastMessageAt: c.lastMessageAt ?? c.createdAt,
        unreadCount: c.messages.length,
      }))
      .filter((c) => (query.unreadOnly === 'true' ? c.unreadCount > 0 : true));

    const start = (page - 1) * limit;
    return {
      items: mapped.slice(start, start + limit),
      meta: {
        total: mapped.length,
        page,
        limit,
        totalPages: Math.ceil(mapped.length / limit),
      },
    };
  }

  /**
   * Lists seller-managed CRM deals scoped strictly to the seller's approved accounts.
   */
  async getDeals(userId: string, query: SellerDealsQueryDto) {
    const accountIds = await this.getAuthorizedSellerAccountIds(userId);
    const { listingCategoryWhere } = await this.resolveDepartmentScope(
      accountIds,
      query.categorySlug ?? query.section,
    );
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const skip = (page - 1) * limit;

    const where: any = {
      sellerAccountId: { in: accountIds },
      ...(query.status ? { status: query.status } : {}),
      ...(query.listingId ? { listingId: query.listingId } : {}),
      ...(listingCategoryWhere ? { listing: listingCategoryWhere } : {}),
      ...(query.search && query.search.trim().length > 0
        ? {
            OR: [
              {
                customerName: {
                  contains: query.search.trim(),
                  mode: 'insensitive',
                },
              },
              {
                customerReference: {
                  contains: query.search.trim(),
                  mode: 'insensitive',
                },
              },
              {
                listing: {
                  title: {
                    contains: query.search.trim(),
                    mode: 'insensitive',
                  },
                },
              },
            ],
          }
        : {}),
    };

    const [total, deals] = await Promise.all([
      this.prisma.sellerDeal.count({ where }),
      this.prisma.sellerDeal.findMany({
        where,
        skip,
        take: limit,
        orderBy: { updatedAt: 'desc' },
        include: {
          listing: {
            select: {
              id: true,
              title: true,
              price: true,
              currency: true,
              media: {
                take: 1,
                orderBy: { sortOrder: 'asc' },
                select: { publicUrl: true },
              },
            },
          },
        },
      }),
    ]);

    return {
      items: deals.map((d) => this.formatDeal(d)),
      meta: {
        total,
        page,
        limit,
        totalPages: Math.ceil(total / limit),
      },
    };
  }

  /**
   * Creates a seller-managed CRM deal record after verifying listing ownership.
   */
  async createDeal(userId: string, dto: CreateSellerDealDto) {
    const accountIds = await this.getAuthorizedSellerAccountIds(userId);

    const listing = await this.prisma.listing.findUnique({
      where: { id: dto.listingId },
      select: {
        id: true,
        accountId: true,
        price: true,
        currency: true,
        deletedAt: true,
      },
    });

    if (!listing || listing.deletedAt) {
      throw new NotFoundException('Listing not found');
    }

    if (!accountIds.includes(listing.accountId)) {
      throw new ForbiddenException(
        'You cannot create a sales record for a listing you do not own',
      );
    }

    const status = dto.status ?? SellerDealStatus.NEW_INQUIRY;
    const created = await this.prisma.sellerDeal.create({
      data: {
        sellerAccountId: listing.accountId,
        createdByUserId: userId,
        listingId: listing.id,
        customerUserId: dto.customerUserId ?? null,
        customerName: dto.customerName.trim(),
        customerReference: dto.customerReference?.trim() || null,
        conversationId: dto.conversationId ?? null,
        initialPrice: listing.price,
        agreedPrice: dto.agreedPrice ?? null,
        currency: listing.currency,
        status,
        sellerReportedOnly: true,
        notes: dto.notes?.trim() || null,
        completedAt: status === SellerDealStatus.COMPLETED ? new Date() : null,
      },
      include: {
        listing: {
          select: {
            id: true,
            title: true,
            price: true,
            currency: true,
            media: {
              take: 1,
              orderBy: { sortOrder: 'asc' },
              select: { publicUrl: true },
            },
          },
        },
      },
    });

    await this.securityAudit?.logEvent({
      action: 'SELLER_CRM_DEAL_CREATED',
      actorType: 'user',
      actorId: userId,
      targetEntity: 'SellerDeal',
      targetId: created.id,
      metadata: {
        listingId: listing.id,
        status: created.status,
        sellerReportedOnly: true,
      },
    });

    return this.formatDeal(created);
  }

  private static readonly ALLOWED_DEAL_TRANSITIONS: Record<
    SellerDealStatus,
    readonly SellerDealStatus[]
  > = {
    [SellerDealStatus.NEW_INQUIRY]: [
      SellerDealStatus.CONTACTED,
      SellerDealStatus.NEGOTIATING,
      SellerDealStatus.AGREED,
      SellerDealStatus.CANCELLED,
    ],
    [SellerDealStatus.CONTACTED]: [
      SellerDealStatus.NEGOTIATING,
      SellerDealStatus.AGREED,
      SellerDealStatus.CANCELLED,
    ],
    [SellerDealStatus.NEGOTIATING]: [
      SellerDealStatus.AGREED,
      SellerDealStatus.COMPLETED,
      SellerDealStatus.CANCELLED,
    ],
    [SellerDealStatus.AGREED]: [
      SellerDealStatus.COMPLETED,
      SellerDealStatus.CANCELLED,
    ],
    [SellerDealStatus.COMPLETED]: [],
    [SellerDealStatus.CANCELLED]: [],
  };

  /**
   * Updates a seller CRM deal record after strict object-level ownership check,
   * state-machine validation, and optimistic status concurrency guard.
   */
  async updateDeal(userId: string, dealId: string, dto: UpdateSellerDealDto) {
    const accountIds = await this.getAuthorizedSellerAccountIds(userId);
    const existing = await this.prisma.sellerDeal.findUnique({
      where: { id: dealId },
    });

    if (!existing) {
      throw new NotFoundException('Sales record not found');
    }

    if (!accountIds.includes(existing.sellerAccountId)) {
      throw new ForbiddenException(
        'You do not have permission to modify this sales record',
      );
    }

    const currentStatus = existing.status as SellerDealStatus;
    const nextStatus = dto.status ?? currentStatus;

    if (dto.status) {
      if (
        currentStatus === SellerDealStatus.COMPLETED &&
        nextStatus === SellerDealStatus.COMPLETED
      ) {
        throw new BadRequestException('Sales record is already completed');
      }
      if (nextStatus !== currentStatus) {
        const allowed =
          SellerCenterService.ALLOWED_DEAL_TRANSITIONS[currentStatus] ?? [];
        if (!allowed.includes(nextStatus)) {
          throw new BadRequestException(
            `Illegal sales record status transition from ${currentStatus} to ${nextStatus}`,
          );
        }
      }
    }

    const completedAt =
      nextStatus === SellerDealStatus.COMPLETED
        ? (existing.completedAt ?? new Date())
        : existing.completedAt;

    const result = await this.prisma.sellerDeal.updateMany({
      where: { id: dealId, status: existing.status },
      data: {
        ...(dto.status ? { status: dto.status, completedAt } : {}),
        ...(dto.agreedPrice !== undefined
          ? { agreedPrice: dto.agreedPrice }
          : {}),
        ...(dto.customerName !== undefined
          ? { customerName: dto.customerName.trim() }
          : {}),
        ...(dto.customerReference !== undefined
          ? { customerReference: dto.customerReference.trim() || null }
          : {}),
        ...(dto.notes !== undefined ? { notes: dto.notes.trim() || null } : {}),
      },
    });

    if (result.count === 0) {
      throw new ConflictException(
        'Sales record was modified concurrently; please refresh and retry',
      );
    }

    const updated = await this.prisma.sellerDeal.findUniqueOrThrow({
      where: { id: dealId },
      include: {
        listing: {
          select: {
            id: true,
            title: true,
            price: true,
            currency: true,
            media: {
              take: 1,
              orderBy: { sortOrder: 'asc' },
              select: { publicUrl: true },
            },
          },
        },
      },
    });

    await this.securityAudit?.logEvent({
      action: 'SELLER_CRM_DEAL_UPDATED',
      actorType: 'user',
      actorId: userId,
      targetEntity: 'SellerDeal',
      targetId: dealId,
      metadata: {
        previousStatus: existing.status,
        newStatus: updated.status,
      },
    });

    return this.formatDeal(updated);
  }

  /**
   * Soft-cancels a seller CRM deal record (prevents hard-deleting commercial records).
   */
  async deleteDeal(userId: string, dealId: string, reason?: string) {
    const accountIds = await this.getAuthorizedSellerAccountIds(userId);
    const existing = await this.prisma.sellerDeal.findUnique({
      where: { id: dealId },
    });

    if (!existing) {
      throw new NotFoundException('Sales record not found');
    }

    if (!accountIds.includes(existing.sellerAccountId)) {
      throw new ForbiddenException(
        'You do not have permission to delete this sales record',
      );
    }

    if (existing.status === SellerDealStatus.COMPLETED) {
      throw new BadRequestException(
        'Completed sales records cannot be deleted or cancelled',
      );
    }

    if (existing.status === SellerDealStatus.CANCELLED) {
      return {
        deleted: true,
        cancelled: true,
        id: dealId,
        status: SellerDealStatus.CANCELLED,
      };
    }

    const cancelReason =
      reason?.trim() || 'Cancelled by seller via Seller Center';
    const cancelNote = existing.notes
      ? `${existing.notes}\n[CANCELLED by ${userId}]: ${cancelReason}`
      : `[CANCELLED by ${userId}]: ${cancelReason}`;

    const result = await this.prisma.sellerDeal.updateMany({
      where: { id: dealId, status: existing.status },
      data: {
        status: SellerDealStatus.CANCELLED,
        notes: cancelNote,
      },
    });

    if (result.count === 0) {
      throw new ConflictException(
        'Sales record was modified concurrently; please refresh and retry',
      );
    }

    await this.securityAudit?.logEvent({
      action: 'SELLER_CRM_DEAL_CANCELLED',
      actorType: 'user',
      actorId: userId,
      targetEntity: 'SellerDeal',
      targetId: dealId,
      metadata: {
        previousStatus: existing.status,
        newStatus: SellerDealStatus.CANCELLED,
        reason: cancelReason,
      },
    });

    return {
      deleted: true,
      cancelled: true,
      id: dealId,
      status: SellerDealStatus.CANCELLED,
    };
  }

  /**
   * Real backend seller analytics (zero synthetic/fake metrics).
   */
  async getAnalytics(userId: string, query: SellerAnalyticsQueryDto) {
    const accountIds = await this.getAuthorizedSellerAccountIds(userId);
    const { listingCategoryWhere } = await this.resolveDepartmentScope(
      accountIds,
      query.categorySlug ?? query.section,
    );
    const range = (query.range || '30d').toLowerCase();
    const now = new Date();
    let since: Date | null = null;
    if (range === '7d') {
      since = new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000);
    } else if (range === '30d') {
      since = new Date(now.getTime() - 30 * 24 * 60 * 60 * 1000);
    } else if (range === '90d') {
      since = new Date(now.getTime() - 90 * 24 * 60 * 60 * 1000);
    }

    const dateWhere = since ? { createdAt: { gte: since } } : {};
    const listingWhere: any = {
      accountId: { in: accountIds },
      deletedAt: null,
      ...(listingCategoryWhere ?? {}),
    };

    const [listings, favoritesCount, conversations, bookingsCount, deals] =
      await Promise.all([
        this.prisma.listing.findMany({
          where: listingWhere,
          select: {
            id: true,
            title: true,
            price: true,
            currency: true,
            publicationStatus: true,
            availabilityStatus: true,
            viewsCount: true,
            contactRevealsCount: true,
            _count: { select: { favorites: true, conversations: true } },
          },
          orderBy: { viewsCount: 'desc' },
        }),
        this.prisma.favorite.count({
          where: {
            listing: listingWhere,
            ...dateWhere,
          },
        }),
        this.prisma.conversation.findMany({
          where: {
            sellerAccountId: { in: accountIds },
            ...(listingCategoryWhere ? { listing: listingCategoryWhere } : {}),
            ...dateWhere,
          },
          select: {
            id: true,
            createdAt: true,
            messages: {
              where: { senderUserId: userId },
              take: 1,
              select: { id: true },
            },
          },
        }),
        this.prisma.booking.count({
          where: {
            providerAccountId: { in: accountIds },
            ...(listingCategoryWhere ? { listing: listingCategoryWhere } : {}),
            ...dateWhere,
          },
        }),
        this.prisma.sellerDeal.findMany({
          where: {
            sellerAccountId: { in: accountIds },
            ...(listingCategoryWhere ? { listing: listingCategoryWhere } : {}),
            ...dateWhere,
          },
          select: { id: true, status: true, createdAt: true },
        }),
      ]);

    const totalAds = listings.length;
    const activeAds = listings.filter(
      (l) =>
        l.publicationStatus === 'published' &&
        l.availabilityStatus === 'available',
    ).length;
    const totalViews = listings.reduce(
      (sum, l) => sum + (l.viewsCount || 0),
      0,
    );
    const totalContacts = listings.reduce(
      (sum, l) => sum + (l.contactRevealsCount || 0),
      0,
    );
    const repliedConversations = conversations.filter(
      (c) => c.messages.length > 0,
    ).length;
    const responseRate =
      conversations.length > 0
        ? Math.round((repliedConversations / conversations.length) * 100)
        : 0;
    const completedDeals = deals.filter(
      (d) => d.status === SellerDealStatus.COMPLETED,
    ).length;

    // Group conversations + deals by day (YYYY-MM-DD) for real chart series
    const dayBuckets = new Map<
      string,
      { date: string; inquiries: number; deals: number }
    >();
    for (const c of conversations) {
      const key = new Date(c.createdAt).toISOString().slice(0, 10);
      const entry = dayBuckets.get(key) ?? {
        date: key,
        inquiries: 0,
        deals: 0,
      };
      entry.inquiries += 1;
      dayBuckets.set(key, entry);
    }
    for (const d of deals) {
      const key = new Date(d.createdAt).toISOString().slice(0, 10);
      const entry = dayBuckets.get(key) ?? {
        date: key,
        inquiries: 0,
        deals: 0,
      };
      entry.deals += 1;
      dayBuckets.set(key, entry);
    }
    const series = Array.from(dayBuckets.values()).sort((a, b) =>
      a.date.localeCompare(b.date),
    );

    return {
      range,
      metrics: {
        totalAds,
        activeAds,
        totalViews,
        totalFavorites: favoritesCount,
        customerInquiries: conversations.length + bookingsCount + totalContacts,
        conversationsCount: conversations.length,
        completedSellerReportedDeals: completedDeals,
        responseRatePercent: responseRate,
      },
      topPerformingAds: listings.slice(0, 5).map((l) => ({
        id: l.id,
        title: l.title,
        price: Number(l.price),
        currency: l.currency,
        viewsCount: l.viewsCount,
        favoritesCount: l._count.favorites,
        inquiriesCount: l._count.conversations + l.contactRevealsCount,
      })),
      dailySeries: series,
    };
  }

  private formatDeal(d: any) {
    return {
      id: d.id,
      sellerAccountId: d.sellerAccountId,
      listingId: d.listingId,
      listingTitle: d.listing?.title ?? '',
      listingThumbnailUrl: d.listing?.media?.[0]?.publicUrl ?? null,
      customerUserId: d.customerUserId ?? null,
      customerName: d.customerName,
      customerReference: d.customerReference ?? null,
      conversationId: d.conversationId ?? null,
      initialPrice: Number(d.initialPrice),
      agreedPrice:
        d.agreedPrice !== null && d.agreedPrice !== undefined
          ? Number(d.agreedPrice)
          : null,
      currency: d.currency,
      status: d.status,
      sellerReportedOnly: Boolean(d.sellerReportedOnly),
      notes: d.notes ?? null,
      completedAt: d.completedAt ?? null,
      createdAt: d.createdAt,
      updatedAt: d.updatedAt,
    };
  }
}
