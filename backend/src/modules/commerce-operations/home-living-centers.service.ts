import {
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';

@Injectable()
export class HomeLivingCentersService {
  constructor(private readonly prisma: PrismaService) {}

  /**
   * Phase 7: Real Buyer Center summary for Home & Living (zero dummy stats).
   */
  async getBuyerCenterSummary(userId: string) {
    const [
      activePlansCount,
      financingRequestsCount,
      upcomingAppointmentsCount,
      conversationsCount,
    ] = await Promise.all([
      this.prisma.homeSetupPlan.count({
        where: { userId, status: 'ACTIVE', deletedAt: null },
      }),
      this.prisma.financingRequest.count({
        where: { userId, status: { notIn: ['CANCELLED', 'REJECTED'] } },
      }),
      this.prisma.showroomAppointment.count({
        where: {
          buyerUserId: userId,
          status: { in: ['REQUESTED', 'CONFIRMED'] },
          scheduledAt: { gte: new Date() },
        },
      }),
      this.prisma.conversation.count({
        where: { buyerUserId: userId, businessId: { not: null } },
      }),
    ]);

    return {
      activePlansCount,
      financingRequestsCount,
      upcomingAppointmentsCount,
      conversationsCount,
    };
  }

  /**
   * Phase 7: Real Seller Center summary scoped strictly to an owned Business ID.
   */
  async getSellerBusinessSummary(userId: string, businessId: string) {
    const business = await this.prisma.sellerBusinessProfile.findUnique({
      where: { id: businessId },
      include: { account: { select: { id: true, ownerUserId: true } } },
    });
    if (!business) {
      throw new NotFoundException('Business profile not found');
    }
    if (business.account.ownerUserId !== userId) {
      throw new ForbiddenException(
        'You do not have permission to view analytics for this business',
      );
    }

    const [
      activeProductsCount,
      pendingProductsCount,
      publishedBundlesCount,
      publishedReelsCount,
      upcomingAppointmentsCount,
      conversationsCount,
    ] = await Promise.all([
      this.prisma.listing.count({
        where: {
          accountId: business.accountId,
          moderationStatus: 'approved',
          publicationStatus: 'published',
          isAdminSuspended: false,
          deletedAt: null,
        },
      }),
      this.prisma.listing.count({
        where: {
          accountId: business.accountId,
          moderationStatus: 'pending',
          deletedAt: null,
        },
      }),
      this.prisma.bundleDefinition.count({
        where: {
          sellerAccountId: business.accountId,
          status: 'PUBLISHED',
          deletedAt: null,
        },
      }),
      this.prisma.productReel.count({
        where: {
          businessId: business.id,
          status: 'PUBLISHED',
          deletedAt: null,
        },
      }),
      this.prisma.showroomAppointment.count({
        where: {
          businessId: business.id,
          status: { in: ['REQUESTED', 'CONFIRMED'] },
          scheduledAt: { gte: new Date() },
        },
      }),
      this.prisma.conversation.count({
        where: { businessId: business.id },
      }),
    ]);

    return {
      businessId: business.id,
      businessName: business.businessName,
      activeProductsCount,
      pendingProductsCount,
      publishedBundlesCount,
      publishedReelsCount,
      upcomingAppointmentsCount,
      conversationsCount,
    };
  }

  /**
   * Phase 8: Admin Control Center live ecosystem overview (no PII exposed).
   */
  async getAdminEcosystemOverview() {
    const [
      totalBusinesses,
      totalBundles,
      totalShoppingPlans,
      totalFinancingRequests,
      totalReels,
      pendingReels,
      totalAppointments,
    ] = await Promise.all([
      this.prisma.sellerBusinessProfile.count({
        where: {
          account: {
            sectionMemberships: {
              some: { section: { slug: 'home-appliances' } },
            },
          },
        },
      }),
      this.prisma.bundleDefinition.count({
        where: { sectionSlug: 'home-appliances', deletedAt: null },
      }),
      this.prisma.homeSetupPlan.count({ where: { deletedAt: null } }),
      this.prisma.financingRequest.count(),
      this.prisma.productReel.count({ where: { deletedAt: null } }),
      this.prisma.productReel.count({
        where: { status: 'PENDING_REVIEW', deletedAt: null },
      }),
      this.prisma.showroomAppointment.count(),
    ]);

    return {
      totalBusinesses,
      totalBundles,
      totalShoppingPlans,
      totalFinancingRequests,
      totalReels,
      pendingReels,
      totalAppointments,
    };
  }
}
