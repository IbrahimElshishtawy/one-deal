import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';

export interface ListPublicBusinessesQuery {
  q?: string;
  city?: string;
  businessType?: string;
  verifiedOnly?: boolean;
  page?: number;
  limit?: number;
}

export interface ListBusinessProductsQuery {
  condition?: 'new' | 'used';
  minPrice?: number;
  maxPrice?: number;
  sortBy?: 'newest' | 'price_asc' | 'price_desc';
  page?: number;
  limit?: number;
}

export interface AdminListProductsQuery {
  status?: string;
  condition?: 'new' | 'used';
  businessId?: string;
  q?: string;
  page?: number;
  limit?: number;
}

export interface ModerateProductDto {
  action: 'approve' | 'reject' | 'suspend' | 'restore';
  reason?: string;
}

export interface UpdateBusinessStatusDto {
  action: 'verify' | 'unverify' | 'suspend' | 'restore';
  reason?: string;
}

const HOME_LIVING_SECTION_SLUG = 'home-appliances';
const MAX_LIMIT = 50;

@Injectable()
export class HomeLivingMarketplaceService {
  constructor(private readonly prisma: PrismaService) {}

  private normalizePagination(page?: number, limit?: number) {
    const safePage =
      Number.isFinite(page) && (page ?? 0) >= 1 ? Math.floor(page!) : 1;
    const safeLimit =
      Number.isFinite(limit) && (limit ?? 0) >= 1
        ? Math.min(Math.floor(limit!), MAX_LIMIT)
        : 20;
    return { page: safePage, limit: safeLimit, skip: (safePage - 1) * safeLimit };
  }

  private async getHomeLivingCategoryIds(): Promise<string[]> {
    const categories = await this.prisma.category.findMany({
      where: {
        OR: [
          { slug: HOME_LIVING_SECTION_SLUG },
          { slug: { startsWith: 'home-appliances' } },
          { slug: { startsWith: 'electronics' } },
          { slug: { startsWith: 'decor' } },
          { slug: { startsWith: 'furniture' } },
        ],
      },
      select: { id: true },
    });

    return categories.map((c) => c.id);
  }

  /**
   * Public Business Profiles discovery for Home & Living.
   * Uses SellerBusinessProfile.id as the independent Business ID.
   */
  async listPublicBusinesses(query: ListPublicBusinessesQuery = {}) {
    const { page, limit, skip } = this.normalizePagination(query.page, query.limit);

    const where: Prisma.SellerBusinessProfileWhereInput = {
      account: {
        isActive: true,
        ...(query.verifiedOnly ? { verificationStatus: 'approved' } : {}),
        sectionMemberships: {
          some: {
            status: 'active',
            section: { slug: HOME_LIVING_SECTION_SLUG },
          },
        },
      },
      ...(query.city?.trim()
        ? { city: { contains: query.city.trim(), mode: 'insensitive' } }
        : {}),
      ...(query.businessType?.trim()
        ? { businessType: query.businessType.trim() }
        : {}),
      ...(query.q?.trim()
        ? {
            OR: [
              { businessName: { contains: query.q.trim(), mode: 'insensitive' } },
              { description: { contains: query.q.trim(), mode: 'insensitive' } },
            ],
          }
        : {}),
    };

    const [profiles, total] = await Promise.all([
      this.prisma.sellerBusinessProfile.findMany({
        where,
        skip,
        take: limit,
        orderBy: [{ createdAt: 'desc' }],
        select: {
          id: true,
          accountId: true,
          businessName: true,
          businessType: true,
          description: true,
          logoUrl: true,
          coverImageUrl: true,
          city: true,
          district: true,
          workingHours: true,
          account: {
            select: {
              slug: true,
              verificationStatus: true,
              _count: {
                select: {
                  branches: true,
                  listings: {
                    where: {
                      moderationStatus: 'approved',
                      publicationStatus: 'published',
                      isAdminSuspended: false,
                      deletedAt: null,
                    },
                  },
                },
              },
            },
          },
        },
      }),
      this.prisma.sellerBusinessProfile.count({ where }),
    ]);

    return {
      items: profiles.map((p) => ({
        businessId: p.id,
        accountId: p.accountId,
        businessName: p.businessName,
        businessType: p.businessType,
        description: p.description,
        logoUrl: p.logoUrl,
        coverImageUrl: p.coverImageUrl,
        city: p.city,
        district: p.district,
        workingHours: p.workingHours,
        slug: p.account.slug,
        isVerified: p.account.verificationStatus === 'approved',
        branchesCount: p.account._count.branches,
        activeProductsCount: p.account._count.listings,
      })),
      meta: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    };
  }

