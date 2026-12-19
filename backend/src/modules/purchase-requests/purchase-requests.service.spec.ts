import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import { PurchaseRequestStatus } from '@prisma/client';
import { PurchaseRequestsService } from './purchase-requests.service';

describe('PurchaseRequestsService', () => {
  let service: PurchaseRequestsService;
  let prismaMock: any;

  beforeEach(() => {
    prismaMock = {
      user: {
        findUnique: jest.fn().mockResolvedValue({
          id: 'seller-1',
          isActive: true,
          deletedAt: null,
          moderationStatus: 'active',
          sellerStatus: 'APPROVED',
        }),
      },
      purchaseRequest: {
        findUnique: jest.fn().mockResolvedValue(null),
        findFirst: jest.fn().mockResolvedValue(null),
        create: jest.fn(),
        update: jest.fn(),
        updateMany: jest.fn().mockResolvedValue({ count: 1 }),
        findMany: jest.fn().mockResolvedValue([]),
      },
      listing: {
        findUnique: jest.fn(),
      },
      account: {
        findMany: jest.fn().mockResolvedValue([]),
      },
      notification: {
        create: jest.fn(),
      },
      auditLog: {
        create: jest.fn(),
      },
      outboxEvent: {
        create: jest.fn(),
      },
      $queryRaw: jest.fn(),
      $executeRaw: jest.fn(),
      $transaction: jest.fn(async (cb) => cb(prismaMock)),
    };

    service = new PurchaseRequestsService(prismaMock);
  });

  it('returns existing request on duplicate idempotencyKey without touching inventory', async () => {
    const existing = { id: 'pr-1', status: PurchaseRequestStatus.PENDING_SELLER };
    prismaMock.purchaseRequest.findUnique.mockResolvedValue(existing);

    const res = await service.createRequest('buyer-1', {
      listingId: 'listing-1',
      quantity: 1,
      idempotencyKey: 'idem-key-12345678',
    });

    expect(res).toBe(existing);
    expect(prismaMock.$queryRaw).not.toHaveBeenCalled();
  });

  it('paginates seller requests without changing the unpaged query shape', async () => {
    prismaMock.account.findMany.mockResolvedValue([{ id: 'acc-1' }]);

    await service.listSellerRequests('seller-1', { page: 3, limit: 10 });

    expect(prismaMock.purchaseRequest.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { sellerAccountId: { in: ['acc-1'] } },
        orderBy: { createdAt: 'desc' },
        skip: 20,
        take: 10,
      }),
    );
    expect(prismaMock.account.findMany).toHaveBeenCalledTimes(1);
  });

  it('throws ConflictException when atomic inventory decrement returns 0 rows', async () => {
    prismaMock.listing.findUnique.mockResolvedValue({
      id: 'listing-1',
      accountId: 'acc-1',
      title: 'Test Item',
      price: 500,
      currency: 'EGP',
      deletedAt: null,
      moderationStatus: 'approved',
      publicationStatus: 'published',
      account: {
        id: 'acc-1',
        ownerUserId: 'seller-1',
        isActive: true,
        deletedAt: null,
        members: [],
      },
    });
    prismaMock.$queryRaw.mockResolvedValue([]);

    await expect(
      service.createRequest('buyer-1', {
        listingId: 'listing-1',
        quantity: 1,
        idempotencyKey: 'idem-key-87654321',
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('blocks seller from purchasing their own listing', async () => {
    prismaMock.listing.findUnique.mockResolvedValue({
      id: 'listing-1',
      accountId: 'acc-1',
      deletedAt: null,
      moderationStatus: 'approved',
      publicationStatus: 'published',
      account: {
        id: 'acc-1',
        ownerUserId: 'seller-1',
        isActive: true,
        deletedAt: null,
        members: [],
      },
    });

    await expect(
      service.createRequest('seller-1', {
        listingId: 'listing-1',
        quantity: 1,
        idempotencyKey: 'idem-key-self-0001',
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('prevents unauthorized user from responding to another seller purchase request', async () => {
    prismaMock.purchaseRequest.findUnique.mockResolvedValue({
      id: 'pr-1',
      status: PurchaseRequestStatus.PENDING_SELLER,
      listing: { id: 'listing-1', title: 'Test' },
      sellerAccount: { ownerUserId: 'seller-1', members: [] },
    });

    await expect(
      service.respondToRequest('pr-1', 'other-user', { action: 'CONFIRM' }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('prevents non-approved seller from responding to purchase request', async () => {
    prismaMock.user.findUnique.mockResolvedValue({
      id: 'buyer-only',
      isActive: true,
      deletedAt: null,
      moderationStatus: 'active',
      sellerStatus: 'NOT_REQUESTED',
    });

    await expect(
      service.respondToRequest('pr-1', 'buyer-only', { action: 'CONFIRM' }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('rejects invalid state transition (REJECTED -> COMPLETE)', async () => {
    prismaMock.purchaseRequest.findUnique.mockResolvedValue({
      id: 'pr-1',
      reference: 'PR-20261208-ABC123',
      listingId: 'listing-1',
      buyerUserId: 'buyer-1',
      status: PurchaseRequestStatus.REJECTED,
      listing: { id: 'listing-1', title: 'Test' },
      sellerAccount: { ownerUserId: 'seller-1', members: [] },
    });

    await expect(
      service.respondToRequest('pr-1', 'seller-1', { action: 'COMPLETE' }),
    ).rejects.toThrow(BadRequestException);
  });

  it('throws ConflictException when concurrent status update wins first', async () => {
    prismaMock.purchaseRequest.findUnique.mockResolvedValue({
      id: 'pr-1',
      reference: 'PR-20261208-ABC123',
      listingId: 'listing-1',
      buyerUserId: 'buyer-1',
      quantity: 1,
      status: PurchaseRequestStatus.PENDING_SELLER,
      listing: { id: 'listing-1', title: 'Test' },
      sellerAccount: { ownerUserId: 'seller-1', members: [] },
    });
    prismaMock.purchaseRequest.updateMany.mockResolvedValue({ count: 0 });

    await expect(
      service.respondToRequest('pr-1', 'seller-1', { action: 'CONFIRM' }),
    ).rejects.toThrow(ConflictException);
  });

  it('confirms request, creates buyer notification and audit log', async () => {
    const confirmed = {
      id: 'pr-1',
      reference: 'PR-20261208-ABC123',
      status: PurchaseRequestStatus.CONFIRMED,
    };
    prismaMock.purchaseRequest.findUnique
      .mockResolvedValueOnce({
        id: 'pr-1',
        reference: 'PR-20261208-ABC123',
        listingId: 'listing-1',
        buyerUserId: 'buyer-1',
        quantity: 1,
        status: PurchaseRequestStatus.PENDING_SELLER,
        listing: { id: 'listing-1', title: 'Test' },
        sellerAccount: { ownerUserId: 'seller-1', members: [] },
      })
      .mockResolvedValueOnce(confirmed);

    const res = await service.respondToRequest('pr-1', 'seller-1', {
      action: 'CONFIRM',
      sellerNotes: 'Available today',
    });

    expect(res).toBe(confirmed);
    expect(prismaMock.notification.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          userId: 'buyer-1',
          type: 'PURCHASE_REQUEST_CONFIRMED',
        }),
      }),
    );
    expect(prismaMock.auditLog.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          actorId: 'seller-1',
          action: 'PURCHASE_REQUEST_CONFIRMED',
          targetEntity: 'PurchaseRequest',
          targetId: 'pr-1',
        }),
      }),
    );
  });

  it('prevents third-party user from reading purchase request by id', async () => {
    prismaMock.purchaseRequest.findUnique.mockResolvedValue({
      id: 'pr-1',
      buyerUserId: 'buyer-1',
      sellerAccount: { ownerUserId: 'seller-1', members: [] },
    });

    await expect(service.getRequestById('pr-1', 'intruder-1')).rejects.toThrow(
      ForbiddenException,
    );
  });

  it('cancels request by buyer, restores inventory, notifies seller and logs audit', async () => {
    const cancelled = {
      id: 'pr-1',
      status: PurchaseRequestStatus.CANCELLED,
    };
    prismaMock.purchaseRequest.findUnique
      .mockResolvedValueOnce({
        id: 'pr-1',
        reference: 'PR-20261208-ABC123',
        listingId: 'listing-1',
        buyerUserId: 'buyer-1',
        quantity: 1,
        status: PurchaseRequestStatus.PENDING_SELLER,
        listing: { id: 'listing-1', title: 'Test' },
        sellerAccount: { ownerUserId: 'seller-1' },
      })
      .mockResolvedValueOnce(cancelled);

    const res = await service.cancelRequest('pr-1', 'buyer-1', {
      reason: 'Changed mind',
    });

    expect(res).toBe(cancelled);
    expect(prismaMock.$executeRaw).toHaveBeenCalled();
    expect(prismaMock.notification.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          userId: 'seller-1',
          type: 'PURCHASE_REQUEST_CANCELLED',
        }),
      }),
    );
    expect(prismaMock.auditLog.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          actorId: 'buyer-1',
          action: 'PURCHASE_REQUEST_CANCELLED',
        }),
      }),
    );
  });
});
