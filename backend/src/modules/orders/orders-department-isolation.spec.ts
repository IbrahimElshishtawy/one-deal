import {
  BadRequestException,
  ForbiddenException,
  NotFoundException,
} from '@nestjs/common';
import { OrderPaymentMethod, OrderStatus } from '@prisma/client';
import { OrdersService } from './orders.service';

describe('OrdersService — Home Appliances & Decor Department Isolation', () => {
  const buyerId = 'buyer-1';
  const sellerUserId = 'seller-user-1';
  const sellerAccountId = 'seller-acct-1';

  const makeService = (prisma: any) =>
    new OrdersService(prisma, { calculateQuote: jest.fn() } as any);

  it('rejects mixed-department cart at checkout (home-appliances + fashion)', async () => {
    const prisma: any = {
      checkoutAttempt: { findUnique: jest.fn().mockResolvedValue(null) },
      account: {
        findUnique: jest.fn().mockResolvedValue({
          id: sellerAccountId,
          verificationStatus: 'approved',
          ownerUserId: sellerUserId,
        }),
      },
      cartItem: {
        findMany: jest.fn().mockResolvedValue([
          {
            id: 'ci-1',
            quantity: 1,
            listing: {
              id: 'l-app-1',
              title: 'Sharp Fridge',
              price: 30000,
              currency: 'EGP',
              publicationStatus: 'published',
              availabilityStatus: 'available',
              availableQuantity: 5,
              accountId: sellerAccountId,
              category: {
                slug: 'electronics-appliances',
                parent: { slug: 'home-appliances', parent: null },
              },
            },
          },
          {
            id: 'ci-2',
            quantity: 1,
            listing: {
              id: 'l-fash-1',
              title: 'Linen Shirt',
              price: 680,
              currency: 'EGP',
              publicationStatus: 'published',
              availabilityStatus: 'available',
              availableQuantity: 10,
              accountId: sellerAccountId,
              category: {
                slug: 'mens-clothing',
                parent: { slug: 'fashion', parent: null },
              },
            },
          },
        ]),
      },
    };

    const svc = makeService(prisma);
    await expect(
      svc.createCheckout(buyerId, {
        sellerAccountId,
        idempotencyKey: 'idem-mixed-1',
        paymentMethod: OrderPaymentMethod.CASH_ON_DELIVERY,
        address: {
          recipientName: 'Ahmed',
          recipientPhone: '+201000000000',
          governorate: 'Cairo',
          city: 'Nasr City',
          streetAddress: 'Street 1',
        },
      } as any),
    ).rejects.toThrow(BadRequestException);
  });

  it('isolates buyer orders and counters strictly to home-appliances', async () => {
    const prisma: any = {
      listing: {
        findMany: jest.fn().mockResolvedValue([{ id: 'l-app-1' }]),
      },
      order: {
        findMany: jest
          .fn()
          .mockResolvedValueOnce([
            { id: 'ord-app-1', status: OrderStatus.PENDING_SELLER },
            { id: 'ord-app-2', status: OrderStatus.SHIPPED },
            { id: 'ord-app-3', status: OrderStatus.COMPLETED },
          ])
          .mockResolvedValueOnce([
            { status: OrderStatus.PENDING_SELLER },
            { status: OrderStatus.SHIPPED },
            { status: OrderStatus.COMPLETED },
          ]),
      },
    };

    const svc = makeService(prisma);
    const orders = await svc.listBuyerOrders(buyerId, {
      categorySlug: 'home-appliances',
    });
    expect(orders).toHaveLength(3);
    expect(prisma.order.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          buyerUserId: buyerId,
          items: { some: { listingId: { in: ['l-app-1'] } } },
        }),
      }),
    );

    const stats = await svc.getBuyerOrderStats(buyerId, 'home-appliances');
    expect(stats.total).toBe(3);
    expect(stats.inProgress).toBe(1);
    expect(stats.inTransit).toBe(1);
    expect(stats.completed).toBe(1);
    expect(stats.cancelledOrReturned).toBe(0);
  });

  it('blocks manipulated cross-department order IDs on getBuyerOrderById', async () => {
    const prisma: any = {
      listing: {
        findMany: jest.fn().mockResolvedValue([{ id: 'l-app-1' }]),
      },
      order: {
        findFirst: jest.fn().mockResolvedValue(null),
      },
    };
    const svc = makeService(prisma);

    await expect(
      svc.getBuyerOrderById(buyerId, 'ord-real-estate-999', 'home-appliances'),
    ).rejects.toThrow(NotFoundException);
  });

  it('rejects seller incoming orders for unapproved department', async () => {
    const prisma: any = {
      account: {
        findMany: jest.fn().mockResolvedValue([{ id: sellerAccountId }]),
      },
      sellerCategoryPermission: {
        findFirst: jest.fn().mockResolvedValue(null),
      },
    };
    const svc = makeService(prisma);

    await expect(
      svc.listSellerIncomingOrders(sellerUserId, 'home-appliances'),
    ).rejects.toThrow(ForbiddenException);
  });

  it('filters admin orders by home-appliances without falling back to all orders', async () => {
    const prisma: any = {
      listing: {
        findMany: jest.fn().mockResolvedValue([]),
      },
      order: {
        findMany: jest.fn(),
        count: jest.fn(),
      },
    };
    const svc = makeService(prisma);

    const res = await svc.listAdminOrders({
      categorySlug: 'home-appliances',
      q: 'ORD-100',
    });
    expect(res.items).toEqual([]);
    expect(res.meta.total).toBe(0);
    expect(prisma.order.findMany).not.toHaveBeenCalled();
  });
});
