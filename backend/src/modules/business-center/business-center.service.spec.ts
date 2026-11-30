import { ForbiddenException } from '@nestjs/common';
import { BusinessContextHelper } from './services/business-context.helper';
import { BusinessOverviewService } from './services/business-overview.service';
import { BusinessListingsService } from './services/business-listings.service';
import { BusinessInquiriesService } from './services/business-inquiries.service';
import { BusinessAnalyticsService } from './services/business-analytics.service';

describe('BusinessCenter Modular Services', () => {
  function createMocks(approvedSections: string[], permissionsBySection: Record<string, string[]> = {}) {
    const membershipsService: any = {
      normalizeSectionSlug: (s: string) => s.trim().toLowerCase(),
      getMySectionMemberships: jest.fn().mockResolvedValue({
        approvedSections,
        items: [
          {
            section: { id: 's-re', slug: 'real-estate', nameAr: 'العقارات', nameEn: 'Real Estate', joinCtaAr: 'انضم', joinCtaEn: 'Join', onboardingEnabled: true },
            status: approvedSections.includes('real-estate') ? 'APPROVED' : 'NOT_APPLIED',
            isApproved: approvedSections.includes('real-estate'),
            permissions: permissionsBySection['real-estate'] ?? [],
            dashboardTools: [],
            membership: null,
            latestApplication: null,
          },
          {
            section: { id: 's-bm', slug: 'building-materials', nameAr: 'مواد البناء', nameEn: 'Building Materials', joinCtaAr: 'انضم', joinCtaEn: 'Join', onboardingEnabled: true },
            status: approvedSections.includes('building-materials') ? 'APPROVED' : 'NOT_APPLIED',
            isApproved: approvedSections.includes('building-materials'),
            permissions: permissionsBySection['building-materials'] ?? [],
            dashboardTools: [],
            membership: null,
            latestApplication: null,
          },
        ],
      }),
    };

    const prisma: any = {
      account: {
        findMany: jest.fn().mockResolvedValue(
          approvedSections.length > 0
            ? [{ id: 'acc-1', displayName: 'Ibrahim Estates', logoUrl: null, accountType: 'office', verificationStatus: 'approved' }]
            : [],
        ),
      },
      accountMember: { findMany: jest.fn().mockResolvedValue([]) },
      listing: {
        count: jest.fn().mockResolvedValue(0),
        aggregate: jest.fn().mockResolvedValue({ _sum: { viewsCount: 0 } }),
        findMany: jest.fn().mockResolvedValue([]),
      },
      booking: {
        count: jest.fn().mockResolvedValue(0),
        findMany: jest.fn().mockResolvedValue([]),
      },
      conversation: {
        count: jest.fn().mockResolvedValue(0),
        findMany: jest.fn().mockResolvedValue([]),
      },
    };

    const ctxHelper = new BusinessContextHelper(prisma, membershipsService);
    return { prisma, membershipsService, ctxHelper };
  }

  it('returns zero stats and only apply action for user with no memberships', async () => {
    const { prisma, ctxHelper } = createMocks([]);
    const overviewService = new BusinessOverviewService(prisma, ctxHelper);

    const overview = await overviewService.getOverview('user-new');
    expect(overview.approvedActivitiesCount).toBe(0);
    expect(overview.stats.activeListings).toBe(0);
    expect(overview.quickActions.map((a) => a.id)).toEqual(['manage_activities']);
  });

  it('returns permission-scoped quick actions: Real Estate user does NOT see Add Product', async () => {
    const { prisma, ctxHelper } = createMocks(['real-estate'], {
      'real-estate': ['listing.create', 'listing.update_own', 'analytics.view'],
    });
    prisma.listing.count.mockResolvedValueOnce(5).mockResolvedValueOnce(2);
    prisma.listing.aggregate.mockResolvedValueOnce({ _sum: { viewsCount: 340 } });
    prisma.booking.count.mockResolvedValueOnce(3);
    prisma.conversation.count.mockResolvedValueOnce(1);

    const overviewService = new BusinessOverviewService(prisma, ctxHelper);
    const overview = await overviewService.getOverview('user-re');

    expect(overview.stats.activeListings).toBe(5);
    expect(overview.stats.pendingListings).toBe(2);
    expect(overview.stats.totalListingViews).toBe(340);
    expect(overview.stats.newInquiries).toBe(3);
    expect(overview.stats.unreadConversations).toBe(1);

    const actionIds = overview.quickActions.map((a) => a.id);
    expect(actionIds).toContain('add_listing');
    expect(actionIds).not.toContain('add_product');
    expect(actionIds).not.toContain('add_service');
  });

  it('enforces cross-section isolation on listings, inquiries, and analytics', async () => {
    const { prisma, ctxHelper } = createMocks(['real-estate'], {
      'real-estate': ['listing.create'],
    });
    const listingsService = new BusinessListingsService(prisma, ctxHelper);
    const inquiriesService = new BusinessInquiriesService(prisma, ctxHelper);
    const analyticsService = new BusinessAnalyticsService(prisma, ctxHelper);

    await expect(
      listingsService.getListings('user-re', { sectionSlug: 'building-materials' }),
    ).rejects.toThrow(ForbiddenException);

    await expect(
      inquiriesService.getInquiries('user-re', { sectionSlug: 'building-materials' }),
    ).rejects.toThrow(ForbiddenException);

    await expect(
      analyticsService.getAnalytics('user-re', { sectionSlug: 'building-materials' }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('aggregates listings summary counts and filters by status and pagination', async () => {
    const { prisma, ctxHelper } = createMocks(['real-estate']);
    prisma.listing.findMany.mockResolvedValue([
      {
        id: 'l-1',
        title: 'Villa 1',
        price: 5000000,
        currency: 'EGP',
        listingKind: 'sale',
        moderationStatus: 'approved',
        publicationStatus: 'published',
        availabilityStatus: 'available',
        viewsCount: 120,
        updatedAt: new Date(),
        category: { id: 'c1', slug: 'real-estate', nameAr: 'عقارات', nameEn: 'Real Estate', parent: null },
        media: [],
      },
      {
        id: 'l-2',
        title: 'Apt Pending',
        price: 1200000,
        currency: 'EGP',
        listingKind: 'sale',
        moderationStatus: 'pending',
        publicationStatus: 'unpublished',
        availabilityStatus: 'available',
        viewsCount: 0,
        updatedAt: new Date(),
        category: { id: 'c1', slug: 'real-estate', nameAr: 'عقارات', nameEn: 'Real Estate', parent: null },
        media: [],
      },
    ]);

    const listingsService = new BusinessListingsService(prisma, ctxHelper);
    const result = await listingsService.getListings('user-re', {
      status: 'active',
      page: 1,
      limit: 10,
    });

    expect(result.summary.total).toBe(2);
    expect(result.summary.active).toBe(1);
    expect(result.summary.pending).toBe(1);
    expect(result.items).toHaveLength(1);
    expect(result.items[0].id).toBe('l-1');
  });

  it('computes real analytics conversion rate and top viewed listings', async () => {
    const { prisma, ctxHelper } = createMocks(['real-estate']);
    prisma.listing.findMany.mockResolvedValue([
      {
        id: 'l-1',
        title: 'Top Villa',
        viewsCount: 200,
        contactRevealsCount: 25,
        category: { slug: 'real-estate', parent: null },
        _count: { favorites: 12, conversations: 8, bookings: 2 },
      },
    ]);

    const analyticsService = new BusinessAnalyticsService(prisma, ctxHelper);
    const res = await analyticsService.getAnalytics('user-re', { dateRange: '30d' });

    expect(res.totalViews).toBe(200);
    expect(res.totalContactClicks).toBe(25);
    expect(res.totalInquiries).toBe(10);
    expect(res.inquiryConversionRate).toBe(5);
    expect(res.topViewedListings[0].title).toBe('Top Villa');
  });
});
