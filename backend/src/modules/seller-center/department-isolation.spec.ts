import { BadRequestException, ForbiddenException } from '@nestjs/common';
import { SellerCenterService } from './seller-center.service';
import { OrdersService } from '../orders/orders.service';

describe('Department Data Isolation & Seller Permissions', () => {
  const userId = '2b167afb-d626-4586-8abb-b735862f86c5';
  const accountId = '44eea31c-764b-4884-b648-30c1d4185bce';

  function createMockPrisma(approvedSlugs: string[]) {
    return {
      account: {
        findMany: jest.fn().mockResolvedValue([{ id: accountId }]),
      },
      sellerCategoryPermission: {
        findFirst: jest.fn().mockImplementation(({ where }) => {
          const slug = where?.categorySlug;
          return Promise.resolve(
            approvedSlugs.includes(slug) ? { id: `perm-${slug}` } : null,
          );
        }),
      },
      listing: {
        count: jest.fn().mockResolvedValue(2),
        aggregate: jest.fn().mockResolvedValue({
          _sum: { viewsCount: 10, contactRevealsCount: 3 },
        }),
        groupBy: jest.fn().mockResolvedValue([]),
        findMany: jest.fn().mockResolvedValue([]),
      },
      favorite: {
        count: jest.fn().mockResolvedValue(1),
      },
      conversation: {
        findMany: jest.fn().mockResolvedValue([]),
      },
      booking: {
        count: jest.fn().mockResolvedValue(0),
      },
      sellerDeal: {
        count: jest.fn().mockResolvedValue(0),
        findMany: jest.fn().mockResolvedValue([]),
      },
      order: {
        findMany: jest.fn().mockResolvedValue([]),
      },
    };
  }

  it('denies access when seller has permission in real-estate but requests home-appliances', async () => {
    const prisma = createMockPrisma(['real-estate']);
    const service = new SellerCenterService(prisma as any);

    await expect(
      service.getDashboard(userId, { categorySlug: 'home-appliances' }),
    ).rejects.toThrow(ForbiddenException);

    // Real-estate remains unaffected and succeeds
    const res = await service.getDashboard(userId, {
      categorySlug: 'real-estate',
    });
    expect(res).toBeDefined();
    expect(prisma.listing.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          accountId: { in: [accountId] },
          category: {
            OR: [
              { slug: 'real-estate' },
              { parent: { slug: 'real-estate' } },
              { parent: { parent: { slug: 'real-estate' } } },
            ],
          },
        }),
      }),
    );
  });

  it('rejects unsupported department slugs with BadRequestException', async () => {
    const prisma = createMockPrisma(['real-estate']);
    const service = new SellerCenterService(prisma as any);

    await expect(
      service.getDashboard(userId, { categorySlug: 'unknown-dept' }),
    ).rejects.toThrow(BadRequestException);
  });

  it('isolates conversations, deals, and analytics strictly by department', async () => {
    const prisma = createMockPrisma(['home-appliances', 'real-estate']);
    const service = new SellerCenterService(prisma as any);

    await service.getSellerConversations(userId, {
      categorySlug: 'home-appliances',
    });
    expect(prisma.conversation.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          sellerAccountId: { in: [accountId] },
          listing: {
            category: {
              OR: [
                { slug: 'home-appliances' },
                { parent: { slug: 'home-appliances' } },
                { parent: { parent: { slug: 'home-appliances' } } },
              ],
            },
          },
        }),
      }),
    );

    await service.getDeals(userId, { categorySlug: 'real-estate' });
    expect(prisma.sellerDeal.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          sellerAccountId: { in: [accountId] },
          listing: {
            category: {
              OR: [
                { slug: 'real-estate' },
                { parent: { slug: 'real-estate' } },
                { parent: { parent: { slug: 'real-estate' } } },
              ],
            },
          },
        }),
      }),
    );

    await service.getAnalytics(userId, {
      range: '30d',
      categorySlug: 'home-appliances',
    });
    expect(prisma.listing.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          category: {
            OR: [
              { slug: 'home-appliances' },
              { parent: { slug: 'home-appliances' } },
              { parent: { parent: { slug: 'home-appliances' } } },
            ],
          },
        }),
      }),
    );
  });

  it('isolates incoming seller orders by department and blocks unapproved departments', async () => {
    const prisma = createMockPrisma(['home-appliances']);
    prisma.listing.findMany.mockResolvedValue([{ id: 'listing-ha-1' }]);
    const ordersService = new OrdersService(
      prisma as any,
      {} as any,
      {} as any,
    );

    await expect(
      ordersService.listSellerIncomingOrders(userId, 'real-estate'),
    ).rejects.toThrow(ForbiddenException);

    await ordersService.listSellerIncomingOrders(userId, 'home-appliances');
    expect(prisma.order.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          sellerAccountId: { in: [accountId] },
          items: {
            some: {
              listingId: { in: ['listing-ha-1'] },
            },
          },
        }),
      }),
    );
  });

  it('restricts account-wide getSellerListings to approved departments only and returns department metadata', async () => {
    const prisma = createMockPrisma(['real-estate', 'home-appliances']) as any;
    prisma.sellerCategoryPermission.findMany = jest
      .fn()
      .mockResolvedValue([
        { categorySlug: 'real-estate' },
        { categorySlug: 'home-appliances' },
      ]);
    prisma.listing.count.mockResolvedValue(1);
    prisma.listing.findMany.mockResolvedValue([
      {
        id: '11111111-1111-4111-8111-111111111111',
        title: 'Smart Fridge',
        description: 'Brand new',
        price: 18500,
        currency: 'EGP',
        listingKind: 'sale',
        moderationStatus: 'approved',
        publicationStatus: 'published',
        availabilityStatus: 'available',
        availableQuantity: 4,
        isAdminSuspended: false,
        categoryId: 'cat-fridge',
        category: {
          id: 'cat-fridge',
          slug: 'refrigerators',
          nameAr: 'ثلاجات',
          nameEn: 'Refrigerators',
          parentId: 'cat-ha',
          parent: {
            id: 'cat-ha',
            slug: 'home-appliances',
            nameAr: 'الأجهزة والديكور',
            nameEn: 'Appliances & Decor',
            parent: null,
          },
        },
        area: null,
        media: [],
        viewsCount: 12,
        contactRevealsCount: 2,
        _count: { favorites: 1, conversations: 0, bookings: 0, media: 0 },
        createdAt: new Date(),
        updatedAt: new Date(),
      },
    ]);

    const service = new SellerCenterService(prisma);
    const result = await service.getSellerListings(userId, {});

    expect(prisma.listing.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          AND: expect.arrayContaining([
            {
              category: {
                OR: [
                  { slug: { in: ['real-estate', 'home-appliances'] } },
                  { parent: { slug: { in: ['real-estate', 'home-appliances'] } } },
                  {
                    parent: {
                      parent: {
                        slug: { in: ['real-estate', 'home-appliances'] },
                      },
                    },
                  },
                ],
              },
            },
          ]),
        }),
      }),
    );
    expect(result.items[0].departmentSlug).toBe('home-appliances');
    expect(result.items[0].productDomain).toBe('commerce');
    expect(result.items[0].availableQuantity).toBe(4);
  });

  it('blocks getSellerListingDetail when seller lacks approved permission for the listing department', async () => {
    const prisma = createMockPrisma(['real-estate']) as any;
    prisma.listing.findFirst = jest.fn().mockResolvedValue({
      id: '22222222-2222-4222-8222-222222222222',
      title: 'Decor Lamp',
      price: 900,
      currency: 'EGP',
      listingKind: 'sale',
      moderationStatus: 'approved',
      publicationStatus: 'published',
      availabilityStatus: 'available',
      category: {
        id: 'cat-lamp',
        slug: 'lighting',
        nameAr: 'إضاءة',
        nameEn: 'Lighting',
        parent: {
          id: 'cat-ha',
          slug: 'home-appliances',
          nameAr: 'الأجهزة والديكور',
          nameEn: 'Appliances & Decor',
          parent: null,
        },
      },
      media: [],
      _count: { favorites: 0, conversations: 0, bookings: 0, propertyViewings: 0 },
    });

    const service = new SellerCenterService(prisma);
    await expect(
      service.getSellerListingDetail(
        userId,
        '22222222-2222-4222-8222-222222222222',
      ),
    ).rejects.toThrow(ForbiddenException);
  });
});
