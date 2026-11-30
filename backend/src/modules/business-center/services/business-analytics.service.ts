import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../../core/database/prisma.service';
import { BusinessAnalyticsQueryDto } from '../dto/business-center.dto';
import { BusinessContextHelper } from './business-context.helper';

@Injectable()
export class BusinessAnalyticsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly ctxHelper: BusinessContextHelper,
  ) {}

  async getAnalytics(userId: string, query: BusinessAnalyticsQueryDto) {
    const ctx = await this.ctxHelper.resolveContext(userId);
    const filteredSection = this.ctxHelper.assertSectionAccessible(
      ctx,
      query.sectionSlug,
    );

    const dateRange = query.dateRange ?? '30d';
    const since = this.resolveSinceDate(dateRange);

    if (ctx.accountIds.length === 0 || ctx.approvedSections.length === 0) {
      return {
        dateRange,
        sectionSlug: filteredSection ?? null,
        totalViews: 0,
        totalContactClicks: 0,
        totalFavorites: 0,
        totalInquiries: 0,
        inquiryConversionRate: 0,
        topViewedListings: [],
      };
    }

    const listings = await this.prisma.listing.findMany({
      where: {
        accountId: { in: ctx.accountIds },
        deletedAt: null,
        ...(since ? { updatedAt: { gte: since } } : {}),
      },
      include: {
        category: {
          select: {
            slug: true,
            parent: {
              select: { slug: true, parent: { select: { slug: true } } },
            },
          },
        },
        _count: { select: { favorites: true, conversations: true, bookings: true } },
      },
      orderBy: { viewsCount: 'desc' },
    });

    const authorized = listings
      .map((l) => ({
        listing: l,
        sectionSlug: this.ctxHelper.resolveSectionSlugFromCategory(l.category),
      }))
      .filter(({ sectionSlug }) => {
        if (!ctx.approvedSections.includes(sectionSlug)) return false;
        if (filteredSection && sectionSlug !== filteredSection) return false;
        return true;
      });

    let totalViews = 0;
    let totalContactClicks = 0;
    let totalFavorites = 0;
    let totalInquiries = 0;

    for (const { listing } of authorized) {
      totalViews += listing.viewsCount;
      totalContactClicks += listing.contactRevealsCount;
      totalFavorites += listing._count.favorites;
      totalInquiries += listing._count.conversations + listing._count.bookings;
    }

    const inquiryConversionRate =
      totalViews > 0
        ? Number(((totalInquiries / totalViews) * 100).toFixed(2))
        : 0;

    const topViewedListings = authorized.slice(0, 5).map(({ listing, sectionSlug }) => ({
      id: listing.id,
      title: listing.title,
      sectionSlug,
      viewsCount: listing.viewsCount,
      contactClicks: listing.contactRevealsCount,
      favoritesCount: listing._count.favorites,
    }));

    return {
      dateRange,
      sectionSlug: filteredSection ?? null,
      totalViews,
      totalContactClicks,
      totalFavorites,
      totalInquiries,
      inquiryConversionRate,
      topViewedListings,
    };
  }

  private resolveSinceDate(range: string): Date | null {
    const now = Date.now();
    switch (range) {
      case '7d':
        return new Date(now - 7 * 24 * 60 * 60 * 1000);
      case '30d':
        return new Date(now - 30 * 24 * 60 * 60 * 1000);
      case '90d':
        return new Date(now - 90 * 24 * 60 * 60 * 1000);
      default:
        return null;
    }
  }
}
