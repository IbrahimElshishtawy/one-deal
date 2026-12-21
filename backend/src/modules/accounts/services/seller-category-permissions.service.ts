import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../../../core/database/prisma.service';
import {
  ListingKind,
  MarketplaceSection,
  SellerCategoryPermissionStatus,
} from '../../../core/enums/domain.enums';
import { AuthenticatedStaff } from '../../admin-auth/types/authenticated-staff.type';

export interface MarketplaceSectionMetadata {
  slug: MarketplaceSection;
  labelAr: string;
  labelEn: string;
  compatibleListingKinds: ListingKind[];
}

export const DEAL_ONE_MARKETPLACE_SECTIONS: readonly MarketplaceSectionMetadata[] =
  [
    {
      slug: MarketplaceSection.REAL_ESTATE,
      labelAr: 'العقارات والأراضي',
      labelEn: 'Real Estate & Land',
      compatibleListingKinds: [ListingKind.SALE, ListingKind.RENT],
    },
    {
      slug: MarketplaceSection.BUILDING_MATERIALS,
      labelAr: 'مواد البناء والكهرباء',
      labelEn: 'Building Materials & Electricity',
      compatibleListingKinds: [ListingKind.PRODUCT, ListingKind.SALE],
    },
    {
      slug: MarketplaceSection.SERVICES,
      labelAr: 'الخدمات والهندسة',
      labelEn: 'Services & Engineering',
      compatibleListingKinds: [ListingKind.SERVICE],
    },
    {
      slug: MarketplaceSection.HOME_APPLIANCES,
      labelAr: 'الأجهزة المنزلية والديكور',
      labelEn: 'Appliances & Home Decor',
      compatibleListingKinds: [ListingKind.SALE, ListingKind.PRODUCT],
    },
    {
      slug: MarketplaceSection.CARS,
      labelAr: 'السيارات',
      labelEn: 'Cars',
      compatibleListingKinds: [
        ListingKind.SALE,
        ListingKind.RENT,
        ListingKind.SERVICE,
      ],
    },
    {
      slug: MarketplaceSection.FASHION,
      labelAr: 'الأزياء والإكسسوارات',
      labelEn: 'Clothes & Accessories',
      compatibleListingKinds: [ListingKind.SALE, ListingKind.PRODUCT],
    },
  ];

const SECTION_BY_SLUG = new Map<string, MarketplaceSectionMetadata>(
  DEAL_ONE_MARKETPLACE_SECTIONS.map((s) => [s.slug, s]),
);

const SLUG_ALIASES: Record<string, MarketplaceSection> = {
  'real-estate': MarketplaceSection.REAL_ESTATE,
  real_estate: MarketplaceSection.REAL_ESTATE,
  realestate: MarketplaceSection.REAL_ESTATE,
  'building-materials': MarketplaceSection.BUILDING_MATERIALS,
  building_materials: MarketplaceSection.BUILDING_MATERIALS,
  construction: MarketplaceSection.BUILDING_MATERIALS,
  materials: MarketplaceSection.BUILDING_MATERIALS,
  services: MarketplaceSection.SERVICES,
  'home-services': MarketplaceSection.SERVICES,
  home_services: MarketplaceSection.SERVICES,
  engineering: MarketplaceSection.SERVICES,
  'home-appliances': MarketplaceSection.HOME_APPLIANCES,
  home_appliances: MarketplaceSection.HOME_APPLIANCES,
  appliances: MarketplaceSection.HOME_APPLIANCES,
  decor: MarketplaceSection.HOME_APPLIANCES,
  cars: MarketplaceSection.CARS,
  automotive: MarketplaceSection.CARS,
  vehicles: MarketplaceSection.CARS,
  fashion: MarketplaceSection.FASHION,
  clothes: MarketplaceSection.FASHION,
  accessories: MarketplaceSection.FASHION,
};

@Injectable()
export class SellerCategoryPermissionsService {
  constructor(private readonly prisma: PrismaService) {}

  normalizeSectionSlug(raw?: string | null): MarketplaceSection | null {
    if (!raw) return null;
    const cleaned = raw.trim().toLowerCase();
    return SLUG_ALIASES[cleaned] ?? null;
  }

