import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../../../core/database/prisma.service';
import { BusinessContextHelper } from './business-context.helper';

@Injectable()
export class BusinessActivitiesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly ctxHelper: BusinessContextHelper,
  ) {}

  async listActivities(userId: string) {
    const ctx = await this.ctxHelper.resolveContext(userId);
    const activeListingsBySection = await this.countActiveListingsBySection(ctx);

    const items = ctx.membershipsSnapshot.items.map((item) => {
      const slug = item.section.slug;
      return {
        id: item.membership?.id ?? `section_${slug}`,
        section: item.section,
        status: item.status,
        isApproved: item.isApproved,
        activityType: item.membership?.activityType ?? null,
        verificationLevel: item.membership?.verificationLevel ?? null,
        suspensionReason: item.membership?.suspensionReason ?? null,
        rejectionReason: item.latestApplication?.rejectionReason ?? null,
        activeListingsCount: item.isApproved
          ? (activeListingsBySection.get(slug) ?? 0)
          : 0,
        permissions: item.permissions,
        dashboardTools: item.dashboardTools,
        latestApplicationId: item.latestApplication?.id ?? null,
      };
    });

    return {
      items,
      approvedCount: items.filter((i) => i.isApproved).length,
      total: items.length,
    };
  }

  async getActivityDetails(userId: string, activityOrSectionId: string) {
    const list = await this.listActivities(userId);
    const found = list.items.find(
      (i) =>
        i.id === activityOrSectionId ||
        i.section.slug === activityOrSectionId ||
        i.activityType?.id === activityOrSectionId,
    );
    if (!found) {
      throw new NotFoundException(
        `Business activity '${activityOrSectionId}' not found.`,
      );
    }
    return found;
  }

  private async countActiveListingsBySection(
    ctx: Awaited<ReturnType<BusinessContextHelper['resolveContext']>>,
  ): Promise<Map<string, number>> {
    const counts = new Map<string, number>();
    if (ctx.accountIds.length === 0) return counts;

    const listings = await this.prisma.listing.findMany({
      where: {
        accountId: { in: ctx.accountIds },
        deletedAt: null,
        moderationStatus: 'approved',
        publicationStatus: 'published',
      },
      select: {
        category: {
          select: {
            slug: true,
            parent: {
              select: { slug: true, parent: { select: { slug: true } } },
            },
          },
        },
      },
    });

    for (const listing of listings) {
      const sec = this.ctxHelper.resolveSectionSlugFromCategory(listing.category);
      counts.set(sec, (counts.get(sec) ?? 0) + 1);
    }
    return counts;
  }
}
