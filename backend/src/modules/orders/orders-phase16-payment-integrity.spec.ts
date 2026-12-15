import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import {
  OrderPaymentMethod,
  OrderPaymentStatus,
  OrderRefundStatus,
} from '@prisma/client';
import { OrderOutboxService } from './services/order-outbox.service';
import { OrderPaymentsService } from './services/order-payments.service';

describe('Phase 16 — Payments & Financial Integrity (F-05 + F-06 + Review History + COD)', () => {
  const outbox = new OrderOutboxService();

  it('1. Admin approval appends immutable OrderPaymentReview and emits outbox event', async () => {
    const reviewCreate = jest.fn().mockResolvedValue({ id: 'rev-1' });
    const outboxCreate = jest.fn().mockResolvedValue({});
    const prisma: any = {
      orderPayment: {
        findFirst: jest.fn().mockResolvedValue({
          id: 'pay-1',
          orderId: 'order-1',
          status: OrderPaymentStatus.AWAITING_VERIFICATION,
          version: 1,
        }),
      },
      $transaction: jest.fn(async (fn: any) =>
        fn({
          orderPayment: {
            updateMany: jest.fn().mockResolvedValue({ count: 1 }),
            findUnique: jest.fn().mockResolvedValue({
              id: 'pay-1',
              status: OrderPaymentStatus.PAID,
            }),
          },
          orderPaymentReview: { create: reviewCreate },
          order: { update: jest.fn().mockResolvedValue({}) },
          adminOrderAction: { create: jest.fn().mockResolvedValue({}) },
          outboxEvent: { create: outboxCreate },
        }),
      ),
    };

    const service = new OrderPaymentsService(prisma, outbox);
    const res = await service.reviewPaymentByAdmin('staff-fin-1', 'order-1', {
      decision: 'APPROVE',
      note: 'Bank slip verified',
    });

    expect(res?.status).toBe(OrderPaymentStatus.PAID);
    expect(reviewCreate).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          paymentId: 'pay-1',
          decision: 'APPROVE',
          previousStatus: OrderPaymentStatus.AWAITING_VERIFICATION,
          newStatus: OrderPaymentStatus.PAID,
          paymentVersion: 2,
        }),
      }),
    );
    expect(outboxCreate).toHaveBeenCalledTimes(1);
  });

  it('2. Concurrent conflicting payment review throws ConflictException', async () => {
    const prisma: any = {
      orderPayment: {
        findFirst: jest.fn().mockResolvedValue({
          id: 'pay-1',
          orderId: 'order-1',
          status: OrderPaymentStatus.AWAITING_VERIFICATION,
          version: 1,
        }),
      },
      $transaction: jest.fn(async (fn: any) =>
        fn({
          orderPayment: {
            updateMany: jest.fn().mockResolvedValue({ count: 0 }),
          },
        }),
      ),
    };

    const service = new OrderPaymentsService(prisma, outbox);
    await expect(
      service.reviewPaymentByAdmin('staff-fin-1', 'order-1', {
        decision: 'REJECT',
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('3. Unauthorized seller cannot review another seller payment (BOLA)', async () => {
    const prisma: any = {
      order: {
        findUnique: jest.fn().mockResolvedValue({
          id: 'order-1',
          sellerAccountId: 'seller-acc-1',
        }),
      },
      account: { findFirst: jest.fn().mockResolvedValue(null) },
    };

    const service = new OrderPaymentsService(prisma, outbox);
    await expect(
      service.reviewTransferBySeller('attacker-1', 'order-1', {
        decision: 'APPROVE',
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('4. Multiple partial refunds account for prior COMPLETED + PENDING refunds and block over-refund', async () => {
    const prisma: any = {
      orderPayment: {
        findFirst: jest.fn().mockResolvedValue({
          id: 'pay-2',
          orderId: 'order-2',
          status: OrderPaymentStatus.PARTIALLY_REFUNDED,
          amount: '500.00',
          currency: 'EGP',
          version: 2,
        }),
      },
      orderRefund: { findUnique: jest.fn().mockResolvedValue(null) },
      $transaction: jest.fn(async (fn: any) =>
        fn({
          orderRefund: {
            findMany: jest
              .fn()
              .mockResolvedValue([{ amount: '300.00' }, { amount: '150.00' }]),
          },
        }),
      ),
    };

    const service = new OrderPaymentsService(prisma, outbox);
    await expect(
      service.refundPaymentByAdmin('staff-fin-1', 'order-2', {
        amount: 100, // remaining is only 50!
        reason: 'Second partial refund',
        idempotencyKey: 'ref-key-2',
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('5. Duplicate refund idempotency key replays safely; same key with different payload throws ConflictException', async () => {
    const existingRefund = {
      id: 'refund-1',
      orderId: 'order-3',
      amount: '100.00',
      status: OrderRefundStatus.COMPLETED,
      requestHash: 'different-hash-value',
    };
    const prisma: any = {
      orderPayment: {
        findFirst: jest.fn().mockResolvedValue({
          id: 'pay-3',
          orderId: 'order-3',
          status: OrderPaymentStatus.PAID,
          amount: '500.00',
          currency: 'EGP',
          version: 1,
        }),
      },
      orderRefund: {
        findUnique: jest.fn().mockResolvedValue(existingRefund),
      },
    };

    const service = new OrderPaymentsService(prisma, outbox);
    await expect(
      service.refundPaymentByAdmin('staff-fin-1', 'order-3', {
        amount: 200,
        reason: 'Tampered payload',
        idempotencyKey: 'ref-key-dup',
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('6. Currency mismatch on refund is rejected with BadRequestException', async () => {
    const prisma: any = {
      orderPayment: {
        findFirst: jest.fn().mockResolvedValue({
          id: 'pay-3',
          orderId: 'order-3',
          status: OrderPaymentStatus.PAID,
          amount: '500.00',
          currency: 'EGP',
          version: 1,
        }),
      },
    };

    const service = new OrderPaymentsService(prisma, outbox);
    await expect(
      service.refundPaymentByAdmin('staff-fin-1', 'order-3', {
        amount: 100,
        currency: 'USD',
        reason: 'Wrong currency',
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('7. COD collection confirms cash receipt once, emits ORDER_COD_COLLECTED, and blocks duplicate confirmation', async () => {
    const outboxCreate = jest.fn().mockResolvedValue({});
    const prisma: any = {
      orderPayment: {
        findFirst: jest.fn().mockResolvedValue({
          id: 'pay-cod-1',
          orderId: 'order-cod-1',
          method: OrderPaymentMethod.CASH_ON_DELIVERY,
          status: OrderPaymentStatus.PENDING,
          codCollectedAt: null,
          version: 1,
        }),
      },
      $transaction: jest.fn(async (fn: any) =>
        fn({
          orderPayment: {
            updateMany: jest.fn().mockResolvedValue({ count: 1 }),
            findUnique: jest.fn().mockResolvedValue({
              id: 'pay-cod-1',
              status: OrderPaymentStatus.PAID,
              codCollectedAt: new Date(),
            }),
          },
          order: { update: jest.fn().mockResolvedValue({}) },
          adminOrderAction: { create: jest.fn().mockResolvedValue({}) },
          outboxEvent: { create: outboxCreate },
        }),
      ),
    };

    const service = new OrderPaymentsService(prisma, outbox);
    const res = await service.confirmCodCollectionByAdmin(
      'staff-fin-1',
      'order-cod-1',
      { note: 'Courier remitted cash' },
    );
    expect(res?.status).toBe(OrderPaymentStatus.PAID);
    expect(outboxCreate).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ eventType: 'ORDER_COD_COLLECTED' }),
      }),
    );

    // Duplicate collection attempt must fail
    prisma.orderPayment.findFirst.mockResolvedValue({
      id: 'pay-cod-1',
      orderId: 'order-cod-1',
      method: OrderPaymentMethod.CASH_ON_DELIVERY,
      status: OrderPaymentStatus.PAID,
      codCollectedAt: new Date(),
      version: 2,
    });
    await expect(
      service.confirmCodCollectionByAdmin('staff-fin-1', 'order-cod-1', {}),
    ).rejects.toThrow(ConflictException);
  });
});