  /**
   * Resolves the canonical root marketplace section for any category or subcategory ID.
   */
  async resolveRootSectionForCategoryId(
    categoryId: string,
  ): Promise<{ rootSection: MarketplaceSection; category: any }> {
    const category = await this.prisma.category.findUnique({
      where: { id: categoryId },
      include: {
        parent: {
          include: {
            parent: true,
          },
        },
        fields: { where: { isActive: true }, orderBy: { sortOrder: 'asc' } },
      },
    });

    if (!category || !category.isActive) {
      throw new BadRequestException(
        'Selected category does not exist or is inactive',
      );
    }

    const candidates = [
      category.parent?.parent?.slug,
      category.parent?.slug,
      category.slug,
    ];
    for (const slug of candidates) {
      const normalized = this.normalizeSectionSlug(slug);
      if (normalized) {
        return { rootSection: normalized, category };
      }
    }

    throw new BadRequestException(
      `Category '${category.slug}' does not belong to a supported Deal One marketplace section`,
    );
  }

  /**
   * Enforces server-side advertisement type <-> category compatibility.
   */
  assertListingKindCompatible(
    listingKind: ListingKind,
    rootSection: MarketplaceSection,
  ): void {
    const meta = SECTION_BY_SLUG.get(rootSection);
    if (!meta) {
      throw new BadRequestException(`Unsupported section: ${rootSection}`);
    }
    if (!meta.compatibleListingKinds.includes(listingKind)) {
      throw new BadRequestException({
        code: 'INCOMPATIBLE_LISTING_KIND',
        message: `Advertisement type '${listingKind}' is not compatible with section '${rootSection}'. Allowed types: [${meta.compatibleListingKinds.join(', ')}]`,
        allowedListingKinds: meta.compatibleListingKinds,
        section: rootSection,
      });
    }
  }

  /**
   * Enforces independent server-side seller category authorization.
   * Seller account approval alone NEVER grants access to all 6 sections.
   */
  async assertSellerCategoryAuthorized(
    accountId: string,
    rootSection: MarketplaceSection,
  ): Promise<void> {
    const permission = await this.prisma.sellerCategoryPermission.findUnique({
      where: {
        uq_seller_account_category: {
          accountId,
          categorySlug: rootSection,
        },
      },
    });

    const currentStatus =
      permission?.status ?? SellerCategoryPermissionStatus.NOT_REQUESTED;

    if (currentStatus !== SellerCategoryPermissionStatus.APPROVED) {
      throw new ForbiddenException({
        code: 'SELLER_CATEGORY_NOT_AUTHORIZED',
        message: `Your seller account is not approved to create advertisements in '${rootSection}' (current permission status: ${currentStatus}).`,
        categorySlug: rootSection,
        permissionStatus: currentStatus,
      });
    }
  }

