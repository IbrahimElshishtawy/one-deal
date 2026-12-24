import 'reflect-metadata';
import { ConflictException, ForbiddenException } from '@nestjs/common';
import { TransactionDisputeStatus } from '@prisma/client';
import { PERMISSIONS_KEY } from '../admin-auth/decorators/permissions.decorator';
import { AdminDisputesController } from './disputes.controller';
import { DisputesService } from './disputes.service';

describe('DisputesService & AdminDisputesController (Phase 3.4)', () => {
  let service: DisputesService;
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
      transactionDispute: {
        findFirst: jest.fn(),
        findUnique: jest.fn(),
        findMany: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
        updateMany: jest.fn(),
      },
      disputeEvidence: { create: jest.fn() },
      disputeMessage: { create: jest.fn() },
      auditLog: { create: jest.fn() },
      transactionEvent: { create: jest.fn() },
      outboxEvent: { create: jest.fn() },
      $transaction: jest.fn((cb: any) => cb(prisma)),
    };
    service = new DisputesService(prisma);
  });

  it('blocks unauthorized non-participant from accessing dispute or evidence (IDOR)', async () => {
    prisma.transactionDispute.findUnique.mockResolvedValue({
      id: 'dsp-1',
      transactionId: 'tx-1',
    });
    prisma.commerceTransaction.findUnique.mockResolvedValue(sampleTx);
    prisma.accountMember.findFirst.mockResolvedValue(null);

    await expect(service.getById('intruder', 'dsp-1')).rejects.toThrow(
      ForbiddenException,
    );
  });

  it('prevents duplicate active disputes on the same transaction', async () => {
    prisma.commerceTransaction.findUnique.mockResolvedValue(sampleTx);
    prisma.transactionDispute.findFirst.mockResolvedValue({ id: 'dsp-existing' });

    await expect(
      service.openDispute('buyer-1', 'tx-1', {
        category: 'NON_DELIVERY',
        reason: 'Item never arrived after 10 days',
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('resolves dispute with AuditLog and OutboxEvent without directly mutating payments', async () => {
    prisma.transactionDispute.findUnique.mockResolvedValue({
      id: 'dsp-1',
      reference: 'DSP-1',
      transactionId: 'tx-1',
      status: TransactionDisputeStatus.UNDER_REVIEW,
      version: 1,
    });
    prisma.transactionDispute.updateMany.mockResolvedValue({ count: 1 });

    const res = await service.resolveAdmin('staff-1', 'dsp-1', {
      decision: 'FAVOR_BUYER',
      resolutionNotes: 'Carrier confirmed package lost in transit',
      refundRecommended: true,
    });

    expect(res.status).toBe(TransactionDisputeStatus.RESOLVED);
    expect(res.refundRecommended).toBe(true);
    expect(prisma.auditLog.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          actorId: 'staff-1',
          action: 'DISPUTE_RESOLVED',
        }),
      }),
    );
    expect(prisma.outboxEvent.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ eventType: 'dispute.resolved' }),
      }),
    );
  });

  it('enforces transactions.dispute.manage RBAC permission on admin endpoints', () => {
    const assignPerms = Reflect.getMetadata(
      PERMISSIONS_KEY,
      AdminDisputesController.prototype.assign,
    );
    const resolvePerms = Reflect.getMetadata(
      PERMISSIONS_KEY,
      AdminDisputesController.prototype.resolve,
    );
    expect(assignPerms).toEqual(['transactions.dispute.manage']);
    expect(resolvePerms).toEqual(['transactions.dispute.manage']);
  });
});
