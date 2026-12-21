import {
  ConflictException,
  ForbiddenException,
  NotFoundException,
} from '@nestjs/common';
import { PropertyWorkspaceService } from './property-workspace.service';

describe('PropertyWorkspaceService', () => {
  const userId = '11111111-1111-1111-1111-111111111111';
  const accountId = '22222222-2222-2222-2222-222222222222';
  const listingId = '33333333-3333-3333-3333-333333333333';
  const buyerId = '44444444-4444-4444-4444-444444444444';

  const makeMockPrisma = () => ({
    account: {
      findMany: jest.fn().mockResolvedValue([{ id: accountId }]),
    },
    listing: {
      findFirst: jest.fn(),
      updateMany: jest.fn(),
    },
    conversation: {
      count: jest.fn().mockResolvedValue(2),
      findFirst: jest.fn(),
      findMany: jest.fn().mockResolvedValue([]),
      create: jest.fn(),
    },
    booking: {
      count: jest.fn().mockResolvedValue(1),
      findMany: jest.fn().mockResolvedValue([]),
    },
    propertyViewingBooking: {
      count: jest.fn().mockResolvedValue(0),
      findMany: jest.fn().mockResolvedValue([]),
    },
    sellerDeal: {
      count: jest.fn().mockResolvedValue(0),
      create: jest.fn(),
    },
    listingComment: {
      count: jest.fn().mockResolvedValue(0),
    },
    listingReview: {
      count: jest.fn().mockResolvedValue(0),
    },
    favorite: {
      findFirst: jest.fn(),
      findMany: jest.fn().mockResolvedValue([]),
    },
    message: {
      create: jest.fn(),
    },
    auditLog: {
      create: jest.fn(),
    },
    $transaction: jest.fn(),
  });

  it('rejects IDOR when listing is not owned by seller', async () => {
    const prisma = makeMockPrisma();
    prisma.listing.findFirst.mockResolvedValue(null);
    const service = new PropertyWorkspaceService(prisma as any);

    await expect(
      service.getPropertyWorkspace(userId, listingId),
    ).rejects.toThrow(NotFoundException);
  });

  it('returns workspace KPIs, smart alerts, and lifecycle flags for owned property', async () => {
    const prisma = makeMockPrisma();
    prisma.listing.findFirst.mockResolvedValue({
      id: listingId,
      accountId,
      title: 'شقة فاخرة بالتجمع الخامس',
      description: 'وصف كامل للشقة مع كافة التفاصيل والمرافق المتاحة',
      price: 4500000,
      currency: 'EGP',
      listingKind: 'sale',
      moderationStatus: 'approved',
      publicationStatus: 'published',
      availabilityStatus: 'available',
      isAdminSuspended: false,
      latitude: null,
      longitude: null,
      attributes: { rooms: 3 },
      viewsCount: 120,
      contactRevealsCount: 8,
      media: [{ id: 'm1', isPrimary: true, thumbnailUrl: 'https://img/1.jpg' }],
      expiresAt: new Date(Date.now() + 3 * 24 * 3600 * 1000),
      createdAt: new Date(),
      updatedAt: new Date(),
      _count: {
        favorites: 14,
        conversations: 5,
        bookings: 2,
        propertyViewings: 1,
      },
    });
    const service = new PropertyWorkspaceService(prisma as any);
    const res = await service.getPropertyWorkspace(userId, listingId);

    expect(res.kpis.viewsCount).toBe(120);
    expect(res.kpis.favoritesCount).toBe(14);
    expect(res.kpis.inquiriesCount).toBe(5);
    expect(res.kpis.contactRevealsCount).toBe(8);
    expect(res.alerts.map((a) => a.code)).toEqual(
      expect.arrayContaining([
        'missing_photos',
        'missing_location',
        'expiring_soon',
        'unanswered_inquiries',
        'pending_viewings',
      ]),
    );
    expect(res.lifecycle.canRenew).toBe(true);
    expect(res.lifecycle.canMarkSoldOrRented).toBe(true);
  });

  it('enforces privacy and single-initiative outreach policy', async () => {
    const prisma = makeMockPrisma();
    prisma.listing.findFirst.mockResolvedValue({
      id: listingId,
      accountId,
      currency: 'EGP',
    });
    prisma.favorite.findFirst.mockResolvedValue(null);
    const service = new PropertyWorkspaceService(prisma as any);

    await expect(
      service.initiateOutreach(userId, listingId, {
        buyerUserId: buyerId,
        message: 'عرض خاص لك على العقار',
      }),
    ).rejects.toThrow(ForbiddenException);

    prisma.favorite.findFirst.mockResolvedValue({ id: 'fav-1' });
    prisma.conversation.findFirst.mockResolvedValue({ id: 'conv-existing' });

    await expect(
      service.initiateOutreach(userId, listingId, {
        buyerUserId: buyerId,
        message: 'عرض خاص لك على العقار',
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('prevents duplicate deal closure when property is already sold', async () => {
    const prisma = makeMockPrisma();
    prisma.listing.findFirst.mockResolvedValue({
      id: listingId,
      accountId,
      currency: 'EGP',
      availabilityStatus: 'sold',
      isAdminSuspended: false,
    });
    const service = new PropertyWorkspaceService(prisma as any);

    await expect(
      service.closePropertyDeal(userId, listingId, {
        dealType: 'sale',
        viaDealOne: true,
        finalPrice: 4200000,
      }),
    ).rejects.toThrow(ConflictException);
  });
});