  /**
   * Returns all 6 Deal One sections with the seller's actual backend-verified
   * category permission status, compatible listing kinds, and approval summary.
   */
  async getMyCategoryPermissions(userId: string) {
    const account = await this.prisma.account.findFirst({
      where: {
        isActive: true,
        deletedAt: null,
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
      orderBy: [{ verificationStatus: 'asc' }, { createdAt: 'asc' }],
    });

    const sellerAccountApproved =
      account !== null && account.verificationStatus === 'approved';

    const rows = account
      ? await this.prisma.sellerCategoryPermission.findMany({
          where: { accountId: account.id },
        })
      : [];

    const bySlug = new Map(rows.map((r) => [r.categorySlug, r]));

    const permissions = DEAL_ONE_MARKETPLACE_SECTIONS.map((section) => {
      const existing = bySlug.get(section.slug);
      const status =
        existing?.status ?? SellerCategoryPermissionStatus.NOT_REQUESTED;
      return {
        categorySlug: section.slug,
        labelAr: section.labelAr,
        labelEn: section.labelEn,
        status,
        isApproved:
          sellerAccountApproved &&
          status === SellerCategoryPermissionStatus.APPROVED,
        compatibleListingKinds: section.compatibleListingKinds,
        requestedAt: existing?.requestedAt ?? null,
        reviewedAt: existing?.reviewedAt ?? null,
        reason: existing?.reason ?? null,
        notes: existing?.notes ?? null,
      };
    });

    const approvedCategories = permissions
      .filter((p) => p.isApproved)
      .map((p) => p.categorySlug);

    return {
      accountId: account?.id ?? null,
      sellerAccountApproved,
      hasApprovedCategories: approvedCategories.length > 0,
      approvedCategories,
      permissions,
    };
  }

  /**
   * Allows a verified seller to request permission for additional categories.
   */
  async requestCategoryPermissions(
    userId: string,
    categories: MarketplaceSection[],
    notes?: string,
  ) {
    const account = await this.prisma.account.findFirst({
      where: {
        isActive: true,
        deletedAt: null,
        verificationStatus: 'approved',
        OR: [
          { ownerUserId: userId },
          {
            members: {
              some: { userId, role: { in: ['owner', 'manager'] } },
            },
          },
        ],
      },
    });

    if (!account) {
      throw new ForbiddenException({
        code: 'SELLER_VERIFICATION_REQUIRED',
        message:
          'An approved seller account is required to request category permissions.',
      });
    }

    const uniqueSlugs = Array.from(new Set(categories));

    await this.prisma.$transaction(async (tx) => {
      for (const slug of uniqueSlugs) {
        const existing = await tx.sellerCategoryPermission.findUnique({
          where: {
            uq_seller_account_category: {
              accountId: account.id,
              categorySlug: slug,
            },
          },
        });

        if (existing?.status === SellerCategoryPermissionStatus.SUSPENDED) {
          throw new ForbiddenException(
            `Category '${slug}' is suspended and must be reinstated by an administrator.`,
          );
        }

        if (
          existing?.status === SellerCategoryPermissionStatus.APPROVED ||
          existing?.status === SellerCategoryPermissionStatus.PENDING
        ) {
          continue;
        }

        const prevStatus =
          existing?.status ?? SellerCategoryPermissionStatus.NOT_REQUESTED;

        const saved = await tx.sellerCategoryPermission.upsert({
          where: {
            uq_seller_account_category: {
              accountId: account.id,
              categorySlug: slug,
            },
          },
          create: {
            accountId: account.id,
            categorySlug: slug,
            status: SellerCategoryPermissionStatus.PENDING,
            requestedAt: new Date(),
            notes: notes?.trim() || null,
          },
          update: {
            status: SellerCategoryPermissionStatus.PENDING,
            requestedAt: new Date(),
            reason: null,
            notes: notes?.trim() || existing?.notes || null,
          },
        });

        await tx.sellerCategoryPermissionHistory.create({
          data: {
            permissionId: saved.id,
            accountId: account.id,
            categorySlug: slug,
            previousStatus: prevStatus,
            newStatus: SellerCategoryPermissionStatus.PENDING,
            actorType: 'user',
            actorUserId: userId,
            notes: notes?.trim() || 'Seller requested category authorization',
          },
        });
      }
    });

    return this.getMyCategoryPermissions(userId);
  }

  /**
   * Syncs requested sections from a SellerApplication into independent
   * SellerCategoryPermission rows (only for the requested sections, never all 6).
   */
  async syncApplicationSections(
    tx: any,
    accountId: string,
    rawSections: unknown,
    targetStatus: SellerCategoryPermissionStatus,
    staffId?: string | null,
    notes?: string,
  ): Promise<void> {
    if (!Array.isArray(rawSections) || rawSections.length === 0) return;

    const slugs = Array.from(
      new Set(
        rawSections
          .map((s) => this.normalizeSectionSlug(String(s)))
          .filter((s): s is MarketplaceSection => s !== null),
      ),
    );

    for (const slug of slugs) {
      const existing = await tx.sellerCategoryPermission.findUnique({
        where: {
          uq_seller_account_category: {
            accountId,
            categorySlug: slug,
          },
        },
      });
      const prevStatus =
        existing?.status ?? SellerCategoryPermissionStatus.NOT_REQUESTED;

      const saved = await tx.sellerCategoryPermission.upsert({
        where: {
          uq_seller_account_category: {
            accountId,
            categorySlug: slug,
          },
        },
        create: {
          accountId,
          categorySlug: slug,
          status: targetStatus,
          requestedAt: new Date(),
          reviewedAt:
            targetStatus === SellerCategoryPermissionStatus.APPROVED
              ? new Date()
              : null,
          reviewedByStaffId: staffId ?? null,
          notes: notes ?? null,
        },
        update: {
          status: targetStatus,
          reviewedAt:
            targetStatus === SellerCategoryPermissionStatus.APPROVED
              ? new Date()
              : existing?.reviewedAt ?? null,
          reviewedByStaffId: staffId ?? existing?.reviewedByStaffId ?? null,
          notes: notes ?? existing?.notes ?? null,
        },
      });

      await tx.sellerCategoryPermissionHistory.create({
        data: {
          permissionId: saved.id,
          accountId,
          categorySlug: slug,
          previousStatus: prevStatus,
          newStatus: targetStatus,
          actorType: staffId ? 'staff' : 'system',
          actorStaffId: staffId ?? null,
          notes: notes ?? 'Synced from seller application decision',
        },
      });
    }
  }

  // =========================================================================
  // ADMIN CATEGORY PERMISSION MANAGEMENT
  // =========================================================================

  async listForAdmin(filters: {
    status?: SellerCategoryPermissionStatus;
    categorySlug?: MarketplaceSection;
    accountId?: string;
  }) {
    const where: any = {};
    if (filters.status) where.status = filters.status;
    if (filters.categorySlug) where.categorySlug = filters.categorySlug;
    if (filters.accountId) where.accountId = filters.accountId;

    const items = await this.prisma.sellerCategoryPermission.findMany({
      where,
      include: {
        account: {
          select: {
            id: true,
            displayName: true,
            accountType: true,
            sellerType: true,
            verificationStatus: true,
            owner: {
              select: { id: true, fullName: true, phone: true },
            },
          },
        },
        reviewedBy: {
          select: { id: true, fullName: true, email: true },
        },
      },
      orderBy: [{ updatedAt: 'desc' }],
    });

    return { items, total: items.length };
  }

  async getAccountHistoryForAdmin(accountId: string) {
    const items = await this.prisma.sellerCategoryPermissionHistory.findMany({
      where: { accountId },
      orderBy: { createdAt: 'desc' },
    });
    return { accountId, items };
  }

  async setCategoryPermissionByAdmin(params: {
    accountId: string;
    categorySlug: string;
    targetStatus:
      | SellerCategoryPermissionStatus.APPROVED
      | SellerCategoryPermissionStatus.REJECTED
      | SellerCategoryPermissionStatus.SUSPENDED;
    staff: AuthenticatedStaff;
    reason?: string;
    notes?: string;
  }) {
    const normalized = this.normalizeSectionSlug(params.categorySlug);
    if (!normalized) {
      throw new BadRequestException(
        `Invalid marketplace section slug: '${params.categorySlug}'`,
      );
    }

    const account = await this.prisma.account.findUnique({
      where: { id: params.accountId },
    });
    if (!account || account.deletedAt) {
      throw new NotFoundException('Seller account not found');
    }

    if (
      (params.targetStatus === SellerCategoryPermissionStatus.REJECTED ||
        params.targetStatus === SellerCategoryPermissionStatus.SUSPENDED) &&
      !params.reason?.trim()
    ) {
      throw new BadRequestException(
        'A reason is required when rejecting or suspending a seller category permission',
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const existing = await tx.sellerCategoryPermission.findUnique({
        where: {
          uq_seller_account_category: {
            accountId: params.accountId,
            categorySlug: normalized,
          },
        },
      });
      const prevStatus =
        existing?.status ?? SellerCategoryPermissionStatus.NOT_REQUESTED;

      const updated = await tx.sellerCategoryPermission.upsert({
        where: {
          uq_seller_account_category: {
            accountId: params.accountId,
            categorySlug: normalized,
          },
        },
        create: {
          accountId: params.accountId,
          categorySlug: normalized,
          status: params.targetStatus,
          requestedAt: new Date(),
          reviewedAt: new Date(),
          reviewedByStaffId: params.staff.staffId ?? null,
          reason: params.reason?.trim() || null,
          notes: params.notes?.trim() || null,
        },
        update: {
          status: params.targetStatus,
          reviewedAt: new Date(),
          reviewedByStaffId: params.staff.staffId ?? null,
          reason:
            params.targetStatus === SellerCategoryPermissionStatus.APPROVED
              ? null
              : params.reason?.trim() || null,
          notes: params.notes?.trim() || null,
        },
      });

      await tx.sellerCategoryPermissionHistory.create({
        data: {
          permissionId: updated.id,
          accountId: params.accountId,
          categorySlug: normalized,
          previousStatus: prevStatus,
          newStatus: params.targetStatus,
          actorType: 'staff',
          actorStaffId: params.staff.staffId ?? null,
          reason: params.reason?.trim() || null,
          notes: params.notes?.trim() || null,
        },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'staff',
          actorId: params.staff.id,
          action: `ADMIN_SELLER_CATEGORY_${params.targetStatus}`,
          targetEntity: 'seller_category_permission',
          targetId: updated.id,
          diffPayload: {
            accountId: params.accountId,
            categorySlug: normalized,
            previousStatus: prevStatus,
            newStatus: params.targetStatus,
            reason: params.reason?.trim() || null,
            notes: params.notes?.trim() || null,
          },
        },
      });

      return updated;
    });
  }

