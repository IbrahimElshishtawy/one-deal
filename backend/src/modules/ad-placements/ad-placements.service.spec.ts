import { AdPlacementMode, PromotionalAdStatus } from '@prisma/client';
import { AdPlacementsService } from './ad-placements.service';

describe('AdPlacementsService', () => {
  let service: AdPlacementsService;
  let prisma: any;
  let audit: any;

  beforeEach(() => {
    prisma = {
      adPlacement: {
        count: jest.fn().mockResolvedValue(1),
        findUnique: jest.fn(),
        findMany: jest.fn().mockResolvedValue([]),
        upsert: jest.fn(),
      },
      promotionalAd: {
        findMany: jest.fn().mockResolvedValue([]),
        findUnique: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
      },
      adRankingRule: {
        upsert: jest.fn().mockResolvedValue({}),
        findUnique: jest.fn().mockResolvedValue({
          pinnedWeight: 100,
          featuredWeight: 60,
          recencyWeight: 40,
          priorityWeight: 30,
        }),
        update: jest.fn(),
      },
      listing: {
        findMany: jest.fn().mockResolvedValue([]),
        findUnique: jest.fn(),
        update: jest.fn(),
      },
    };
    audit = { logEvent: jest.fn().mockResolvedValue(undefined) };
    service = new AdPlacementsService(prisma, audit);
  });

  it('strictly filters organic listings to approved & published and ranks pinned/featured higher', async () => {
    prisma.adPlacement.findUnique.mockResolvedValue({
      id: 'pl-1',
      slotKey: 'home_feed_inline',
      nameAr: 'بين المنتجات',
      nameEn: 'Inline Feed',
      isActive: true,
      mode: AdPlacementMode.MIXED,
      allowOrganic: true,
      allowPromoted: true,
      allowedCategories: [],
      maxItems: 5,
      targetAudience: 'all',
      startsAt: null,
      endsAt: null,
    });

    const now = new Date();
    prisma.listing.findMany.mockResolvedValue([
      { id: 'regular', title: 'Regular', isPinned: false, priorityScore: 0, promotedUntil: null, createdAt: now },
      { id: 'pinned', title: 'Pinned', isPinned: true, priorityScore: 10, promotedUntil: null, createdAt: now },
    ]);

    const result = await service.resolveSlot('home_feed_inline');

    expect(prisma.listing.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          moderationStatus: 'approved',
          publicationStatus: 'published',
        }),
      }),
    );
    expect(result.organicListings[0].id).toBe('pinned');
  });

  it('excludes promotional ads that reached maxImpressions', async () => {
    prisma.adPlacement.findUnique.mockResolvedValue({
      id: 'pl-top',
      slotKey: 'home_top',
      nameAr: 'أعلى الرئيسية',
      nameEn: 'Home Top',
      isActive: true,
      mode: AdPlacementMode.PROMOTED,
      allowOrganic: false,
      allowPromoted: true,
      allowedCategories: [],
      maxItems: 5,
      targetAudience: 'all',
      startsAt: null,
      endsAt: null,
    });

    prisma.promotionalAd.findMany.mockResolvedValue([
      { id: 'ad-capped', status: PromotionalAdStatus.ACTIVE, targetAudience: 'all', maxImpressions: 100, impressionsCount: 100 },
      { id: 'ad-live', status: PromotionalAdStatus.ACTIVE, targetAudience: 'all', maxImpressions: 100, impressionsCount: 40 },
    ]);

    const result = await service.resolveSlot('home_top');
    expect(result.promotionalAds).toHaveLength(1);
    expect(result.promotionalAds[0].id).toBe('ad-live');
  });
});
