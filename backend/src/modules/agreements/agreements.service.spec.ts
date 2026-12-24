import { ConflictException, ForbiddenException } from '@nestjs/common';
import { AgreementStatus, Prisma } from '@prisma/client';
import { AgreementsService } from './agreements.service';

describe('AgreementsService (Phase 3.1)', () => {
  let service: AgreementsService;
  let prisma: any;

  const sampleTx = {
    id: 'tx-1',
    buyerUserId: 'buyer-1',
    sellerAccountId: 'acc-1',
    acceptedOfferId: 'off-1',
  };

  beforeEach(() => {
    prisma = {
      commerceTransaction: {
        findUnique: jest.fn(),
        update: jest.fn(),
      },
      accountMember: { findFirst: jest.fn() },
      offer: { findUnique: jest.fn() },
      transactionAgreement: {
        findUnique: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
        updateMany: jest.fn(),
      },
      agreementVersion: { create: jest.fn() },
      agreementAcceptance: {
        create: jest.fn(),
        findMany: jest.fn(),
      },
      transactionEvent: { create: jest.fn() },
      outboxEvent: { create: jest.fn() },
      $transaction: jest.fn((cb: any) => cb(prisma)),
    };
    service = new AgreementsService(prisma);
  });

  it('blocks unauthorized non-participant from accessing agreement (IDOR)', async () => {
    prisma.commerceTransaction.findUnique.mockResolvedValue(sampleTx);
    prisma.accountMember.findFirst.mockResolvedValue(null);

    await expect(service.getAgreement('intruder', 'tx-1')).rejects.toThrow(
      ForbiddenException,
    );
  });

  it('rejects revision of an immutable CONFIRMED agreement', async () => {
    prisma.commerceTransaction.findUnique.mockResolvedValue(sampleTx);
    prisma.transactionAgreement.findUnique.mockResolvedValue({
      id: 'ag-1',
      status: AgreementStatus.CONFIRMED,
      currentVersionNumber: 1,
      version: 2,
      versions: [],
    });

    await expect(
      service.reviseAgreement('buyer-1', 'tx-1', {
        expectedVersion: 2,
        revisionReason: 'Attempt silent edit',
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('rejects concurrent revision conflict when expectedVersion does not match', async () => {
    prisma.commerceTransaction.findUnique.mockResolvedValue(sampleTx);
    prisma.transactionAgreement.findUnique.mockResolvedValue({
      id: 'ag-1',
      status: AgreementStatus.PENDING_ACCEPTANCE,
      currentVersionNumber: 1,
      currency: 'EGP',
      totalAmount: new Prisma.Decimal(1000),
      version: 2,
      versions: [{ itemsSnapshot: [] }],
    });
    prisma.transactionAgreement.updateMany.mockResolvedValue({ count: 0 });

    await expect(
      service.reviseAgreement('buyer-1', 'tx-1', {
        expectedVersion: 1,
        revisionReason: 'Stale revision attempt',
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('rejects duplicate acceptance by the same party on the same version', async () => {
    prisma.commerceTransaction.findUnique.mockResolvedValue(sampleTx);
    prisma.transactionAgreement.findUnique.mockResolvedValue({
      id: 'ag-1',
      status: AgreementStatus.PENDING_ACCEPTANCE,
      currentVersionNumber: 1,
      versions: [{ versionNumber: 1 }],
      acceptances: [{ versionNumber: 1, actorRole: 'BUYER' }],
    });

    await expect(
      service.acceptAgreement('buyer-1', 'tx-1', { versionNumber: 1 }),
    ).rejects.toThrow(ConflictException);
  });

  it('finalizes agreement with immutable snapshot when both BUYER and SELLER accept', async () => {
    prisma.commerceTransaction.findUnique.mockResolvedValue(sampleTx);
    prisma.accountMember.findFirst.mockResolvedValue({ id: 'mem-1' });
    prisma.transactionAgreement.findUnique.mockResolvedValue({
      id: 'ag-1',
      status: AgreementStatus.PENDING_ACCEPTANCE,
      currentVersionNumber: 1,
      currency: 'EGP',
      totalAmount: new Prisma.Decimal(1500),
      versions: [{ versionNumber: 1, itemsSnapshot: [] }],
      acceptances: [{ versionNumber: 1, actorRole: 'BUYER', actorUserId: 'buyer-1' }],
    });
    prisma.agreementAcceptance.findMany.mockResolvedValue([
      { versionNumber: 1, actorRole: 'BUYER', actorUserId: 'buyer-1', acceptedAt: new Date() },
      { versionNumber: 1, actorRole: 'SELLER', actorUserId: 'seller-1', acceptedAt: new Date() },
    ]);

    const res = await service.acceptAgreement('seller-1', 'tx-1', {
      versionNumber: 1,
    });

    expect(res.finalized).toBe(true);
    expect(res.status).toBe(AgreementStatus.CONFIRMED);
    expect(prisma.transactionAgreement.update).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          status: AgreementStatus.CONFIRMED,
          finalizedSnapshot: expect.any(Object),
        }),
      }),
    );
    expect(prisma.outboxEvent.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ eventType: 'agreement.confirmed' }),
      }),
    );
  });
});