  /**
   * Search seller accounts by phone number (supports 01... and +201... formats) or name,
   * returning each seller's full 6-department permission matrix.
   */
  async searchSellersForAdmin(params: { phone?: string; search?: string }) {
    const rawTerm = (params.phone || params.search || '').trim();
    const digitsOnly = rawTerm.replace(/\D/g, '');
    const normalizedPhoneTail =
      digitsOnly.length >= 9 ? digitsOnly.slice(-10) : digitsOnly;

    const where: any = {
      deletedAt: null,
      ...(rawTerm
        ? {
            OR: [
              { displayName: { contains: rawTerm, mode: 'insensitive' } },
              { owner: { fullName: { contains: rawTerm, mode: 'insensitive' } } },
              { owner: { phone: { contains: rawTerm, mode: 'insensitive' } } },
              ...(normalizedPhoneTail.length >= 6
                ? [{ owner: { phone: { contains: normalizedPhoneTail } } }]
                : []),
            ],
          }
        : {}),
    };

    const accounts = await this.prisma.account.findMany({
      where,
      take: 30,
      orderBy: { updatedAt: 'desc' },
      include: {
        owner: {
          select: {
            id: true,
            fullName: true,
            phone: true,
            sellerStatus: true,
            isActive: true,
            moderationStatus: true,
          },
        },
        categoryPermissions: {
          include: {
            reviewedBy: { select: { id: true, fullName: true, email: true } },
          },
        },
      },
    });

    const items = accounts.map((acc) => {
      const bySlug = new Map(
        acc.categoryPermissions.map((p) => [p.categorySlug, p]),
      );
      const departments = DEAL_ONE_MARKETPLACE_SECTIONS.map((sec) => {
        const perm = bySlug.get(sec.slug);
        return {
          categorySlug: sec.slug,
          labelAr: sec.labelAr,
          labelEn: sec.labelEn,
          status:
            perm?.status ?? SellerCategoryPermissionStatus.NOT_REQUESTED,
          permissionId: perm?.id ?? null,
          reason: perm?.reason ?? null,
          notes: perm?.notes ?? null,
          reviewedAt: perm?.reviewedAt ?? null,
          reviewedBy: perm?.reviewedBy ?? null,
        };
      });

      return {
        accountId: acc.id,
        displayName: acc.displayName,
        accountType: acc.accountType,
        sellerType: acc.sellerType,
        verificationStatus: acc.verificationStatus,
        verificationTier: acc.verificationTier,
        isActive: acc.isActive,
        owner: acc.owner,
        departments,
      };
    });

    return { items, total: items.length };
  }

