import { ForbiddenException, NotFoundException } from '@nestjs/common';
import { SavedDesignsService } from './saved-designs.service';

describe('SavedDesignsService', () => {
  let service: SavedDesignsService;
  let prisma: any;

  beforeEach(() => {
    prisma = {
      savedDesign: {
        findMany: jest.fn(),
        count: jest.fn(),
        findFirst: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
      },
      lookDesign: { findFirst: jest.fn() },
      listing: { findMany: jest.fn().mockResolvedValue([]) },
      cartItem: { upsert: jest.fn() },
      branch: { findMany: jest.fn().mockResolvedValue([]) },
    };
    service = new SavedDesignsService(prisma);
  });

  it('prevents User A from accessing User B saved design (IDOR protection)', async () => {
    prisma.savedDesign.findFirst.mockResolvedValue({
      id: 'd1',
      userId: 'user-b',
      items: [],
    });

    await expect(service.getDesignById('user-a', 'd1')).rejects.toThrow(
      ForbiddenException,
    );
  });

  it('marks deleted/inactive products as UNAVAILABLE without losing snapshot data', async () => {
    prisma.savedDesign.findFirst.mockResolvedValue({
      id: 'd1',
      userId: 'user-a',
      title: 'غرفة معيشة',
      items: [
        {
          id: 'i1',
          listingId: 'l-deleted',
          snapshotTitle: 'تكييف شارب 1.5 حصان',
          snapshotPrice: 25000,
          snapshotStore: 'معرض النور',
          quantity: 1,
        },
      ],
    });
    prisma.listing.findMany.mockResolvedValue([]); // deleted listing

    const res = await service.getDesignById('user-a', 'd1');
    expect(res.items[0].availabilityStatus).toBe('UNAVAILABLE');
    expect(res.items[0].currentTitle).toBe('تكييف شارب 1.5 حصان');
  });

  it('strips userId and private notes when viewing a publicly shared design', async () => {
    prisma.savedDesign.findFirst.mockResolvedValue({
      id: 'd1',
      userId: 'secret-user-id',
      notes: 'private note',
      isPublic: true,
      shareToken: 'tok123',
      title: 'مطبخ مودرن',
      items: [],
    });

    const res: any = await service.getSharedDesign('tok123');
    expect(res.userId).toBeUndefined();
    expect(res.notes).toBeUndefined();
    expect(res.title).toBe('مطبخ مودرن');
  });

  it('throws NotFoundException when deleting a non-existent design', async () => {
    prisma.savedDesign.findFirst.mockResolvedValue(null);
    await expect(service.deleteDesign('user-a', 'missing')).rejects.toThrow(
      NotFoundException,
    );
  });
});