  /**
   * Public Business Profile detail by businessId (or accountId fallback for backward compatibility).
   */
  async getPublicBusinessProfile(businessIdOrAccountId: string) {
    const profile = await this.prisma.sellerBusinessProfile.findFirst({
      where: {
        OR: [{ id: businessIdOrAccountId }, { accountId: businessIdOrAccountId }],
        account: { isActive: true },
      },
      select: {
        id: true,
        accountId: true,
        businessName: true,
        businessType: true,
        description: true,
        logoUrl: true,
        coverImageUrl: true,
        contactPhone: true,
        city: true,
        district: true,
        address: true,
        workingHours: true,
        socialLinks: true,
        websiteUrl: true,
        account: {
          select: {
            slug: true,
            verificationStatus: true,
            branches: {
              select: {
                id: true,
                name: true,
                address: true,
                phone: true,
                workingHours: true,
                isMain: true,
              },
              orderBy: [{ isMain: 'desc' }, { createdAt: 'asc' }],
            },
            _count: {
              select: {
                listings: {
                  where: {
                    moderationStatus: 'approved',
                    publicationStatus: 'published',
                    isAdminSuspended: false,
                    deletedAt: null,
                  },
                },
              },
            },
          },
        },
      },
    });

    if (!profile) {
      throw new NotFoundException('Home & Living business profile not found');
    }

    const activeBundlesCount = await this.prisma.bundleDefinition.count({
      where: {
        sellerAccountId: profile.accountId,
        sectionSlug: HOME_LIVING_SECTION_SLUG,
        status: 'PUBLISHED',
        deletedAt: null,
      },
    });

    return {
      businessId: profile.id,
      accountId: profile.accountId,
      businessName: profile.businessName,
      businessType: profile.businessType,
      description: profile.description,
      logoUrl: profile.logoUrl,
      coverImageUrl: profile.coverImageUrl,
      contactPhone: profile.contactPhone,
      city: profile.city,
      district: profile.district,
      address: profile.address,
      workingHours: profile.workingHours,
      socialLinks: profile.socialLinks,
      websiteUrl: profile.websiteUrl,
      slug: profile.account.slug,
      isVerified: profile.account.verificationStatus === 'approved',
      branches: profile.account.branches,
      stats: {
        activeProductsCount: profile.account._count.listings,
        activeBundlesCount,
        branchesCount: profile.account.branches.length,
      },
    };
  }

