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
});
