import { ConflictException, ForbiddenException } from '@nestjs/common';
import { CancellationRequestStatus, OrderStatus } from '@prisma/client';
import { OrdersService } from './orders.service';

describe('Phase 14 — Inventory Restoration (F-01) & Cancellation Lifecycle (F-07)', () => {
  const makeBaseOrder = (status: OrderStatus = OrderStatus.PENDING_SELLER) => ({
    id: 'order-1',
    buyerUserId: 'buyer-1',
    sellerAccountId: 'seller-acc-1',
    status,
    isHeld: false,
    version: 1,
    inventoryReserved: true,
    inventoryRestoredAt: null,
  });

  it('1. Buyer direct cancellation (PENDING_SELLER) restores reserved stock atomically', async () => {
    const listingUpdate = jest.fn().mockResolvedValue({});
    const orderUpdateMany = jest
      .fn()
      .mockResolvedValueOnce({ count: 1 }) // status -> CANCELLED
      .mockResolvedValueOnce({ count: 1 }); // inventoryRestoredAt claim

    const prisma: any = {
      order: { findFirst: jest.fn().mockResolvedValue(makeBaseOrder()) },
      $transaction: jest.fn(async (fn: any) =>
        fn({
          order: { updateMany: orderUpdateMany },
          orderItem: {
            findMany: jest
              .fn()
              .mockResolvedValue([{ listingId: 'listing-1', quantity: 3 }]),
          },
          listing: { update: listingUpdate },
          orderStatusHistory: { create: jest.fn().mockResolvedValue({}) },
          outboxEvent: { create: jest.fn().mockResolvedValue({}) },
        }),
      ),
    };

    const service = new OrdersService(prisma);
    const res: any = await service.requestCancellationByBuyer(
      'buyer-1',
      'order-1',
      { reason: 'Ordered by mistake' },
    );

    expect(res.mode).toBe('DIRECT_CANCELLED');
    expect(res.inventoryRestored).toBe(true);
    expect(listingUpdate).toHaveBeenCalledWith({
      where: { id: 'listing-1' },
      data: { availableQuantity: { increment: 3 } },
    });
  });

  it('2. Admin cancellation restores stock once and records AdminOrderAction', async () => {
    const listingUpdate = jest.fn().mockResolvedValue({});
    const adminActionCreate = jest.fn().mockResolvedValue({});
    const prisma: any = {
      order: {
        findUnique: jest.fn().mockResolvedValue(makeBaseOrder(OrderStatus.CONFIRMED)),
      },
      $transaction: jest.fn(async (fn: any) =>
        fn({
          order: {
            updateMany: jest
              .fn()
              .mockResolvedValueOnce({ count: 1 })
              .mockResolvedValueOnce({ count: 1 }),
            findUnique: jest.fn().mockResolvedValue({
              id: 'order-1',
              status: OrderStatus.CANCELLED,
            }),
          },
          orderItem: {
            findMany: jest
              .fn()
              .mockResolvedValue([{ listingId: 'listing-2', quantity: 2 }]),
          },
          listing: { update: listingUpdate },
          orderStatusHistory: { create: jest.fn().mockResolvedValue({}) },
          adminOrderAction: { create: adminActionCreate },
          outboxEvent: { create: jest.fn().mockResolvedValue({}) },
        }),
      ),
    };

    const service = new OrdersService(prisma);
    const res = await service.cancelOrderByAdmin('staff-ops-1', 'order-1', {
      reason: 'Operational cancellation',
    });

    expect(res?.status).toBe(OrderStatus.CANCELLED);
    expect(listingUpdate).toHaveBeenCalledTimes(1);
    expect(adminActionCreate).toHaveBeenCalledTimes(1);
  });

  it('3. Seller rejection (PENDING_SELLER -> REJECTED) restores stock once', async () => {
    const listingUpdate = jest.fn().mockResolvedValue({});
    const prisma: any = {
      order: { findUnique: jest.fn().mockResolvedValue(makeBaseOrder()) },
      account: { findFirst: jest.fn().mockResolvedValue({ id: 'seller-acc-1' }) },
      $transaction: jest.fn(async (fn: any) =>
        fn({
          order: {
            updateMany: jest
              .fn()
              .mockResolvedValueOnce({ count: 1 })
              .mockResolvedValueOnce({ count: 1 }),
            findUnique: jest.fn().mockResolvedValue({
              id: 'order-1',
              status: OrderStatus.REJECTED,
            }),
          },
          orderItem: {
            findMany: jest
              .fn()
              .mockResolvedValue([{ listingId: 'listing-1', quantity: 4 }]),
          },
          listing: { update: listingUpdate },
          orderStatusHistory: { create: jest.fn().mockResolvedValue({}) },
          outboxEvent: { create: jest.fn().mockResolvedValue({}) },
        }),
      ),
    };

    const service = new OrdersService(prisma);
    const res = await service.transitionOrderBySeller('seller-1', 'order-1', {
      toStatus: OrderStatus.REJECTED,
      reason: 'Out of stock in branch',
    });

    expect(res?.status).toBe(OrderStatus.REJECTED);
    expect(listingUpdate).toHaveBeenCalledWith({
      where: { id: 'listing-1' },
      data: { availableQuantity: { increment: 4 } },
    });
  });

  it('4. Approved cancellation request execution restores stock and marks EXECUTED', async () => {
    const listingUpdate = jest.fn().mockResolvedValue({});
    const prisma: any = {
      order: {
        findUnique: jest.fn().mockResolvedValue(makeBaseOrder(OrderStatus.CONFIRMED)),
      },
      account: { findFirst: jest.fn().mockResolvedValue({ id: 'seller-acc-1' }) },
      orderCancellationRequest: {
        findFirst: jest.fn().mockResolvedValue({
          id: 'req-1',
          orderId: 'order-1',
          status: CancellationRequestStatus.REQUESTED,
          reason: 'Need to cancel',
        }),
      },
      $transaction: jest.fn(async (fn: any) =>
        fn({
          orderCancellationRequest: {
            updateMany: jest.fn().mockResolvedValue({ count: 1 }),
          },
          order: {
            updateMany: jest
              .fn()
              .mockResolvedValueOnce({ count: 1 })
              .mockResolvedValueOnce({ count: 1 }),
          },
          orderItem: {
            findMany: jest
              .fn()
              .mockResolvedValue([{ listingId: 'listing-1', quantity: 2 }]),
          },
          listing: { update: listingUpdate },
          orderStatusHistory: { create: jest.fn().mockResolvedValue({}) },
          outboxEvent: { create: jest.fn().mockResolvedValue({}) },
        }),
      ),
    };

    const service = new OrdersService(prisma);
    const res = await service.decideCancellationRequestBySeller(
      'seller-1',
      'order-1',
      'req-1',
      { decision: 'APPROVE', note: 'Approved before packing' },
    );

    expect(res.status).toBe(CancellationRequestStatus.EXECUTED);
    expect(res.inventoryRestored).toBe(true);
    expect(listingUpdate).toHaveBeenCalledTimes(1);
  });

  it('5. Idempotent guard prevents double-restoration if inventoryRestoredAt was already claimed', async () => {
    const listingUpdate = jest.fn().mockResolvedValue({});
    const prisma: any = {
      order: { findFirst: jest.fn().mockResolvedValue(makeBaseOrder()) },
      $transaction: jest.fn(async (fn: any) =>
        fn({
          order: {
            updateMany: jest
              .fn()
              .mockResolvedValueOnce({ count: 1 }) // status update
              .mockResolvedValueOnce({ count: 0 }), // already restored!
          },
          orderItem: { findMany: jest.fn() },
          listing: { update: listingUpdate },
          orderStatusHistory: { create: jest.fn().mockResolvedValue({}) },
          outboxEvent: { create: jest.fn().mockResolvedValue({}) },
        }),
      ),
    };

    const service = new OrdersService(prisma);
    const res: any = await service.requestCancellationByBuyer(
      'buyer-1',
      'order-1',
      { reason: 'Retry' },
    );

    expect(res.inventoryRestored).toBe(false);
    expect(listingUpdate).not.toHaveBeenCalled();
  });

  it('6. Concurrent cancellation request decision throws ConflictException and never restores stock', async () => {
    const listingUpdate = jest.fn();
    const prisma: any = {
      order: {
        findUnique: jest.fn().mockResolvedValue(makeBaseOrder(OrderStatus.CONFIRMED)),
      },
      orderCancellationRequest: {
        findFirst: jest.fn().mockResolvedValue({
          id: 'req-1',
          orderId: 'order-1',
          status: CancellationRequestStatus.REQUESTED,
          reason: 'Cancel',
        }),
      },
      $transaction: jest.fn(async (fn: any) =>
        fn({
          orderCancellationRequest: {
            updateMany: jest.fn().mockResolvedValue({ count: 0 }),
          },
          listing: { update: listingUpdate },
        }),
      ),
    };

    const service = new OrdersService(prisma);
    await expect(
      service.decideCancellationRequestByAdmin('staff-1', 'order-1', 'req-1', {
        decision: 'APPROVE',
      }),
    ).rejects.toThrow(ConflictException);
    expect(listingUpdate).not.toHaveBeenCalled();
  });

  it('7. Rejected cancellation request does NOT restore stock or cancel order', async () => {
    const listingUpdate = jest.fn();
    const orderUpdateMany = jest.fn();
    const prisma: any = {
      order: {
        findUnique: jest.fn().mockResolvedValue(makeBaseOrder(OrderStatus.PROCESSING)),
      },
      account: { findFirst: jest.fn().mockResolvedValue({ id: 'seller-acc-1' }) },
      orderCancellationRequest: {
        findFirst: jest.fn().mockResolvedValue({
          id: 'req-2',
          orderId: 'order-1',
          status: CancellationRequestStatus.REQUESTED,
          reason: 'Cancel',
        }),
      },
      $transaction: jest.fn(async (fn: any) =>
        fn({
          orderCancellationRequest: {
            updateMany: jest.fn().mockResolvedValue({ count: 1 }),
          },
          order: { updateMany: orderUpdateMany },
          listing: { update: listingUpdate },
          outboxEvent: { create: jest.fn().mockResolvedValue({}) },
        }),
      ),
    };

    const service = new OrdersService(prisma);
    const res = await service.decideCancellationRequestBySeller(
      'seller-1',
      'order-1',
      'req-2',
      { decision: 'REJECT', note: 'Already packed for carrier' },
    );

    expect(res.status).toBe(CancellationRequestStatus.REJECTED);
    expect(res.inventoryRestored).toBe(false);
    expect(orderUpdateMany).not.toHaveBeenCalled();
    expect(listingUpdate).not.toHaveBeenCalled();
  });

  it('8. Unauthorized seller cannot decide another seller cancellation request (BOLA)', async () => {
    const prisma: any = {
      order: {
        findUnique: jest.fn().mockResolvedValue(makeBaseOrder(OrderStatus.CONFIRMED)),
      },
      account: { findFirst: jest.fn().mockResolvedValue(null) },
    };

    const service = new OrdersService(prisma);
    await expect(
      service.decideCancellationRequestBySeller(
        'attacker-user',
        'order-1',
        'req-1',
        { decision: 'APPROVE' },
      ),
    ).rejects.toThrow(ForbiddenException);
  });

  it('9. Transaction failure during stock restoration propagates so DB rolls back atomically', async () => {
    const prisma: any = {
      order: { findFirst: jest.fn().mockResolvedValue(makeBaseOrder()) },
      $transaction: jest.fn(async (fn: any) =>
        fn({
          order: {
            updateMany: jest
              .fn()
              .mockResolvedValueOnce({ count: 1 })
              .mockResolvedValueOnce({ count: 1 }),
          },
          orderItem: {
            findMany: jest
              .fn()
              .mockResolvedValue([{ listingId: 'listing-1', quantity: 2 }]),
          },
          listing: {
            update: jest.fn().mockRejectedValue(new Error('DB_WRITE_FAILED')),
          },
        }),
      ),
    };

    const service = new OrdersService(prisma);
    await expect(
      service.requestCancellationByBuyer('buyer-1', 'order-1', {
        reason: 'Rollback test',
      }),
    ).rejects.toThrow('DB_WRITE_FAILED');
  });
});
