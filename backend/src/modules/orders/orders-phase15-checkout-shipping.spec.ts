import { BadRequestException } from '@nestjs/common';
import {
  OrderPaymentMethod,
  ShippingOwner,
  ShippingPricingStrategy,
} from '@prisma/client';
import { OrdersService } from './orders.service';
import { ShippingQuoteService } from './shipping-quote.service';

describe('Phase 15 — Checkout & Shipping Integration (F-02)', () => {
  const makePrismaForCheckout = (cartItems: any[]) => {
    const orderCreate = jest.fn().mockImplementation(async ({ data }: any) => ({
      id: 'order-1',
      orderNumber: data.orderNumber,
      subtotalAmount: data.subtotalAmount.toString(),
      shippingAmount: data.shippingAmount.toString(),
      totalAmount: data.totalAmount.toString(),
      inventoryReserved: data.inventoryReserved,
      shipments: [data.shipments.create],
    }));

    const tx = {
      listing: { updateMany: jest.fn().mockResolvedValue({ count: 1 }) },
      checkoutAttempt: {
        create: jest.fn().mockResolvedValue({ id: 'attempt-1' }),
      },
      order: { create: orderCreate },
      cartItem: { deleteMany: jest.fn().mockResolvedValue({ count: 1 }) },
      outboxEvent: { create: jest.fn().mockResolvedValue({}) },
    };

    const prisma: any = {
      checkoutAttempt: { findUnique: jest.fn().mockResolvedValue(null) },
      account: {
        findUnique: jest.fn().mockResolvedValue({
          id: 'seller-acc-1',
          verificationStatus: 'approved',
          ownerUserId: 'seller-owner-1',
        }),
      },
      cartItem: { findMany: jest.fn().mockResolvedValue(cartItems) },
      $transaction: jest.fn(async (fn: any) => fn(tx)),
    };

    return { prisma, tx, orderCreate };
  };

  const baseCartItem = (weightKg?: number) => ({
    id: 'ci-1',
    userId: 'buyer-1',
    quantity: 2,
    variantKey: 'default',
    variantAttributes: weightKg !== undefined ? { weightKg } : {},
    listing: {
      id: 'listing-1',
      title: 'Bosch Drill 18V',
      price: '500.00',
      currency: 'EGP',
      publicationStatus: 'published',
      availabilityStatus: 'available',
      availableQuantity: 10,
      accountId: 'seller-acc-1',
    },
  });

  const baseDto = (overrides: Record<string, unknown> = {}): any => ({
    sellerAccountId: 'seller-acc-1',
    idempotencyKey: 'idem-p15-001',
    paymentMethod: OrderPaymentMethod.CASH_ON_DELIVERY,
    shippingOwner: ShippingOwner.SELLER,
    shippingStrategy: ShippingPricingStrategy.FIXED,
    address: {
      recipientName: 'Ahmed Ali',
      recipientPhone: '+201001234567',
      governorate: 'Cairo',
      city: 'Nasr City',
      streetAddress: '10 Abbas El Akkad St',
    },
    ...overrides,
  });

  it('1. FIXED shipping calculates 50 EGP, persists quoteSnapshot, and sets inventoryReserved=true', async () => {
    const { prisma, orderCreate } = makePrismaForCheckout([baseCartItem()]);
    const service = new OrdersService(prisma, new ShippingQuoteService());

    const res: any = await service.createCheckout('buyer-1', baseDto());

    expect(res.order.subtotalAmount).toBe('1000');
    expect(res.order.shippingAmount).toBe('50');
    expect(res.order.totalAmount).toBe('1050');
    expect(res.order.inventoryReserved).toBe(true);
    expect(orderCreate).toHaveBeenCalledTimes(1);
    const shipmentCreate = orderCreate.mock.calls[0][0].data.shipments.create;
    expect(shipmentCreate.quotedAmount.toString()).toBe('50');
    expect(shipmentCreate.quoteSnapshot.pricingStrategy).toBe('FIXED');
  });

  it('2. ZONE shipping calculates Alexandria rate (70 EGP) and persists total (1070 EGP)', async () => {
    const { prisma } = makePrismaForCheckout([baseCartItem()]);
    const service = new OrdersService(prisma, new ShippingQuoteService());

    const res: any = await service.createCheckout(
      'buyer-1',
      baseDto({
        shippingOwner: ShippingOwner.PLATFORM,
        shippingStrategy: ShippingPricingStrategy.ZONE,
        address: {
          recipientName: 'Ahmed Ali',
          recipientPhone: '+201001234567',
          governorate: 'Alexandria',
          city: 'Smouha',
          streetAddress: '5 Victor Emmanuel St',
        },
      }),
    );

    expect(res.order.shippingAmount).toBe('70');
    expect(res.order.totalAmount).toBe('1070');
  });

  it('3. WEIGHT shipping computes total weight (2 * 1.5kg = 3kg -> 40 + 3*15 = 85 EGP)', async () => {
    const { prisma } = makePrismaForCheckout([baseCartItem(1.5)]);
    const service = new OrdersService(prisma, new ShippingQuoteService());

    const res: any = await service.createCheckout(
      'buyer-1',
      baseDto({ shippingStrategy: ShippingPricingStrategy.WEIGHT }),
    );

    expect(res.order.shippingAmount).toBe('85');
    expect(res.order.totalAmount).toBe('1085');
  });

  it('4. PROVIDER shipping unavailable rejects checkout BEFORE opening DB transaction (zero stock reserved)', async () => {
    const { prisma } = makePrismaForCheckout([baseCartItem()]);
    const service = new OrdersService(prisma, new ShippingQuoteService());

    await expect(
      service.createCheckout(
        'buyer-1',
        baseDto({ shippingStrategy: ShippingPricingStrategy.PROVIDER }),
      ),
    ).rejects.toThrow(BadRequestException);

    expect(prisma.$transaction).not.toHaveBeenCalled();
  });

  it('5. Invalid delivery governorate (ZONE) rejects checkout BEFORE reserving inventory', async () => {
    const { prisma } = makePrismaForCheckout([baseCartItem()]);
    const service = new OrdersService(prisma, new ShippingQuoteService());

    await expect(
      service.createCheckout(
        'buyer-1',
        baseDto({
          shippingStrategy: ShippingPricingStrategy.ZONE,
          address: {
            recipientName: 'Ahmed',
            recipientPhone: '+201001234567',
            governorate: 'UnknownZone',
            city: 'Nowhere',
            streetAddress: '1 St',
          },
        }),
      ),
    ).rejects.toThrow(BadRequestException);

    expect(prisma.$transaction).not.toHaveBeenCalled();
  });

  it('6. Missing item weight for WEIGHT strategy rejects checkout BEFORE reserving inventory', async () => {
    const { prisma } = makePrismaForCheckout([baseCartItem(undefined)]);
    const service = new OrdersService(prisma, new ShippingQuoteService());

    await expect(
      service.createCheckout(
        'buyer-1',
        baseDto({ shippingStrategy: ShippingPricingStrategy.WEIGHT }),
      ),
    ).rejects.toThrow(BadRequestException);

    expect(prisma.$transaction).not.toHaveBeenCalled();
  });

  it('7. Client-supplied shippingAmount / totalAmount cannot override server-calculated Decimal totals', async () => {
    const { prisma } = makePrismaForCheckout([baseCartItem()]);
    const service = new OrdersService(prisma, new ShippingQuoteService());

    const tamperedDto = baseDto({
      shippingAmount: 0,
      totalAmount: 1,
      subtotalAmount: 1,
    });
    const res: any = await service.createCheckout('buyer-1', tamperedDto);

    expect(res.order.subtotalAmount).toBe('1000');
    expect(res.order.shippingAmount).toBe('50');
    expect(res.order.totalAmount).toBe('1050');
  });

  it('8. Transaction failure during checkout propagates so DB rolls back order and inventory', async () => {
    const { prisma } = makePrismaForCheckout([baseCartItem()]);
    prisma.$transaction.mockRejectedValueOnce(new Error('TX_ABORTED'));
    const service = new OrdersService(prisma, new ShippingQuoteService());

    await expect(service.createCheckout('buyer-1', baseDto())).rejects.toThrow(
      'TX_ABORTED',
    );
  });
});
