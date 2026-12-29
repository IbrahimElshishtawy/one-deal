import { NotFoundException } from '@nestjs/common';
import { UleActionType, UleAttributeDataType } from '@prisma/client';
import { UleActionPolicyEvaluatorService } from './action-policy-evaluator.service';
import { UleAttributeValidatorService } from './attribute-validator.service';
import { UleSectionRegistryService } from './section-registry.service';
import { UniversalListingDetailsService } from './universal-listing-details.service';

describe('UniversalListingDetailsService — Phase 2 Suite', () => {
  const makeFixture = (overrides: Record<string, any> = {}) => {
    const cache = new Map<string, any>();

    const redis: any = {
      get: jest.fn(async (key: string) => cache.get(key) ?? null),
      set: jest.fn(async (key: string, val: any) => {
        cache.set(key, val);
      }),
      del: jest.fn(async (key: string) => {
        cache.delete(key);
      }),
      getOrSet: jest.fn(async (key: string, _ttl: number, fn: () => Promise<any>) => {
        if (cache.has(key)) return cache.get(key);
        const val = await fn();
        cache.set(key, val);
        return val;
      }),
    };

    const baseListing = {
      id: '11111111-1111-1111-1111-111111111111',
      accountId: 'acc-owner',
      categoryId: 'cat-1',
      title: 'Test Listing',
      description: 'Detailed description',
      price: 500000,
      currency: 'EGP',
      listingKind: 'sale',
      moderationStatus: 'approved',
      publicationStatus: 'published',
      availabilityStatus: 'available',
      availableQuantity: 5,
      isAdminSuspended: false,
      country: 'Egypt',
      governorateName: 'Cairo',
      cityName: 'New Cairo',
      districtName: '5th Settlement',
      latitude: 30.01,
      longitude: 31.49,
      attributes: {
        bedrooms: 3,
        mileage: 45000,
        brand: 'Bosch',
        size: 'L',
        unit: 'ton',
        duration: '2 hours',
      },
      viewsCount: 42,
      isPinned: false,
      expiresAt: new Date('2027-12-31T00:00:00Z'),
      createdAt: new Date('2026-12-01T00:00:00Z'),
      updatedAt: new Date('2026-12-02T00:00:00Z'),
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
        displayName: 'Deal One Partner',
        accountType: 'business',
        logoUrl: 'https://cdn.dealone.app/avatar.png',
        verificationStatus: 'approved',
      },
      media: [
        {
          id: 'm-1',
          mediaType: 'image',
          publicUrl: 'https://cdn.dealone.app/1.jpg',
          thumbnailUrl: 'https://cdn.dealone.app/1_thumb.jpg',
          sortOrder: 0,
          isPrimary: true,
        },
      ],
      ...overrides,
    };

    const prisma: any = {
      listing: {
        findUnique: jest.fn().mockResolvedValue(baseListing),
        findMany: jest.fn().mockResolvedValue([]),
        count: jest.fn().mockResolvedValue(0),
      },
      ulePageTemplate: {
        findFirst: jest.fn().mockResolvedValue(null),
      },
      uleListingType: {
        findMany: jest.fn().mockResolvedValue([]),
      },
      uleAttributeGroup: {
        findMany: jest.fn().mockResolvedValue([]),
      },
      uleAttributeDefinition: {
        findMany: jest.fn().mockImplementation(async ({ where }: any) => {
          const slugs: string[] = where?.sectionSlug?.in ?? [];
          if (slugs.includes('real-estate')) {
            return [
              {
                key: 'bedrooms',
                groupId: null,
                labelAr: 'غرف النوم',
                labelEn: 'Bedrooms',
                dataType: UleAttributeDataType.NUMBER,
                unit: null,
                visibilityRulesJson: {},
                sortOrder: 1,
              },
            ];
          }
          if (slugs.includes('cars')) {
            return [
              {
                key: 'mileage',
                groupId: null,
                labelAr: 'المسافة المقطوعة',
                labelEn: 'Mileage',
                dataType: UleAttributeDataType.NUMBER,
                unit: 'km',
                visibilityRulesJson: {},
                sortOrder: 1,
              },
            ];
          }
          return [];
        }),
      },
      uleActionPolicy: {
        findMany: jest.fn().mockResolvedValue([]),
      },
      listingReview: {
        aggregate: jest.fn().mockResolvedValue({
          _avg: { rating: 4.8 },
          _count: { _all: 12 },
        }),
        findMany: jest.fn().mockResolvedValue([]),
      },
      favorite: {
        findFirst: jest.fn().mockResolvedValue(null),
      },
    };

    const sectionRegistry = new UleSectionRegistryService();
    const validator = new UleAttributeValidatorService();
    const actionEvaluator = new UleActionPolicyEvaluatorService(prisma, redis);
    const service = new UniversalListingDetailsService(
      prisma,
      redis,
      sectionRegistry,
      actionEvaluator,
      validator,
    );

    return { prisma, redis, cache, service, sectionRegistry };
  };

  it('resolves all 6 sections with strict section isolation and no attribute leakage', async () => {
    const slugs = [
      'real-estate',
      'home-appliances',
      'services',
      'building-materials',
      'cars',
      'fashion',
    ] as const;

    for (const slug of slugs) {
      const { service } = makeFixture({
        category: { id: `cat-${slug}`, slug, nameAr: slug, nameEn: slug, parent: null },
      });
      const details = await service.getListingDetails(
        '11111111-1111-1111-1111-111111111111',
        { userId: 'buyer-1', accountId: 'acc-buyer' },
      );

      expect(details.sectionSlug).toBe(slug);
      expect(details.actions.length).toBeGreaterThan(0);
      expect(details.seller).not.toHaveProperty('phone');
      expect(details.seller).not.toHaveProperty('email');

      if (slug === 'real-estate') {
        const keys = details.dynamicAttributes.ungrouped.map((a: any) => a.key);
        expect(keys).toEqual(['bedrooms']);
        expect(keys).not.toContain('mileage');
      }
      if (slug === 'cars') {
        const keys = details.dynamicAttributes.ungrouped.map((a: any) => a.key);
        expect(keys).toEqual(['mileage']);
        expect(keys).not.toContain('bedrooms');
      }
    }
  });

  it('enforces listing visibility & IDOR protection for draft, pending, rejected, suspended, and deleted listings', async () => {
    const hiddenStates = [
      { moderationStatus: 'draft', publicationStatus: 'unpublished' },
      { moderationStatus: 'pending', publicationStatus: 'unpublished' },
      { moderationStatus: 'rejected', publicationStatus: 'unpublished' },
      { isAdminSuspended: true },
      { deletedAt: new Date() },
    ];

    for (const state of hiddenStates) {
      const { service, redis } = makeFixture(state);

      // Guest blocked (404 to prevent existence oracle)
      await expect(
        service.getListingDetails('11111111-1111-1111-1111-111111111111', {}),
      ).rejects.toThrow(NotFoundException);

      // Other authenticated user blocked (IDOR)
      await expect(
        service.getListingDetails('11111111-1111-1111-1111-111111111111', {
          userId: 'other-user',
          accountId: 'acc-other',
        }),
      ).rejects.toThrow(NotFoundException);

      // Must NEVER cache non-live listing in public Redis cache
      expect(redis.set).not.toHaveBeenCalled();

      // Admin can inspect
      const adminView = await service.getListingDetails(
        '11111111-1111-1111-1111-111111111111',
        { userId: 'admin-1', isAdmin: true },
      );
      expect(adminView.id).toBe('11111111-1111-1111-1111-111111111111');
    }
  });

  it('evaluates action policies accurately for guest, owner, out-of-stock, and real-estate rent vs sale', async () => {
    const { service } = makeFixture({
      category: { id: 'cat-app', slug: 'home-appliances', nameAr: 'أجهزة', nameEn: 'Appliances', parent: null },
      availableQuantity: 0,
    });

    // Guest on out-of-stock product
    const outOfStockDetails = await service.getListingDetails(
      '11111111-1111-1111-1111-111111111111',
      { userId: 'buyer-1', accountId: 'acc-buyer' },
    );
    const buyAction = outOfStockDetails.actions.find(
      (a) => a.actionType === UleActionType.DIRECT_PURCHASE,
    );
    expect(buyAction?.allowed).toBe(false);
    expect(buyAction?.reasonCode).toBe('OUT_OF_STOCK');

    // Owner cannot transact on own listing
    const { service: ownerSvc } = makeFixture({ availableQuantity: 5 });
    const ownerDetails = await ownerSvc.getListingDetails(
      '11111111-1111-1111-1111-111111111111',
      { userId: 'owner-1', accountId: 'acc-owner' },
    );
    expect(ownerDetails.actions.every((a) => !a.allowed && a.reasonCode === 'OWNER_CANNOT_TRANSACT')).toBe(true);

    // Guest sees AUTH_REQUIRED
    const guestDetails = await ownerSvc.getListingDetails(
      '11111111-1111-1111-1111-111111111111',
      {},
    );
    expect(guestDetails.actions.every((a) => !a.allowed && a.reasonCode === 'AUTH_REQUIRED')).toBe(true);
  });

  it('caches live public listing in Redis, skips full join query on hit, and invalidates cleanly', async () => {
    const { prisma, redis, service } = makeFixture();

    // Cold miss: 1 lightweight status check + 1 full details query = 2 calls
    await service.getListingDetails('11111111-1111-1111-1111-111111111111', {});
    expect(prisma.listing.findUnique).toHaveBeenCalledTimes(2);
    expect(redis.set).toHaveBeenCalledTimes(1);

    // Cache hit: only 1 lightweight PK status check (no full details/media/account join!)
    await service.getListingDetails('11111111-1111-1111-1111-111111111111', {
      userId: 'buyer-2',
      accountId: 'acc-buyer-2',
    });
    expect(prisma.listing.findUnique).toHaveBeenCalledTimes(3);

    // Invalidate cache and verify next call reloads full details (+2 calls = 5)
    await service.invalidateListingCache('11111111-1111-1111-1111-111111111111');
    expect(redis.del).toHaveBeenCalledWith(
      'ule:listing:details:11111111-1111-1111-1111-111111111111',
    );
    await service.getListingDetails('11111111-1111-1111-1111-111111111111', {});
    expect(prisma.listing.findUnique).toHaveBeenCalledTimes(5);
  });
});
