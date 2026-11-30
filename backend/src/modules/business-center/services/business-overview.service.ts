import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../../core/database/prisma.service';
import { BusinessContextHelper } from './business-context.helper';

export interface BusinessQuickAction {
  id: string;
  labelAr: string;
  labelEn: string;
  permission: string;
  sectionSlug?: string;
}

@Injectable()
export class BusinessOverviewService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly ctxHelper: BusinessContextHelper,
  ) {}

  async getOverview(userId: string) {
    const ctx = await this.ctxHelper.resolveContext(userId);
    const { accountIds, approvedSections, membershipsSnapshot, primaryAccount } =
      ctx;

    const approvedItems = membershipsSnapshot.items.filter((i) => i.isApproved);
    const allPermissions = new Set<string>();
    for (const item of approvedItems) {
      for (const perm of item.permissions) {
        allPermissions.add(perm);
      }
    }

    if (accountIds.length === 0 || approvedSections.length === 0) {
      return {
        businessIdentity: primaryAccount
          ? {
              accountId: primaryAccount.id,
              displayName: primaryAccount.displayName,
              logoUrl: primaryAccount.logoUrl,
              accountType: primaryAccount.accountType,
              verificationStatus: primaryAccount.verificationStatus,
            }
          : null,
        approvedActivitiesCount: 0,
        approvedSections: [],
        membershipStatuses: membershipsSnapshot.items.map((i) => ({
          sectionSlug: i.section.slug,
          sectionNameAr: i.section.nameAr,
          sectionNameEn: i.section.nameEn,
          status: i.status,
          isApproved: i.isApproved,
        })),
        stats: {
          activeListings: 0,
          pendingListings: 0,
          newInquiries: 0,
          unreadConversations: 0,
          totalListingViews: 0,
          approvedBusinessActivities: 0,
        },
        quickActions: [
          {
            id: 'manage_activities',
            labelAr: 'تقديم طلب انضمام لقسم',
            labelEn: 'Apply to a Section',
            permission: 'public',
          },
        ],
      };
    }

    const [
      activeListings,
      pendingListings,
      viewsAgg,
      newBookingsCount,
      unreadMessagesConversations,
    ] = await Promise.all([
      this.prisma.listing.count({
        where: {
          accountId: { in: accountIds },
          deletedAt: null,
          moderationStatus: 'approved',
          publicationStatus: 'published',
        },
      }),
      this.prisma.listing.count({
        where: {
          accountId: { in: accountIds },
          deletedAt: null,
          moderationStatus: 'pending',
        },
      }),
      this.prisma.listing.aggregate({
        where: { accountId: { in: accountIds }, deletedAt: null },
        _sum: { viewsCount: true },
      }),
      this.prisma.booking.count({
        where: {
          providerAccountId: { in: accountIds },
          status: 'PENDING',
        },
      }),
      this.prisma.conversation.count({
        where: {
          sellerAccountId: { in: accountIds },
          status: 'open',
          messages: {
            some: {
              senderUserId: { not: userId },
              readAt: null,
            },
          },
        },
      }),
    ]);

    const quickActions = this.buildPermittedQuickActions(
      approvedItems,
      allPermissions,
    );

    return {
      businessIdentity: primaryAccount
        ? {
            accountId: primaryAccount.id,
            displayName: primaryAccount.displayName,
            logoUrl: primaryAccount.logoUrl,
            accountType: primaryAccount.accountType,
            verificationStatus: primaryAccount.verificationStatus,
          }
        : null,
      approvedActivitiesCount: approvedItems.length,
      approvedSections,
      membershipStatuses: membershipsSnapshot.items.map((i) => ({
        sectionSlug: i.section.slug,
        sectionNameAr: i.section.nameAr,
        sectionNameEn: i.section.nameEn,
        status: i.status,
        isApproved: i.isApproved,
      })),
      stats: {
        activeListings,
        pendingListings,
        newInquiries: newBookingsCount,
        unreadConversations: unreadMessagesConversations,
        totalListingViews: viewsAgg._sum.viewsCount ?? 0,
        approvedBusinessActivities: approvedItems.length,
      },
      quickActions,
    };
  }

  private buildPermittedQuickActions(
    approvedItems: Array<{
      section: { slug: string };
      permissions: string[];
    }>,
    allPermissions: Set<string>,
  ): BusinessQuickAction[] {
    const actions: BusinessQuickAction[] = [];
    const primarySection = approvedItems[0]?.section.slug;

    if (allPermissions.has('listing.create') && primarySection) {
      actions.push({
        id: 'add_listing',
        labelAr: 'إضافة إعلان',
        labelEn: 'Add Listing',
        permission: 'listing.create',
        sectionSlug: primarySection,
      });
    }

    if (allPermissions.has('product.create')) {
      const productSection = approvedItems.find((i) =>
        i.permissions.includes('product.create'),
      )?.section.slug;
      actions.push({
        id: 'add_product',
        labelAr: 'إضافة منتج',
        labelEn: 'Add Product',
        permission: 'product.create',
        sectionSlug: productSection,
      });
    }

    if (allPermissions.has('service.create')) {
      const serviceSection = approvedItems.find((i) =>
        i.permissions.includes('service.create'),
      )?.section.slug;
      actions.push({
        id: 'add_service',
        labelAr: 'إضافة خدمة',
        labelEn: 'Add Service',
        permission: 'service.create',
        sectionSlug: serviceSection,
      });
    }

    if (
      allPermissions.has('listing.update_own') ||
      allPermissions.has('product.manage_own') ||
      allPermissions.has('service.manage_own')
    ) {
      actions.push({
        id: 'manage_listings',
        labelAr: 'إدارة الإعلانات',
        labelEn: 'Manage Listings',
        permission: 'listing.update_own',
        sectionSlug: primarySection,
      });
    }

    if (allPermissions.has('inquiry.manage_own')) {
      actions.push({
        id: 'view_inquiries',
        labelAr: 'استفسارات العملاء',
        labelEn: 'Customer Inquiries',
        permission: 'inquiry.manage_own',
      });
    }

    actions.push({
      id: 'manage_activities',
      labelAr: 'إدارة الأنشطة',
      labelEn: 'Manage Activities',
      permission: 'public',
    });

    if (allPermissions.has('analytics.view')) {
      actions.push({
        id: 'view_analytics',
        labelAr: 'عرض الإحصائيات',
        labelEn: 'View Analytics',
        permission: 'analytics.view',
      });
    }

    return actions;
  }
}
