import { ConflictException, ForbiddenException } from '@nestjs/common';
import {
  BuyerRequestAcceptanceMode,
  BuyerRequestStatus,
  OfferStatus,
  UnifiedTransactionStatus,
} from '@prisma/client';
import { OffersService } from './offers.service';

describe('OffersService (Security & Concurrency)', () => {
  let service: OffersService;
  let prisma: any;
  let workflows: any;

  beforeEach(() => {
    prisma = {
      accountMember: { findFirst: jest.fn() },
      buyerRequest: {
        findUnique: jest.fn(),
        update: jest.fn(),
        updateMany: jest.fn(),
      },
      offer: {
        findUnique: jest.fn(),
        findMany: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
        updateMany: jest.fn(),
      },
      negotiationThread: {
        upsert: jest.fn(),
        findUnique: jest.fn(),
      },
      negotiationMessage: { create: jest.fn() },
      commerceTransaction: { create: jest.fn(), update: jest.fn() },
      transactionParticipant: { createMany: jest.fn() },
      transactionEvent: { create: jest.fn() },
      outboxEvent: { create: jest.fn() },
      $transaction: jest.fn((cb: any) => cb(prisma)),
    };
    workflows = {
      getActiveWorkflow: jest.fn().mockResolvedValue({
        id: 'wf-ver-1',
        steps: [
          {
            stepKey: 'agreement',
            mappedMainStatus: UnifiedTransactionStatus.AGREEMENT_PENDING,
          },
        ],
      }),
    };
    service = new OffersService(prisma, workflows);
  });

  it('blocks unauthorized non-participant from viewing an offer (IDOR)', async () => {
    prisma.offer.findUnique.mockResolvedValue({
      id: 'off-1',
      buyerUserId: 'buyer-1',
      sellerAccountId: 'acc-1',
    });
    prisma.accountMember.findFirst.mockResolvedValue(null);

    await expect(service.getOfferById('intruder', 'off-1')).rejects.toThrow(
      ForbiddenException,
    );
  });

  it('prevents proposer from accepting their own offer', async () => {
    prisma.offer.findUnique.mockResolvedValue({
      id: 'off-1',
      buyerUserId: 'buyer-1',
      sellerAccountId: 'acc-1',
      proposerUserId: 'seller-user-1',
      status: OfferStatus.SUBMITTED,
      version: 1,
    });
    prisma.accountMember.findFirst.mockResolvedValue({ id: 'mem-1' });

    await expect(service.acceptOffer('seller-user-1', 'off-1')).rejects.toThrow(
      ForbiddenException,
    );
  });

  it('rejects concurrent exclusive offer acceptance when BuyerRequest lock fails', async () => {
    prisma.offer.findUnique.mockResolvedValue({
      id: 'off-2',
      reference: 'OF-2',
      buyerRequestId: 'br-1',
      buyerUserId: 'buyer-1',
      sellerAccountId: 'acc-2',
      proposerRole: 'SELLER',
      proposerUserId: 'seller-2',
      totalAmount: 1000,
      status: OfferStatus.SUBMITTED,
      version: 1,
    });
    prisma.offer.updateMany.mockResolvedValueOnce({ count: 1 });
    prisma.buyerRequest.findUnique.mockResolvedValue({
      id: 'br-1',
      sectionSlug: 'cars',
      acceptanceMode: BuyerRequestAcceptanceMode.EXCLUSIVE,
      version: 1,
      status: BuyerRequestStatus.RECEIVING_OFFERS,
    });
    // Simulates competing offer already won the exclusive lock
    prisma.buyerRequest.updateMany.mockResolvedValueOnce({ count: 0 });

    await expect(service.acceptOffer('buyer-1', 'off-2')).rejects.toThrow(
      ConflictException,
    );
    expect(prisma.commerceTransaction.create).not.toHaveBeenCalled();
  });

  it('creates immutable versioned counter-offer without overwriting prior offer', async () => {
    prisma.offer.findUnique.mockResolvedValue({
      id: 'off-1',
      buyerRequestId: 'br-1',
      buyerUserId: 'buyer-1',
      sellerAccountId: 'acc-1',
      proposerRole: 'SELLER',
      proposerUserId: 'seller-1',
      offerVersion: 1,
      deliveryFee: 50,
      currency: 'EGP',
      status: OfferStatus.SUBMITTED,
      version: 1,
    });
    prisma.offer.updateMany.mockResolvedValue({ count: 1 });
    prisma.offer.create.mockResolvedValue({
      id: 'off-2',
      parentOfferId: 'off-1',
      offerVersion: 2,
      status: OfferStatus.SUBMITTED,
    });
    prisma.negotiationThread.findUnique.mockResolvedValue({ id: 'th-1' });

    const res = await service.counterOffer('buyer-1', 'off-1', {
      subtotalAmount: 900,
      notes: 'Can we do 900?',
    });

    expect(res.offerVersion).toBe(2);
    expect(res.parentOfferId).toBe('off-1');
    expect(prisma.outboxEvent.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({ eventType: 'offer.countered' }),
      }),
    );
  });

  it('H3: rejects offer acceptance when associated BuyerRequest has expired', async () => {
    prisma.offer.findUnique.mockResolvedValue({
      id: 'off-1',
      reference: 'OF-1',
      buyerRequestId: 'br-expired',
      buyerUserId: 'buyer-1',
      sellerAccountId: 'acc-1',
      proposerRole: 'SELLER',
      proposerUserId: 'seller-1',
      totalAmount: 500,
      status: OfferStatus.SUBMITTED,
      version: 1,
    });
    prisma.offer.updateMany.mockResolvedValueOnce({ count: 1 });
    prisma.buyerRequest.findUnique.mockResolvedValue({
      id: 'br-expired',
      sectionSlug: 'cars',
      expiresAt: new Date(Date.now() - 60_000),
      acceptanceMode: BuyerRequestAcceptanceMode.EXCLUSIVE,
      version: 1,
    });

    await expect(service.acceptOffer('buyer-1', 'off-1')).rejects.toThrow(
      ConflictException,
    );
  });
});
