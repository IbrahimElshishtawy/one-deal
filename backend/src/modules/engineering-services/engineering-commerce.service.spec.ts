import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import { EngineeringCommerceService } from './engineering-commerce.service';

describe('EngineeringCommerceService (Phase 3)', () => {
  const userA = '11111111-1111-4111-8111-111111111111';
  const userB = '22222222-2222-4222-8222-222222222222';
  const txId = '33333333-3333-4333-8333-333333333333';
  const listingId = '44444444-4444-4444-8444-444444444444';

  let prisma: any;
  let service: EngineeringCommerceService;

  beforeEach(() => {
    prisma = {
      commerceTransaction: {
        findMany: jest.fn(),
        count: jest.fn(),
        findFirst: jest.fn(),
      },
      transactionAgreement: { findMany: jest.fn() },
      offer: { findMany: jest.fn() },
      transactionPaymentIntent: { findMany: jest.fn() },
      listing: { findMany: jest.fn() },
      account: { findMany: jest.fn() },
      listingReview: {
        findMany: jest.fn(),
        findUnique: jest.fn(),
        create: jest.fn(),
      },
    };
    service = new EngineeringCommerceService(prisma);
  });

  it('scopes buyer transactions strictly to userId and engineering sectionSlug', async () => {
    prisma.commerceTransaction.findMany.mockResolvedValue([]);
    prisma.commerceTransaction.count.mockResolvedValue(0);

    const res = await service.listBuyerTransactions(userA, {
      statusBucket: 'in_progress',
      page: 1,
      limit: 20,
    });

    expect(res.sectionSlug).toBe('services');
    expect(prisma.commerceTransaction.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          buyerUserId: userA,
          sectionSlug: expect.objectContaining({ in: expect.arrayContaining(['services']) }),
        }),
      }),
    );
  });

  it('rejects comparing offers from different buyer requests', async () => {
    prisma.offer.findMany.mockResolvedValue([
      { id: 'o1', buyerRequestId: 'req-1', totalAmount: 1000, currency: 'EGP' },
      { id: 'o2', buyerRequestId: 'req-2', totalAmount: 1200, currency: 'EGP' },
    ]);

    await expect(
      service.compareItems(userA, {
        targetType: 'offers',
        ids: [
          'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa',
          'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
        ],
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('blocks User B from reviewing User A transaction (IDOR)', async () => {
    prisma.commerceTransaction.findFirst.mockResolvedValue({
      id: txId,
      buyerUserId: userA,
      sectionSlug: 'services',
      currentStatus: 'COMPLETED',
      completedAt: new Date(),
      listingId,
    });

    await expect(
      service.submitBuyerReview(userB, { transactionId: txId, rating: 5 }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('blocks reviewing an uncompleted engineering transaction', async () => {
    prisma.commerceTransaction.findFirst.mockResolvedValue({
      id: txId,
      buyerUserId: userA,
      sectionSlug: 'services',
      currentStatus: 'IN_PROGRESS',
      completedAt: null,
      listingId,
    });

    await expect(
      service.submitBuyerReview(userA, { transactionId: txId, rating: 5 }),
    ).rejects.toThrow(BadRequestException);
  });

  it('blocks duplicate review for the same listing and reviewer', async () => {
    prisma.commerceTransaction.findFirst.mockResolvedValue({
      id: txId,
      buyerUserId: userA,
      sectionSlug: 'services',
      currentStatus: 'COMPLETED',
      completedAt: new Date(),
      listingId,
    });
    prisma.listingReview.findUnique.mockResolvedValue({ id: 'rev-1' });

    await expect(
      service.submitBuyerReview(userA, { transactionId: txId, rating: 4 }),
    ).rejects.toThrow(ConflictException);
  });

  it('creates a verified review for a completed engineering transaction', async () => {
    prisma.commerceTransaction.findFirst.mockResolvedValue({
      id: txId,
      buyerUserId: userA,
      sectionSlug: 'services',
      currentStatus: 'COMPLETED',
      completedAt: new Date(),
      listingId,
    });
    prisma.listingReview.findUnique.mockResolvedValue(null);
    prisma.listingReview.create.mockResolvedValue({
      id: 'rev-new',
      listingId,
      reviewerUserId: userA,
      rating: 5,
    });

    const res = await service.submitBuyerReview(userA, {
      transactionId: txId,
      rating: 5,
      comment: 'التزام ممتاز بالمواعيد وجودة التصميم',
    });

    expect(res.rating).toBe(5);
    expect(prisma.listingReview.create).toHaveBeenCalled();
  });
});
