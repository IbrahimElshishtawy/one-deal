import { ConflictException, ForbiddenException } from '@nestjs/common';
import {
  TransactionFulfillmentStatus,
  UnifiedTransactionStatus,
} from '@prisma/client';
import { FulfillmentService } from './fulfillment.service';

describe('FulfillmentService (Phase 3.3)', () => {
  let service: FulfillmentService;
  let prisma: any;

  const sampleTx = {
    id: 'tx-1',
    buyerUserId: 'buyer-1',
    sellerAccountId: 'acc-1',
  };

  beforeEach(() => {
    prisma = {
      commerceTransaction: { findUnique: jest.fn(), update: jest.fn() },
      accountMember: { findFirst: jest.fn() },
      transactionFulfillment: {
        findUnique: jest.fn(),
        findMany: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
        updateMany: jest.fn(),
      },
      transactionShipment: {
        findUnique: jest.fn(),
        create: jest.fn(),
        updateMany: jest.fn(),
      },
      transactionShipmentEvent: { findUnique: jest.fn(), create: jest.fn() },
      transactionEvent: { create: jest.fn() },
      outboxEvent: { create: jest.fn() },
      $transaction: jest.fn((cb: any) => cb(prisma)),
    };
    service = new FulfillmentService(prisma);
  });

  it('rejects unauthorized buyer attempting to update shipment status', async () => {
    prisma.transactionShipment.findUnique.mockResolvedValue({
      id: 'sh-1',
      status: TransactionFulfillmentStatus.PREPARING,
      fulfillment: { transactionId: 'tx-1' },
    });
    prisma.commerceTransaction.findUnique.mockResolvedValue(sampleTx);

    await expect(
      service.updateShipmentStatus('buyer-1', 'sh-1', {
        status: TransactionFulfillmentStatus.SHIPPED,
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('rejects invalid shipment status transition (DELIVERED -> PREPARING)', async () => {
    prisma.transactionShipment.findUnique.mockResolvedValue({
      id: 'sh-1',
      status: TransactionFulfillmentStatus.DELIVERED,
      fulfillment: { transactionId: 'tx-1' },
    });
    prisma.commerceTransaction.findUnique.mockResolvedValue(sampleTx);
    prisma.accountMember.findFirst.mockResolvedValue({ id: 'mem-1' });

    await expect(
      service.updateShipmentStatus('seller-1', 'sh-1', {
        status: TransactionFulfillmentStatus.PREPARING,
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('deduplicates repeated tracking event by externalEventId', async () => {
    prisma.transactionShipment.findUnique.mockResolvedValue({
      id: 'sh-1',
      status: TransactionFulfillmentStatus.IN_TRANSIT,
      fulfillment: { transactionId: 'tx-1' },
    });
    prisma.commerceTransaction.findUnique.mockResolvedValue(sampleTx);
    prisma.accountMember.findFirst.mockResolvedValue({ id: 'mem-1' });
    prisma.transactionShipmentEvent.findUnique.mockResolvedValue({ id: 'ev-1' });

    const res = await service.updateShipmentStatus('seller-1', 'sh-1', {
      status: TransactionFulfillmentStatus.DELIVERED,
      externalEventId: 'carrier-ev-1',
    });

    expect(res.deduplicated).toBe(true);
    expect(prisma.transactionShipment.updateMany).not.toHaveBeenCalled();
  });

  it('completes transaction when buyer confirms DELIVERED fulfillment', async () => {
    prisma.transactionFulfillment.findUnique.mockResolvedValue({
      id: 'ful-1',
      transactionId: 'tx-1',
      status: TransactionFulfillmentStatus.DELIVERED,
      buyerConfirmedAt: null,
      version: 2,
    });
    prisma.commerceTransaction.findUnique.mockResolvedValue(sampleTx);
    prisma.transactionFulfillment.updateMany.mockResolvedValue({ count: 1 });

    const res = await service.confirmDelivery('buyer-1', 'ful-1');

    expect(res.status).toBe(UnifiedTransactionStatus.COMPLETED);
    expect(prisma.outboxEvent.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ eventType: 'transaction.completed' }),
      }),
    );
  });
});
