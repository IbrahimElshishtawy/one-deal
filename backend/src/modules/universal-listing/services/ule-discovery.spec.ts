import { BadRequestException } from '@nestjs/common';
import { UleDiscoveryService } from './ule-discovery.service';

describe('UleDiscoveryService — Phase 8 Search & Recommendations Suite', () => {
  const makeMocks = () => {
    const cache = new Map<string, any>();
    const redis: any = {
      getOrSet: jest.fn(async (key: string, _ttl: number, fn: () => Promise<any>) => {
        if (cache.has(key)) return cache.get(key);
        const val = await fn();
        cache.set(key, val);
        return val;
      }),
    };

    const prisma: any = {
      uleAttributeDefinition: {
        findMany: jest.fn().mockImplementation(async ({ where }: any) => {
          const slugs: string[] = where?.sectionSlug?.in ?? [];
          if (slugs.includes('cars')) {
            return [{ id: 'a1', key: 'mileage', labelAr: 'المسافة', labelEn: 'Mileage', dataType: 'NUMBER', unit: 'km', allowedValuesJson: [], sortOrder: 1 }];
          }
          return [];
        }),
        count: jest.fn().mockResolvedValue(12),
      },
      listing: {
        findMany: jest.fn().mockResolvedValue([
          {
            id: 'l-1',
            title: 'Toyota Corolla',
            price: 900000,
            currency: 'EGP',
            listingKind: 'sale',
            governorateName: 'Cairo',
            cityName: 'Maadi',
            viewsCount: 50,
            isPinned: false,
            category: { id: 'c-1', slug: 'cars', nameAr: 'السيارات', nameEn: 'Cars' },
            media: [],
          },
        ]),
        count: jest.fn().mockResolvedValue(1),
      },
      userRecentlyViewed: {
        findMany: jest.fn().mockResolvedValue([]),
      },
      listingViewEvent: {
        count: jest.fn().mockResolvedValue(500),
      },
    };

    const service = new UleDiscoveryService(prisma, redis);
    return { prisma, redis, cache, service };
  };

  it('rejects cross-section or non-filterable attribute filters (prevents filter injection)', async () => {
    const { service } = makeMocks();

    await expect(
      service.searchListings({
        sectionSlug: 'cars',
        attributesJson: JSON.stringify({ bedrooms: 3 }),
      }),
    ).rejects.toThrow(BadRequestException);

    await expect(
      service.searchListings({
        sectionSlug: 'cars',
        attributesJson: '{invalid-json',
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('enforces bounded pagination (limit <= 50), live visibility, and section-isolated cache keys', async () => {
    const { service, prisma, cache } = makeMocks();

    const res = await service.searchListings({
      sectionSlug: 'cars',
      q: 'Toyota',
      attributesJson: JSON.stringify({ mileage: 25000 }),
      page: 1,
      limit: 500, // attempt abuse
    });

    expect(res.pagination.limit).toBe(50);
    expect(res.items).toHaveLength(1);
    const whereArg = prisma.listing.findMany.mock.calls[0][0].where;
    expect(whereArg.moderationStatus).toBe('approved');
    expect(whereArg.publicationStatus).toBe('published');
    expect(whereArg.isAdminSuspended).toBe(false);
    expect(whereArg.deletedAt).toBeNull();

    const keys = Array.from(cache.keys());
    expect(keys.some((k) => k.startsWith('ule:search:v1:cars:'))).toBe(true);
  });

  it('provides deterministic non-personalized fallback when guest requests recently_viewed', async () => {
    const { service } = makeMocks();

    const reco = await service.getRecommendations(
      { sectionSlug: 'cars', mode: 'recently_viewed', limit: 10 },
      null,
    );

    expect(reco.personalized).toBe(false);
    expect(reco.mode).toBe('trending_fallback');
    expect(reco.items).toHaveLength(1);
  });

  it('returns real discovery analytics counts from PostgreSQL', async () => {
    const { service } = makeMocks();
    const analytics = await service.getDiscoveryAnalytics();
    expect(analytics.totalLiveListings).toBe(1);
    expect(analytics.totalFilterableAttributes).toBe(12);
    expect(analytics.totalListingViewEvents).toBe(500);
  });
});