  /**
   * Public paginated products for a specific Business.
   */
  async listBusinessProducts(
    businessIdOrAccountId: string,
    query: ListBusinessProductsQuery = {},
  ) {
    const profile = await this.prisma.sellerBusinessProfile.findFirst({
      where: {
        OR: [{ id: businessIdOrAccountId }, { accountId: businessIdOrAccountId }],
        account: { isActive: true },
      },
      select: { id: true, accountId: true },
    });

    if (!profile) {
      throw new NotFoundException('Home & Living business profile not found');
    }

    const { page, limit, skip } = this.normalizePagination(query.page, query.limit);

    const where: Prisma.ListingWhereInput = {
      accountId: profile.accountId,
      moderationStatus: 'approved',
      publicationStatus: 'published',
      isAdminSuspended: false,
      deletedAt: null,
      ...(query.condition === 'used'
        ? { preOwnedInfo: { isNot: null } }
        : query.condition === 'new'
          ? { preOwnedInfo: { is: null } }
          : {}),
      ...(query.minPrice != null || query.maxPrice != null
        ? {
            price: {
              ...(query.minPrice != null ? { gte: query.minPrice } : {}),
              ...(query.maxPrice != null ? { lte: query.maxPrice } : {}),
            },
          }
        : {}),
    };

    const orderBy: Prisma.ListingOrderByWithRelationInput =
      query.sortBy === 'price_asc'
        ? { price: 'asc' }
        : query.sortBy === 'price_desc'
          ? { price: 'desc' }
          : { createdAt: 'desc' };

    const [items, total] = await Promise.all([
      this.prisma.listing.findMany({
        where,
        skip,
        take: limit,
        orderBy,
        select: {
          id: true,
          title: true,
          price: true,
          currency: true,
          moderationStatus: true,
          publicationStatus: true,
          availabilityStatus: true,
          createdAt: true,
          preOwnedInfo: {
            select: { conditionGrade: true, verificationStatus: true },
          },
          media: {
            take: 1,
            orderBy: { sortOrder: 'asc' },
            select: { publicUrl: true, thumbnailUrl: true },
          },
          category: { select: { id: true, slug: true, nameAr: true, nameEn: true } },
        },
      }),
      this.prisma.listing.count({ where }),
    ]);

    return {
      businessId: profile.id,
      items,
      meta: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    };
  }

  /**
   * Admin: List Home & Living Businesses with status & counts.
   */
  async adminListBusinesses(
    query: { q?: string; page?: number; limit?: number } = {},
  ) {
    const { page, limit, skip } = this.normalizePagination(query.page, query.limit);

    const where: Prisma.SellerBusinessProfileWhereInput = {
      account: {
        sectionMemberships: {
          some: { section: { slug: HOME_LIVING_SECTION_SLUG } },
        },
      },
      ...(query.q?.trim()
        ? {
            OR: [
              { businessName: { contains: query.q.trim(), mode: 'insensitive' } },
              { city: { contains: query.q.trim(), mode: 'insensitive' } },
            ],
          }
        : {}),
    };

    const [profiles, total] = await Promise.all([
      this.prisma.sellerBusinessProfile.findMany({
        where,
        skip,
        take: limit,
        orderBy: { createdAt: 'desc' },
        select: {
          id: true,
          accountId: true,
          businessName: true,
          businessType: true,
          logoUrl: true,
          city: true,
          createdAt: true,
          account: {
            select: {
              slug: true,
              verificationStatus: true,
              isActive: true,
              _count: { select: { branches: true, listings: true } },
            },
          },
        },
      }),
      this.prisma.sellerBusinessProfile.count({ where }),
    ]);

    return {
      items: profiles.map((p) => ({
        businessId: p.id,
        accountId: p.accountId,
        businessName: p.businessName,
        businessType: p.businessType,
        logoUrl: p.logoUrl,
        city: p.city,
        slug: p.account.slug,
        verificationStatus: p.account.verificationStatus,
        isVerified: p.account.verificationStatus === 'approved',
        isActive: p.account.isActive,
        branchesCount: p.account._count.branches,
        listingsCount: p.account._count.listings,
        createdAt: p.createdAt,
      })),
      meta: { page, limit, total, totalPages: Math.ceil(total / limit) },
    };
  }