  /**
   * Returns isolated per-department business metrics for a seller account
   * so Admin can review each department's data independently.
   */
  async getSellerDepartmentsOverviewForAdmin(accountId: string) {
    const account = await this.prisma.account.findUnique({
      where: { id: accountId },
      select: { id: true, displayName: true, ownerUserId: true },
    });
    if (!account) {
      throw new NotFoundException('Seller account not found');
    }

    const departments = await Promise.all(
      DEAL_ONE_MARKETPLACE_SECTIONS.map(async (sec) => {
        const catFilter = {
          category: {
            OR: [
              { slug: sec.slug },
              { parent: { slug: sec.slug } },
              { parent: { parent: { slug: sec.slug } } },
            ],
          },
        };

        const deptListings = await this.prisma.listing.findMany({
          where: { accountId, deletedAt: null, ...catFilter },
          select: { id: true },
        });
        const deptListingIds = deptListings.map((l) => l.id);

        const [
          listingsCount,
          activeListingsCount,
          conversationsCount,
          dealsCount,
          ordersCount,
        ] = await Promise.all([
          Promise.resolve(deptListingIds.length),
          this.prisma.listing.count({
            where: {
              accountId,
              deletedAt: null,
              publicationStatus: 'published',
              availabilityStatus: 'available',
              ...catFilter,
            },
          }),
          this.prisma.conversation.count({
            where: { sellerAccountId: accountId, listing: catFilter },
          }),
          this.prisma.sellerDeal.count({
            where: { sellerAccountId: accountId, listing: catFilter },
          }),
          deptListingIds.length > 0
            ? this.prisma.order.count({
                where: {
                  sellerAccountId: accountId,
                  items: { some: { listingId: { in: deptListingIds } } },
                },
              })
            : Promise.resolve(0),
        ]);

        return {
          categorySlug: sec.slug,
          labelAr: sec.labelAr,
          labelEn: sec.labelEn,
          listingsCount,
          activeListingsCount,
          conversationsCount,
          dealsCount,
          ordersCount,
        };
      }),
    );

    return { accountId, displayName: account.displayName, departments };
  }

