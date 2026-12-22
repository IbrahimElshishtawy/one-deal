import { NotFoundException } from '@nestjs/common';
import { AppliancesDiscoveryService } from './appliances-discovery.service';

describe('AppliancesDiscoveryService', () => {
  const makePrismaMock = () => ({
    category: {
      findFirst: jest.fn(),
      findMany: jest.fn().mockResolvedValue([]),
    },
    listing: {
      findMany: jest.fn(),
      findFirst: jest.fn(),
    },
    roomCategory: {
      findMany: jest.fn(),
      findFirst: jest.fn(),
    },
  });

  const makeConfigMock = () => ({
    get: jest.fn((key: string, def?: any) => {
      if (key === 'NODE_ENV') return 'test';
      return def;
    }),
  });

  const makeListing = (overrides: Record<string, any> = {}) => ({
    id: overrides.id ?? 'listing-1',
    title: overrides.title ?? 'Smart Refrigerator 450L',
    description:
      overrides.description ??
      'High efficiency inverter refrigerator with 5 years warranty and spacious shelves.',
    price: overrides.price ?? 18000,
    currency: 'EGP',
    availabilityStatus: 'available',
    categoryId: overrides.categoryId ?? 'cat-fridge',
    category: overrides.category ?? {
      id: 'cat-fridge',
      slug: 'refrigerators',
      nameAr: 'ثلاجات',
      nameEn: 'Refrigerators',
      parentId: 'cat-root',
    },
    media: overrides.media ?? [
      {
        id: 'm1',
        publicUrl: 'https://cdn.example.com/1.jpg',
        thumbnailUrl: 'https://cdn.example.com/1_t.jpg',
        mediaType: 'image',
        metadata: { width: 800, height: 1000 },
      },
    ],
    area: {
      nameAr: 'التجمع الخامس',
      city: {
        nameAr: 'القاهرة الجديدة',
        governorate: { nameAr: 'القاهرة' },
      },
    },
    account: {
      id: 'acc-1',
      displayName: 'Deal One Store',
      slug: 'deal-one-store',
      accountType: 'store',
      logoUrl: null,
      verificationStatus: 'approved',
    },
    accountId: 'acc-1',
    attributes: overrides.attributes ?? {
      brand: 'Samsung',
      condition: 'NEW',
      originalPrice: 20000,
      hasWarranty: true,
    },
    viewsCount: overrides.viewsCount ?? 40,
    _count: { favorites: overrides.favoritesCount ?? 5 },
    promotedUntil: overrides.promotedUntil ?? null,
    createdAt: overrides.createdAt ?? new Date('2026-12-20T10:00:00Z'),
    refreshedAt: overrides.refreshedAt ?? new Date('2026-12-22T10:00:00Z'),
  });

  it('computes deterministic discovery score with recency decay and separate sponsored flag', () => {
    const service = new AppliancesDiscoveryService(
      makePrismaMock() as any,
      makeConfigMock() as any,
    );
    const now = new Date('2026-12-23T00:00:00Z');
    const freshRich = makeListing({
      id: 'l-fresh',
      refreshedAt: new Date('2026-12-22T20:00:00Z'),
      favoritesCount: 10,
      viewsCount: 100,
    });
    const oldRich = makeListing({
      id: 'l-old',
      refreshedAt: new Date('2026-09-01T00:00:00Z'),
      favoritesCount: 10,
      viewsCount: 100,
    });

    const freshScore = service.computeDiscoveryScore(freshRich, {
      selectedCategoryId: 'cat-fridge',
      now,
    });
    const oldScore = service.computeDiscoveryScore(oldRich, {
      selectedCategoryId: 'cat-fridge',
      now,
    });

    expect(freshScore).toBeGreaterThan(oldScore);
    // Older quality item must still retain a meaningful score (never drops to 0)
    expect(oldScore).toBeGreaterThan(30);
  });

  it('enforces strict section isolation and cursor pagination without duplicates', async () => {
    const prisma = makePrismaMock();
    prisma.category.findFirst.mockResolvedValue({
      id: 'cat-root',
      children: [{ id: 'cat-fridge' }],
    });
    prisma.listing.findMany.mockResolvedValue([
      makeListing({ id: 'l-1', viewsCount: 200, favoritesCount: 20 }),
      makeListing({ id: 'l-2', viewsCount: 100, favoritesCount: 10 }),
      makeListing({ id: 'l-3', viewsCount: 10, favoritesCount: 1 }),
    ]);

    const service = new AppliancesDiscoveryService(
      prisma as any,
      makeConfigMock() as any,
    );

    const page1 = await service.getDiscoveryFeed({ limit: 2 });
    expect(page1.items).toHaveLength(2);
    expect(page1.hasMore).toBe(true);
    expect(page1.nextCursor).toBeTruthy();
    expect(page1.items[0].aspectRatio).toBe(0.8);

    // Verify visibility constraints passed to Prisma
    expect(prisma.listing.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          publicationStatus: 'published',
          moderationStatus: 'approved',
          availabilityStatus: 'available',
          deletedAt: null,
          categoryId: { in: ['cat-root', 'cat-fridge'] },
        }),
      }),
    );

    const page2 = await service.getDiscoveryFeed({
      limit: 2,
      cursor: page1.nextCursor!,
    });
    expect(page2.items).toHaveLength(1);
    expect(page2.hasMore).toBe(false);
    expect(page2.nextCursor).toBeNull();

    // No duplicates between page 1 and page 2
    const allIds = [...page1.items, ...page2.items].map((i) => i.id);
    expect(new Set(allIds).size).toBe(3);
  });

  it('returns empty list when foreign subcategory outside appliances is requested', async () => {
    const prisma = makePrismaMock();
    prisma.category.findFirst
      .mockResolvedValueOnce({ id: 'cat-root', children: [] })
      .mockResolvedValueOnce(null);

    const service = new AppliancesDiscoveryService(
      prisma as any,
      makeConfigMock() as any,
    );
    const res = await service.getDiscoveryFeed({
      subcategorySlug: 'real-estate-villas',
    });
    expect(res.items).toEqual([]);
    expect(res.hasMore).toBe(false);
  });

  it('returns empty similar products for non-appliances listing (no Real Estate mixing)', async () => {
    const prisma = makePrismaMock();
    prisma.category.findFirst.mockResolvedValue({
      id: 'cat-root',
      children: [{ id: 'cat-fridge' }],
    });
    prisma.listing.findFirst.mockResolvedValue({
      id: 're-1',
      categoryId: 'cat-real-estate',
      price: 5000000,
      attributes: {},
      category: { id: 'cat-real-estate', parentId: null },
    });

    const service = new AppliancesDiscoveryService(
      prisma as any,
      makeConfigMock() as any,
    );
    const res = await service.getSimilarProducts('re-1');
    expect(res.items).toEqual([]);
  });

  it('throws NotFoundException for unknown collection slug', async () => {
    const prisma = makePrismaMock();
    prisma.roomCategory.findFirst.mockResolvedValue(null);

    const service = new AppliancesDiscoveryService(
      prisma as any,
      makeConfigMock() as any,
    );
    await expect(
      service.getCollectionDetails('unknown-collection'),
    ).rejects.toThrow(NotFoundException);
  });

  it('returns deduplicated dailyDiscoveries, trendingProducts, and newArrivals', async () => {
    const prisma = makePrismaMock();
    prisma.category.findFirst.mockResolvedValue({
      id: 'cat-root',
      children: [{ id: 'cat-fridge' }],
    });
    prisma.listing.findMany.mockResolvedValue([
      makeListing({ id: 'd-1', viewsCount: 500, favoritesCount: 30 }),
      makeListing({ id: 'd-2', viewsCount: 400, favoritesCount: 25 }),
      makeListing({ id: 'd-3', viewsCount: 300, favoritesCount: 20 }),
      makeListing({ id: 'd-4', viewsCount: 200, favoritesCount: 15 }),
      makeListing({ id: 'd-5', viewsCount: 100, favoritesCount: 10 }),
      makeListing({ id: 'd-6', viewsCount: 50, favoritesCount: 5 }),
    ]);

    const service = new AppliancesDiscoveryService(
      prisma as any,
      makeConfigMock() as any,
    );
    const res = await service.getDailyHighlights(2);
    expect(res.dailyDiscoveries).toHaveLength(2);
    expect(res.trendingProducts).toHaveLength(2);
    expect(res.newArrivals).toHaveLength(2);

    const allIds = [
      ...res.dailyDiscoveries,
      ...res.trendingProducts,
      ...res.newArrivals,
    ].map((i) => i.id);
    expect(new Set(allIds).size).toBe(6);
  });

  it('boosts discovery score when preferredCategories matches item category', () => {
    const service = new AppliancesDiscoveryService(
      makePrismaMock() as any,
      makeConfigMock() as any,
    );
    const now = new Date('2026-12-23T00:00:00Z');
    const item = makeListing({ id: 'p-1' });
    const base = service.computeDiscoveryScore(item, { now });
    const boosted = service.computeDiscoveryScore(item, {
      preferredCategories: ['refrigerators'],
      now,
    });
    expect(boosted).toBeGreaterThan(base);
  });
});