  /**
   * Admin: Verify, unverify, suspend, or restore a Home & Living Business with immutable AuditLog.
   */
  async adminUpdateBusinessStatus(
    staffId: string,
    businessId: string,
    dto: UpdateBusinessStatusDto,
    requestId?: string,
  ) {
    if (!['verify', 'unverify', 'suspend', 'restore'].includes(dto.action)) {
      throw new BadRequestException('Invalid business status action');
    }

    const profile = await this.prisma.sellerBusinessProfile.findUnique({
      where: { id: businessId },
      include: { account: true },
    });

    if (!profile) {
      throw new NotFoundException('Business profile not found');
    }

    const previousState = {
      verificationStatus: profile.account.verificationStatus,
      isActive: profile.account.isActive,
    };

    const now = new Date();
    const nextData: Prisma.AccountUncheckedUpdateInput =
      dto.action === 'verify'
        ? {
            verificationStatus: 'approved',
            verificationApprovedAt: now,
            verificationReviewedAt: now,
            verificationReviewedByStaffId: staffId,
          }
        : dto.action === 'unverify'
          ? {
              verificationStatus: 'pending',
              verificationReviewedAt: now,
              verificationReviewedByStaffId: staffId,
            }
          : dto.action === 'suspend'
            ? {
                isActive: false,
                verificationSuspendedAt: now,
                verificationSuspensionReason: dto.reason?.trim() || null,
              }
            : {
                isActive: true,
                verificationSuspendedAt: null,
                verificationSuspensionReason: null,
              };

    const updated = await this.prisma.$transaction(async (tx) => {
      const account = await tx.account.update({
        where: { id: profile.accountId },
        data: nextData,
        select: { id: true, verificationStatus: true, isActive: true },
      });

      await tx.auditLog.create({
        data: {
          actorId: staffId,
          actorType: 'staff',
          action: 'HOME_LIVING_BUSINESS_STATUS_UPDATED',
          targetEntity: 'seller_business_profile',
          targetId: profile.id,
          requestId: requestId ?? null,
          oldStatus: previousState.verificationStatus,
          newStatus: account.verificationStatus,
          diffPayload: {
            businessId: profile.id,
            accountId: profile.accountId,
            action: dto.action,
            reason: dto.reason?.trim() || null,
            previousState,
            newState: {
              verificationStatus: account.verificationStatus,
              isActive: account.isActive,
            },
          },
        },
      });

      return account;
    });

    return {
      businessId: profile.id,
      accountId: profile.accountId,
      verificationStatus: updated.verificationStatus,
      isVerified: updated.verificationStatus === 'approved',
      isActive: updated.isActive,
    };
  }

  /**
   * Admin: List Home & Living products for moderation.
   */
  async adminListProducts(query: AdminListProductsQuery = {}) {
    const { page, limit, skip } = this.normalizePagination(query.page, query.limit);
    const categoryIds = await this.getHomeLivingCategoryIds();

    let accountIdFilter: string | undefined;
    if (query.businessId) {
      const profile = await this.prisma.sellerBusinessProfile.findUnique({
        where: { id: query.businessId },
        select: { accountId: true },
      });
      if (!profile) {
        return { items: [], meta: { page, limit, total: 0, totalPages: 0 } };
      }
      accountIdFilter = profile.accountId;
    }

    const where: Prisma.ListingWhereInput = {
      deletedAt: null,
      ...(categoryIds.length > 0 ? { categoryId: { in: categoryIds } } : {}),
      ...(accountIdFilter ? { accountId: accountIdFilter } : {}),
      ...(query.status === 'suspended'
        ? { isAdminSuspended: true }
        : query.status
          ? { moderationStatus: query.status }
          : {}),
      ...(query.condition === 'used'
        ? { preOwnedInfo: { isNot: null } }
        : query.condition === 'new'
          ? { preOwnedInfo: { is: null } }
          : {}),
      ...(query.q?.trim()
        ? { title: { contains: query.q.trim(), mode: 'insensitive' } }
        : {}),
    };

    const [items, total] = await Promise.all([
      this.prisma.listing.findMany({
        where,
        skip,
        take: limit,
        orderBy: { createdAt: 'desc' },
        select: {
          id: true,
          title: true,
          price: true,
          currency: true,
          moderationStatus: true,
          publicationStatus: true,
          isAdminSuspended: true,
          rejectionReason: true,
          createdAt: true,
          preOwnedInfo: { select: { conditionGrade: true } },
          account: {
            select: {
              id: true,
              displayName: true,
              businessProfile: { select: { id: true, businessName: true } },
            },
          },
          category: { select: { id: true, slug: true, nameAr: true, nameEn: true } },
        },
      }),
      this.prisma.listing.count({ where }),
    ]);

    return {
      items: items.map((item) => ({
        id: item.id,
        title: item.title,
        price: item.price,
        currency: item.currency,
        condition: item.preOwnedInfo ? 'used' : 'new',
        moderationStatus: item.moderationStatus,
        publicationStatus: item.publicationStatus,
        isAdminSuspended: item.isAdminSuspended,
        rejectionReason: item.rejectionReason,
        createdAt: item.createdAt,
        businessId: item.account.businessProfile?.id ?? null,
        businessName:
          item.account.businessProfile?.businessName ?? item.account.displayName,
        category: item.category,
      })),
      meta: { page, limit, total, totalPages: Math.ceil(total / limit) },
    };
  }