  /**
   * Suspends or reactivates a seller account globally with mandatory reason & AuditLog.
   */
  async setSellerAccountSuspensionByAdmin(params: {
    accountId: string;
    suspend: boolean;
    reason: string;
    staff: AuthenticatedStaff;
  }) {
    const account = await this.prisma.account.findUnique({
      where: { id: params.accountId },
      include: { owner: { select: { id: true, sellerStatus: true } } },
    });
    if (!account || account.deletedAt) {
      throw new NotFoundException('Seller account not found');
    }
    if (!params.reason?.trim()) {
      throw new BadRequestException(
        'A reason is required to suspend or reactivate a seller account',
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const updatedAccount = await tx.account.update({
        where: { id: params.accountId },
        data: {
          isActive: !params.suspend,
          verificationStatus: params.suspend ? 'suspended' : 'approved',
          verificationSuspendedAt: params.suspend ? new Date() : null,
          verificationSuspensionReason: params.suspend
            ? params.reason.trim()
            : null,
        },
      });

      await tx.user.update({
        where: { id: account.ownerUserId },
        data: {
          sellerStatus: params.suspend ? 'SUSPENDED' : 'APPROVED',
          sellerSuspendedAt: params.suspend ? new Date() : null,
          sellerSuspensionReason: params.suspend ? params.reason.trim() : null,
        },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'staff',
          actorId: params.staff.id,
          action: params.suspend
            ? 'ADMIN_SELLER_ACCOUNT_SUSPENDED'
            : 'ADMIN_SELLER_ACCOUNT_REACTIVATED',
          targetEntity: 'account',
          targetId: params.accountId,
          diffPayload: {
            accountId: params.accountId,
            ownerUserId: account.ownerUserId,
            previousActive: account.isActive,
            newActive: !params.suspend,
            reason: params.reason.trim(),
          },
        },
      });

      return updatedAccount;
    });
  }
}
