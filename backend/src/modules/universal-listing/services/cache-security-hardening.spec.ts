import { NotFoundException } from '@nestjs/common';
import { ListingsCacheService } from '../../listings/services/listings-cache.service';
import { UleActionPolicyEvaluatorService } from './action-policy-evaluator.service';
import { UleAttributeValidatorService } from './attribute-validator.service';
import { UleSectionRegistryService } from './section-registry.service';
import { UniversalListingDetailsService } from './universal-listing-details.service';

describe('ULE Phase 2.1 — Cache Invalidation & Security Hardening', () => {
  const listingId = '22222222-2222-2222-2222-222222222222';

  const buildHarness = () => {
    const store = new Map<string, any>();
    let failRedis = false;

    const redis: any = {
      get: jest.fn(async (key: string) => {
        if (failRedis) throw new Error('Redis ECONNREFUSED');
        return store.get(key) ?? null;
      }),
      set: jest.fn(async (key: string, val: any) => {
        if (failRedis) throw new Error('Redis ECONNREFUSED');
        store.set(key, val);
      }),
      del: jest.fn(async (key: string) => {
        if (failRedis) throw new Error('Redis ECONNREFUSED');
        store.delete(key);
      }),
      incr: jest.fn(async (key: string) => {
        const next = (store.get(key) ?? 0) + 1;
        store.set(key, next);
        return next;
      }),
      getOrSet: jest.fn(async (key: string, _ttl: number, fn: () => Promise<any>) => {
        if (failRedis) return fn();
        if (store.has(key)) return store.get(key);
        const val = await fn();
        store.set(key, val);
        return val;
      }),
    };

    const dbRow: any = {
      id: listingId,
      accountId: 'acc-owner',
      categoryId: 'cat-1',
      title: 'Original Title',
      description: 'Original Description',
      price: 100000,
      currency: 'EGP',
      listingKind: 'sale',
      moderationStatus: 'approved',
      publicationStatus: 'published',
      availabilityStatus: 'available',
      availableQuantity: 3,
      isAdminSuspended: false,
      country: 'Egypt',
      governorateName: 'Cairo',
      cityName: 'Maadi',
      districtName: 'Degla',
      latitude: 29.96,
      longitude: 31.25,
      attributes: { bedrooms: 2 },
      viewsCount: 10,
      isPinned: false,
      expiresAt: new Date('2027-12-31T00:00:00Z'),
      createdAt: new Date('2026-12-01T00:00:00Z'),
      updatedAt: new Date('2026-12-01T10:00:00Z'),
      deletedAt: null,
      category: {
        id: 'cat-1',
        slug: 'real-estate',
        nameAr: 'العقارات',
        nameEn: 'Real Estate',
        parent: null,
      },
      account: {
        id: 'acc-owner',
        displayName: 'Verified Seller',
        accountType: 'business',
        logoUrl: null,
        verificationStatus: 'approved',
      },
      media: [],
    };

    const prisma: any = {
      listing: {
        findUnique: jest.fn(async () => ({ ...dbRow })),
        findMany: jest.fn().mockResolvedValue([]),
        count: jest.fn().mockResolvedValue(0),
      },
      ulePageTemplate: { findFirst: jest.fn().mockResolvedValue(null) },
      uleListingType: { findMany: jest.fn().mockResolvedValue([]) },
      uleAttributeGroup: { findMany: jest.fn().mockResolvedValue([]) },
      uleAttributeDefinition: { findMany: jest.fn().mockResolvedValue([]) },
      uleActionPolicy: { findMany: jest.fn().mockResolvedValue([]) },
      listingReview: {
        aggregate: jest.fn().mockResolvedValue({ _avg: { rating: 0 }, _count: { _all: 0 } }),
        findMany: jest.fn().mockResolvedValue([]),
      },
      favorite: { findFirst: jest.fn().mockResolvedValue(null) },
    };

    const sectionRegistry = new UleSectionRegistryService();
    const validator = new UleAttributeValidatorService();
    const actionEvaluator = new UleActionPolicyEvaluatorService(prisma, redis);
    const detailsService = new UniversalListingDetailsService(
      prisma,
      redis,
      sectionRegistry,
      actionEvaluator,
      validator,
    );
    const listingsCacheService = new ListingsCacheService(prisma, redis);

    return {
      dbRow,
      store,
      redis,
      prisma,
      detailsService,
      listingsCacheService,
      setFailRedis: (v: boolean) => {
        failRedis = v;
      },
    };
  };

  it('blocks access immediately when a cached live listing is suspended before TTL expires', async () => {
    const { dbRow, store, detailsService } = buildHarness();

    // 1. Prime Redis cache while live
    const first = await detailsService.getListingDetails(listingId, {});
    expect(first.basicInfo.title).toBe('Original Title');
    expect(store.has(`ule:listing:details:${listingId}`)).toBe(true);

    // 2. Listing is suspended in DB (even without explicit invalidation)
    dbRow.isAdminSuspended = true;

    // 3. Guest must be rejected immediately and stale cache purged
    await expect(
      detailsService.getListingDetails(listingId, {}),
    ).rejects.toThrow(NotFoundException);
    expect(store.has(`ule:listing:details:${listingId}`)).toBe(false);
  });

  it('blocks access immediately when a cached live listing is deleted or unpublished before TTL', async () => {
    const { dbRow, store, detailsService } = buildHarness();

    await detailsService.getListingDetails(listingId, {});
    expect(store.has(`ule:listing:details:${listingId}`)).toBe(true);

    // Unpublished -> guest blocked, owner still allowed
    dbRow.publicationStatus = 'unpublished';
    await expect(
      detailsService.getListingDetails(listingId, {}),
    ).rejects.toThrow(NotFoundException);
    expect(store.has(`ule:listing:details:${listingId}`)).toBe(false);

    const ownerView = await detailsService.getListingDetails(listingId, {
      userId: 'u-owner',
      accountId: 'acc-owner',
    });
    expect(ownerView.id).toBe(listingId);

    // Deleted -> guest blocked, admin still allowed
    dbRow.publicationStatus = 'published';
    dbRow.deletedAt = new Date();
    await expect(
      detailsService.getListingDetails(listingId, { userId: 'u-other', accountId: 'acc-other' }),
    ).rejects.toThrow(NotFoundException);

    const adminView = await detailsService.getListingDetails(listingId, {
      userId: 'u-admin',
      isAdmin: true,
    });
    expect(adminView.id).toBe(listingId);
  });

  it('serves updated price and title immediately when updatedAt changes (race-safe)', async () => {
    const { dbRow, detailsService } = buildHarness();

    const first = await detailsService.getListingDetails(listingId, {});
    expect(first.pricing.amount).toBe(100000);

    // Mutate price & updatedAt in DB without calling invalidate
    dbRow.price = 125000;
    dbRow.title = 'Updated Title';
    dbRow.updatedAt = new Date('2026-12-01T11:00:00Z');

    const second = await detailsService.getListingDetails(listingId, {});
    expect(second.pricing.amount).toBe(125000);
    expect(second.basicInfo.title).toBe('Updated Title');
  });

  it('ListingsCacheService.invalidateFeedCache automatically invalidates ULE details cache key', async () => {
    const { store, listingsCacheService } = buildHarness();
    store.set(`listing:detail:v1:${listingId}`, { cached: true });
    store.set(`ule:listing:details:${listingId}`, { cached: true });

    await listingsCacheService.invalidateFeedCache(listingId);

    expect(store.has(`listing:detail:v1:${listingId}`)).toBe(false);
    expect(store.has(`ule:listing:details:${listingId}`)).toBe(false);
  });

  it('falls back safely to DB on Redis failure without bypassing authorization', async () => {
    const { dbRow, setFailRedis, detailsService } = buildHarness();
    setFailRedis(true);

    // Live listing still works despite Redis outage
    const live = await detailsService.getListingDetails(listingId, {});
    expect(live.id).toBe(listingId);

    // Suspended listing still blocked despite Redis outage
    dbRow.isAdminSuspended = true;
    await expect(
      detailsService.getListingDetails(listingId, {}),
    ).rejects.toThrow(NotFoundException);
  });
});