  /**
   * Admin: Moderate a Home & Living product (approve, reject, suspend, restore).
   * Strictly scoped to Home & Living categories to prevent cross-department moderation.
   */
  async adminModerateProduct(
    staffId: string,
    listingId: string,
    dto: ModerateProductDto,
    requestId?: string,
  ) {
    if (!['approve', 'reject', 'suspend', 'restore'].includes(dto.action)) {
      throw new BadRequestException('Invalid moderation action');
    }
    if (
      (dto.action === 'reject' || dto.action === 'suspend') &&
      !dto.reason?.trim()
    ) {
      throw new BadRequestException(
        'Moderation reason is required for reject/suspend',
      );
    }

    const categoryIds = await this.getHomeLivingCategoryIds();
    const listing = await this.prisma.listing.findFirst({
      where: {
        id: listingId,
        deletedAt: null,
        ...(categoryIds.length > 0 ? { categoryId: { in: categoryIds } } : {}),
      },
      select: {
        id: true,
        moderationStatus: true,
        publicationStatus: true,
        isAdminSuspended: true,
        accountId: true,
        categoryId: true,
      },
    });

    if (!listing) {
      throw new NotFoundException('Home & Living product not found');
    }

    const now = new Date();
    const nextModerationStatus =
      dto.action === 'approve' || dto.action === 'restore'
        ? 'approved'
        : dto.action === 'reject'
          ? 'rejected'
          : listing.moderationStatus;

    const decision =
      dto.action === 'approve' || dto.action === 'restore'
        ? 'APPROVED'
        : dto.action === 'reject'
          ? 'REJECTED'
          : 'SUSPENDED';

    const updated = await this.prisma.$transaction(async (tx) => {
      const saved = await tx.listing.update({
        where: { id: listing.id },
        data: {
          moderationStatus: nextModerationStatus,
          ...(dto.action === 'approve' || dto.action === 'restore'
            ? {
                publicationStatus: 'published',
                isAdminSuspended: false,
                adminSuspensionReason: null,
                adminSuspendedAt: null,
                rejectionReason: null,
              }
            : dto.action === 'reject'
              ? {
                  publicationStatus: 'unpublished',
                  rejectionReason: dto.reason!.trim(),
                }
              : {
                  isAdminSuspended: true,
                  adminSuspensionReason: dto.reason!.trim(),
                  adminSuspendedAt: now,
                }),
        },
        select: {
          id: true,
          moderationStatus: true,
          publicationStatus: true,
          isAdminSuspended: true,
          rejectionReason: true,
        },
      });

      await tx.listingModerationHistory.create({
        data: {
          listingId: listing.id,
          reviewerId: staffId,
          decision,
          previousStatus: listing.moderationStatus,
          newStatus: nextModerationStatus,
          rejectionReason: dto.reason?.trim() || null,
        },
      });

      await tx.auditLog.create({
        data: {
          actorId: staffId,
          actorType: 'staff',
          action: 'HOME_LIVING_PRODUCT_MODERATED',
          targetEntity: 'listing',
          targetId: listing.id,
          requestId: requestId ?? null,
          oldStatus: listing.moderationStatus,
          newStatus: nextModerationStatus,
          diffPayload: {
            action: dto.action,
            previousStatus: listing.moderationStatus,
            newStatus: nextModerationStatus,
            isAdminSuspended: saved.isAdminSuspended,
            reason: dto.reason?.trim() || null,
          },
        },
      });

      return saved;
    });

    return updated;
  }
}
