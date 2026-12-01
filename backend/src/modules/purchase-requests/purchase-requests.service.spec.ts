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
      purchaseRequest: {
        findUnique: jest.fn().mockResolvedValue(null),
        findFirst: jest.fn().mockResolvedValue(null),
        create: jest.fn(),
        update: jest.fn(),
        findMany: jest.fn().mockResolvedValue([]),
      },
      listing: {
        findUnique: jest.fn(),
      },
      account: {
        findMany: jest.fn().mockResolvedValue([]),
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
      sellerAccount: { ownerUserId: 'seller-1', members: [] },
    });

    await expect(
      service.respondToRequest('pr-1', 'other-user', { action: 'CONFIRM' }),
    ).rejects.toThrow(ForbiddenException);
  });
});
