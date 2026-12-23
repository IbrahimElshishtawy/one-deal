import { BadRequestException, ForbiddenException } from '@nestjs/common';
import { ReelsAndShowroomsService } from './reels-and-showrooms.service';

describe('ReelsAndShowroomsService — Phase 6 Reels & Showrooms', () => {
  let service: ReelsAndShowroomsService;
  let prisma: any;

  beforeEach(() => {
    prisma = {
      productReel: {
        findMany: jest.fn(),
        findFirst: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
      },
      listing: { findMany: jest.fn(), findFirst: jest.fn() },
      sellerBusinessProfile: { findUnique: jest.fn() },
      branch: { findFirst: jest.fn() },
      showroomAppointment: {
        create: jest.fn(),
        findMany: jest.fn(),
        findUnique: jest.fn(),
        update: jest.fn(),
      },
      auditLog: { create: jest.fn() },
      $transaction: jest.fn((fn) => fn(prisma)),
    };
    service = new ReelsAndShowroomsService(prisma);
  });

  it('flags linkedItemAvailable=false when a reel linked product is unavailable', async () => {
    prisma.productReel.findMany.mockResolvedValue([
      { id: 'r-1', linkedListingId: 'l-1', status: 'PUBLISHED' },
    ]);
    prisma.listing.findMany.mockResolvedValue([
      {
        id: 'l-1',
        title: 'Smart Fridge',
        price: 30000,
        currency: 'EGP',
        publicationStatus: 'unpublished',
        availabilityStatus: 'out_of_stock',
        deletedAt: null,
      },
    ]);

    const feed = await service.listPublishedReels();
    expect(feed[0].linkedItemAvailable).toBe(false);
    expect(feed[0].linkedProduct?.isAvailable).toBe(false);
  });

  it('blocks unauthorized seller from creating a reel for another business', async () => {
    prisma.sellerBusinessProfile.findUnique.mockResolvedValue({
      id: 'biz-1',
      accountId: 'acc-1',
      account: { id: 'acc-1', ownerUserId: 'real-owner', isActive: true },
    });

    await expect(
      service.createSellerReel('intruder-seller', {
        businessId: 'biz-1',
        title: 'Showroom Tour',
        videoUrl: 'https://cdn.example/video.mp4',
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('moderates a reel and writes immutable AuditLog', async () => {
    prisma.productReel.findFirst.mockResolvedValue({
      id: 'r-1',
      status: 'PENDING_REVIEW',
    });
    prisma.productReel.update.mockResolvedValue({
      id: 'r-1',
      status: 'PUBLISHED',
    });

    const res = await service.adminModerateReel(
      'staff-1',
      'r-1',
      { action: 'approve' },
      'req-999',
    );
    expect(res.status).toBe('PUBLISHED');
    expect(prisma.auditLog.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          action: 'HOME_LIVING_REEL_MODERATED',
          targetId: 'r-1',
        }),
      }),
    );
  });

  it('rejects showroom appointment in the past and blocks IDOR on cancellation', async () => {
    await expect(
      service.bookShowroomAppointment('buyer-1', {
        businessId: 'biz-1',
        branchId: 'br-1',
        scheduledAt: '2020-01-01T10:00:00.000Z',
      }),
    ).rejects.toThrow(BadRequestException);

    prisma.showroomAppointment.findUnique.mockResolvedValue({
      id: 'apt-1',
      buyerUserId: 'owner-1',
    });
    await expect(
      service.cancelMyAppointment('intruder-2', 'apt-1'),
    ).rejects.toThrow(ForbiddenException);
  });
});
