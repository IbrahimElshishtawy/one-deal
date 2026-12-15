import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import { OrderPaymentMethod, OrderPaymentStatus, OrderStatus } from '@prisma/client';
import { OrdersService } from './orders.service';

describe('OrdersService (Phase 5 Vertical Slice)', () => {
  const makePrismaMock = () => ({
    checkoutAttempt: { findUnique: jest.fn(), create: jest.fn() },
    account: { findUnique: jest.fn(), findFirst: jest.fn() },
    cartItem: { findMany: jest.fn(), deleteMany: jest.fn() },
    listing: { updateMany: jest.fn() },
    order: { findUnique: jest.fn(), findFirst: jest.fn(), findMany: jest.fn(), create: jest.fn(), update: jest.fn(), updateMany: jest.fn() },
    orderPayment: { findFirst: jest.fn(), findUnique: jest.fn(), updateMany: jest.fn() },
    orderStatusHistory: { create: jest.fn() },
    orderCancellationRequest: { create: jest.fn() },
    $transaction: jest.fn(),
  });

  const baseDto = {
    sellerAccountId: '11111111-1111-1111-1111-111111111111',
    idempotencyKey: 'idem-key-001',
    paymentMethod: OrderPaymentMethod.BANK_TRANSFER,
    address: {
      recipientName: 'Ahmed Ali',
      recipientPhone: '+201001234567',
      governorate: 'Cairo',
      city: 'Nasr City',
      streetAddress: '10 Abbas El Akkad St',
    },
  };

  it('rejects reusing an idempotency key with a different payload', async () => {
    const prisma = makePrismaMock();
    prisma.checkoutAttempt.findUnique.mockResolvedValue({
      id: 'attempt-1',
      requestHash: 'different-hash',
      order: { id: 'order-1' },
    });

    const service = new OrdersService(prisma as any);
    await expect(service.createCheckout('buyer-1', baseDto)).rejects.toThrow(
      ConflictException,
    );
  });

  it('rejects checkout if seller is not approved', async () => {
    const prisma = makePrismaMock();
    prisma.checkoutAttempt.findUnique.mockResolvedValue(null);
    prisma.account.findUnique.mockResolvedValue({
      id: baseDto.sellerAccountId,
      verificationStatus: 'pending',
      ownerUserId: 'seller-owner-1',
    });

    const service = new OrdersService(prisma as any);
    await expect(service.createCheckout('buyer-1', baseDto)).rejects.toThrow(
      BadRequestException,
    );
  });

  it('transitions manual transfer proof to AWAITING_VERIFICATION (never PAID)', async () => {
    const prisma = makePrismaMock();
    prisma.orderPayment.findFirst.mockResolvedValue({
      id: 'pay-1',
      orderId: 'order-1',
      buyerUserId: 'buyer-1',
      method: OrderPaymentMethod.BANK_TRANSFER,
      status: OrderPaymentStatus.PENDING,
      version: 1,
    });
    prisma.$transaction.mockImplementation(async (fn: any) =>
      fn({
        orderPayment: {
          updateMany: jest.fn().mockResolvedValue({ count: 1 }),
          findUnique: jest.fn().mockResolvedValue({
            id: 'pay-1',
            status: OrderPaymentStatus.AWAITING_VERIFICATION,
          }),
        },
        order: { update: jest.fn().mockResolvedValue({}) },
      }),
    );

    const service = new OrdersService(prisma as any);
    const updated = await service.submitTransferProof('buyer-1', 'order-1', {
      transferProofStorageKey: 'private/proofs/receipt-1.jpg',
      transferReference: 'TXN-9988',
    });

    expect(updated?.status).toBe(OrderPaymentStatus.AWAITING_VERIFICATION);
    expect(updated?.status).not.toBe(OrderPaymentStatus.PAID);
  });

  it('blocks unauthorized seller from transitioning another seller order (BOLA/IDOR)', async () => {
    const prisma = makePrismaMock();
    prisma.order.findUnique.mockResolvedValue({
      id: 'order-1',
      sellerAccountId: 'seller-acc-1',
      status: OrderStatus.PENDING_SELLER,
      isHeld: false,
      version: 1,
    });
    prisma.account.findFirst.mockResolvedValue(null);

    const service = new OrdersService(prisma as any);
    await expect(
      service.transitionOrderBySeller('attacker-user', 'order-1', {
        toStatus: OrderStatus.CONFIRMED,
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('blocks standard cancellation when order is already SHIPPED (Cancellation Rules 2.4)', async () => {
    const prisma = makePrismaMock();
    prisma.order.findFirst.mockResolvedValue({
      id: 'order-1',
      buyerUserId: 'buyer-1',
      status: OrderStatus.SHIPPED,
    });

    const service = new OrdersService(prisma as any);
    await expect(
      service.requestCancellationByBuyer('buyer-1', 'order-1', {
        reason: 'Changed my mind',
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('allows admin with payments.review to approve AWAITING_VERIFICATION transfer and records AdminOrderAction', async () => {
    const prisma = makePrismaMock();
    prisma.orderPayment.findFirst.mockResolvedValue({
      id: 'pay-2',
      orderId: 'order-2',
      status: OrderPaymentStatus.AWAITING_VERIFICATION,
      version: 2,
    });
    const adminActionCreate = jest.fn().mockResolvedValue({});
    prisma.$transaction.mockImplementation(async (fn: any) =>
      fn({
        orderPayment: {
          updateMany: jest.fn().mockResolvedValue({ count: 1 }),
          findUnique: jest.fn().mockResolvedValue({
            id: 'pay-2',
            status: OrderPaymentStatus.PAID,
          }),
        },
        order: { update: jest.fn().mockResolvedValue({}) },
        adminOrderAction: { create: adminActionCreate },
      }),
    );

    const service = new OrdersService(prisma as any);
    const result = await service.reviewPaymentByAdmin('staff-finance-1', 'order-2', {
      decision: 'APPROVE',
      note: 'Bank statement matched',
    });

    expect(result?.status).toBe(OrderPaymentStatus.PAID);
    expect(adminActionCreate).toHaveBeenCalledTimes(1);
  });

  it('rejects over-refund exceeding captured payment amount', async () => {
    const prisma = makePrismaMock();
    prisma.orderPayment.findFirst.mockResolvedValue({
      id: 'pay-3',
      orderId: 'order-3',
      status: OrderPaymentStatus.PAID,
      amount: '500.00',
      currency: 'EGP',
      version: 1,
    });

    const service = new OrdersService(prisma as any);
    await expect(
      service.refundPaymentByAdmin('staff-finance-1', 'order-3', {
        amount: 600,
        reason: 'Over-refund attempt',
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('executes partial refund against PAID payment and records AdminOrderAction', async () => {
    const prisma = makePrismaMock();
    prisma.orderPayment.findFirst.mockResolvedValue({
      id: 'pay-4',
      orderId: 'order-4',
      status: OrderPaymentStatus.PAID,
      amount: '500.00',
      currency: 'EGP',
      version: 1,
    });
    const adminActionCreate = jest.fn().mockResolvedValue({});
    const outboxCreate = jest.fn().mockResolvedValue({});
    prisma.$transaction.mockImplementation(async (fn: any) =>
      fn({
        orderPayment: {
          updateMany: jest.fn().mockResolvedValue({ count: 1 }),
          findUnique: jest.fn().mockResolvedValue({
            id: 'pay-4',
            status: OrderPaymentStatus.PARTIALLY_REFUNDED,
          }),
        },
        order: { update: jest.fn().mockResolvedValue({}) },
        adminOrderAction: { create: adminActionCreate },
        outboxEvent: { create: outboxCreate },
      }),
    );

    const service = new OrdersService(prisma as any);
    const result = await service.refundPaymentByAdmin('staff-finance-1', 'order-4', {
      amount: 200,
      reason: 'Damaged item partial refund',
    });

    expect(result?.status).toBe(OrderPaymentStatus.PARTIALLY_REFUNDED);
    expect(adminActionCreate).toHaveBeenCalledTimes(1);
    expect(outboxCreate).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          aggregateType: 'order_payment',
          eventType: 'ORDER_PAYMENT_REFUNDED',
          status: 'PENDING',
        }),
      }),
    );
  });
});
