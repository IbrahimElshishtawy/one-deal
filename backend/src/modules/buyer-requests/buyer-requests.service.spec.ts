import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import {
  BuyerRequestAcceptanceMode,
  BuyerRequestStatus,
} from '@prisma/client';
import { BuyerRequestsService } from './buyer-requests.service';

describe('BuyerRequestsService', () => {
  let service: BuyerRequestsService;
  let prisma: any;

  beforeEach(() => {
    prisma = {
      buyerRequest: {
        findUnique: jest.fn(),
        findMany: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
        updateMany: jest.fn(),
      },
      accountMember: {
        findFirst: jest.fn(),
      },
      outboxEvent: {
        create: jest.fn(),
      },
      $transaction: jest.fn((cb: any) => cb(prisma)),
    };
    service = new BuyerRequestsService(prisma);
  });

  it('rejects budgetMin > budgetMax on create', async () => {
    await expect(
      service.create('buyer-1', {
        sectionSlug: 'cars',
        title: 'SUV needed',
        description: 'Looking for 2023 SUV',
        budgetMin: 500000,
        budgetMax: 400000,
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('returns existing request on duplicate idempotencyKey', async () => {
    prisma.buyerRequest.findUnique.mockResolvedValue({
      id: 'br-1',
      reference: 'BR-1',
      buyerUserId: 'buyer-1',
    });

    const res = await service.create(
      'buyer-1',
      {
        sectionSlug: 'cars',
        title: 'SUV needed',
        description: 'Looking for 2023 SUV',
      },
      'idem-1',
    );

    expect(res.id).toBe('br-1');
    expect(prisma.buyerRequest.create).not.toHaveBeenCalled();
  });

  it('blocks cross-buyer access (IDOR/BOLA) in getByIdForBuyer', async () => {
    prisma.buyerRequest.findUnique.mockResolvedValue({
      id: 'br-1',
      buyerUserId: 'buyer-owner',
    });

    await expect(
      service.getByIdForBuyer('other-buyer', 'br-1'),
    ).rejects.toThrow(ForbiddenException);
  });

  it('prevents cancelling an awarded exclusive request', async () => {
    prisma.buyerRequest.findUnique.mockResolvedValue({
      id: 'br-1',
      buyerUserId: 'buyer-1',
      status: BuyerRequestStatus.AWARDED,
      acceptanceMode: BuyerRequestAcceptanceMode.EXCLUSIVE,
      version: 2,
    });

    await expect(
      service.cancel('buyer-1', 'br-1', { reason: 'Changed my mind' }),
    ).rejects.toThrow(ConflictException);
  });
});
