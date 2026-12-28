import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import { SpacePlannerService } from './space-planner.service';

describe('SpacePlannerService', () => {
  let service: SpacePlannerService;
  let prisma: any;

  beforeEach(() => {
    prisma = {
      spaceProject: {
        findUnique: jest.fn(),
        findFirst: jest.fn(),
        findMany: jest.fn(),
        count: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
      },
      spaceRoom: { findUnique: jest.fn() },
      roomLayout: { updateMany: jest.fn(), findUnique: jest.fn() },
      roomElement: { deleteMany: jest.fn(), createMany: jest.fn() },
      lookDesign: { findFirst: jest.fn() },
      listing: { findMany: jest.fn().mockResolvedValue([]), findFirst: jest.fn() },
      projectShoppingListItem: {
        findMany: jest.fn(),
        findFirst: jest.fn(),
        upsert: jest.fn(),
        update: jest.fn(),
        updateMany: jest.fn(),
      },
      projectStoreRequest: { findUnique: jest.fn(), create: jest.fn() },
      buyerRequest: { create: jest.fn() },
      projectActivityEvent: { create: jest.fn(), findMany: jest.fn() },
      cartItem: { upsert: jest.fn() },
      $transaction: jest.fn((cb: any) => cb(prisma)),
    };
    service = new SpacePlannerService(prisma);
  });

  it('prevents User A from accessing User B project (IDOR)', async () => {
    prisma.spaceProject.findFirst.mockResolvedValue({
      id: 'p1',
      userId: 'user-b',
      deletedAt: null,
    });
    await expect(service.getProjectById('user-a', 'p1')).rejects.toThrow(
      ForbiddenException,
    );
  });

  it('rejects project creation when budgetMin > budgetMax', async () => {
    await expect(
      service.createProject('user-a', {
        name: 'غرفة معيشة',
        widthCm: 400,
        lengthCm: 500,
        budgetMin: 50000,
        budgetMax: 20000,
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('detects optimistic version conflict on concurrent 2D layout save', async () => {
    prisma.spaceRoom.findUnique.mockResolvedValue({
      id: 'r1',
      projectId: 'p1',
      project: { userId: 'user-a', deletedAt: null },
      layout: { id: 'lay1', version: 3 },
    });
    prisma.roomLayout.updateMany.mockResolvedValue({ count: 0 });

    await expect(
      service.saveRoomLayout('user-a', 'r1', {
        expectedVersion: 2,
        elements: [],
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('creates independent BuyerRequests per store in multi-store quotation', async () => {
    prisma.spaceProject.findFirst.mockResolvedValue({
      id: 'p1',
      userId: 'user-a',
      name: 'تجهيز الشقة',
      deletedAt: null,
    });
    prisma.projectShoppingListItem.findMany.mockResolvedValue([
      { id: 'i1', storeAccountId: 'store-1', listingId: 'l1', quantity: 1 },
      { id: 'i2', storeAccountId: 'store-2', listingId: 'l2', quantity: 2 },
      { id: 'i3', storeAccountId: 'store-1', listingId: 'l3', quantity: 1 },
    ]);
    prisma.projectStoreRequest.findUnique.mockResolvedValue(null);
    prisma.buyerRequest.create
      .mockResolvedValueOnce({ id: 'br-1' })
      .mockResolvedValueOnce({ id: 'br-2' });
    prisma.projectStoreRequest.create
      .mockResolvedValueOnce({ id: 'psr-1', storeAccountId: 'store-1', buyerRequestId: 'br-1' })
      .mockResolvedValueOnce({ id: 'psr-2', storeAccountId: 'store-2', buyerRequestId: 'br-2' });

    const res = await service.createMultiStoreQuotes('user-a', 'p1', {
      itemIds: ['i1', 'i2', 'i3'],
      idempotencyKey: 'quote-idem-1',
    });

    expect(res.storeRequestsCount).toBe(2);
    expect(prisma.buyerRequest.create).toHaveBeenCalledTimes(2);
  });
});
