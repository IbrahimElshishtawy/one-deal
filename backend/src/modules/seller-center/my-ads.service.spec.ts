import { BadRequestException, NotFoundException } from '@nestjs/common';
import { SellerCenterService } from './seller-center.service';
import {
  ModerationStatus,
  PublicationStatus,
} from '../../core/enums/domain.enums';

describe('SellerCenterService — Full-Stack My Ads Management', () => {
  let service: SellerCenterService;
  let prisma: any;
  let categoryPermissions: any;

  beforeEach(() => {
    prisma = {
      account: {
        findMany: jest.fn().mockResolvedValue([{ id: 'acc-1' }]),
      },
      listing: {
        findMany: jest.fn(),
        groupBy: jest.fn(),
        findFirst: jest.fn(),
        count: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
      },
      listingMedia: {
        createMany: jest.fn(),
      },
      listingViewEvent: {
        findMany: jest.fn(),
        groupBy: jest.fn(),
      },
      listingModerationHistory: {
        findMany: jest.fn(),
      },
      auditLog: {
        create: jest.fn(),
      },
      notification: {
        create: jest.fn(),
      },
      $transaction: jest.fn(async (cb: any) => cb(prisma)),
    };

    categoryPermissions = {
      resolveRootSectionForCategoryId: jest
        .fn()
        .mockResolvedValue({ rootSection: 'real-estate' }),
      assertSellerCategoryAuthorized: jest.fn().mockResolvedValue(undefined),
    };

    service = new SellerCenterService(
      prisma,
      undefined,
      categoryPermissions,
      undefined,
    );
  });

  it('computes real server-side status stats in a single query', async () => {
    prisma.listing.groupBy.mockResolvedValue([
      {
        moderationStatus: 'approved',
        publicationStatus: 'published',
        availabilityStatus: 'available',
        isAdminSuspended: false,
        _count: { _all: 2 },
      },
      {
        moderationStatus: 'pending',
        publicationStatus: 'unpublished',
        availabilityStatus: 'available',
        isAdminSuspended: false,
        _count: { _all: 1 },
      },
      {
        moderationStatus: 'draft',
        publicationStatus: 'unpublished',
        availabilityStatus: 'available',
        isAdminSuspended: false,
        _count: { _all: 1 },
      },
      {
        moderationStatus: 'rejected',
        publicationStatus: 'unpublished',
        availabilityStatus: 'available',
        isAdminSuspended: false,
        _count: { _all: 1 },
      },
      {
        moderationStatus: 'changes_required',
        publicationStatus: 'unpublished',
        availabilityStatus: 'available',
        isAdminSuspended: false,
        _count: { _all: 1 },
      },
      {
        moderationStatus: 'approved',
        publicationStatus: 'archived',
        availabilityStatus: 'available',
        isAdminSuspended: false,
        _count: { _all: 1 },
      },
      {
        moderationStatus: 'approved',
        publicationStatus: 'expired',
        availabilityStatus: 'available',
        isAdminSuspended: false,
        _count: { _all: 1 },
      },
      {
        moderationStatus: 'approved',
        publicationStatus: 'hidden',
        availabilityStatus: 'available',
        isAdminSuspended: false,
        _count: { _all: 1 },
      },
    ]);

    const stats = await service.getSellerListingsStats('user-1');

    expect(stats).toEqual({
      all: 9,
      published: 2,
      pending: 1,
      draft: 1,
      rejected: 2,
      changesRequired: 1,
      archived: 1,
      expired: 1,
      paused: 1,
      sold: 0,
      adminSuspended: 0,
    });
    expect(prisma.listing.groupBy).toHaveBeenCalledWith(
      expect.objectContaining({
        by: expect.arrayContaining([
          'moderationStatus',
          'publicationStatus',
          'availabilityStatus',
          'isAdminSuspended',
        ]),
        _count: { _all: true },
      }),
    );
  });

  it('isolates per-listing analytics by seller ownership (404 for another seller)', async () => {
    prisma.listing.findFirst.mockResolvedValue(null);

    await expect(
      service.getListingAnalytics('user-1', 'other-seller-listing'),
    ).rejects.toThrow(NotFoundException);
  });

  it('returns real 7d/30d views, unique viewers, daily chart, and moderation history', async () => {
    const today = new Date();
    today.setUTCHours(0, 0, 0, 0);

    prisma.listing.findFirst.mockResolvedValue({
      id: 'ad-1',
      title: 'Test Listing',
      viewsCount: 15,
      contactRevealsCount: 2,
      moderationStatus: 'rejected',
      publicationStatus: 'unpublished',
      rejectionReason: 'BLURRY_PHOTOS',
      moderationNotes: 'Please upload clearer photos',
      expiresAt: null,
      createdAt: today,
      updatedAt: today,
      _count: { favorites: 4, conversations: 3, bookings: 1 },
    });
    prisma.listingViewEvent.findMany.mockResolvedValue([
      { viewDay: today },
      { viewDay: today },
    ]);
    prisma.listingViewEvent.groupBy.mockResolvedValue([
      { viewerHash: 'h1' },
      { viewerHash: 'h2' },
    ]);
    prisma.listingModerationHistory.findMany.mockResolvedValue([
      {
        id: 'hist-1',
        reviewerId: 'staff-1',
        decision: 'REJECTED',
        rejectionReason: 'BLURRY_PHOTOS',
        adminNotes: 'Please upload clearer photos',
        previousStatus: 'pending',
        newStatus: 'rejected',
        createdAt: today,
      },
    ]);

    const analytics = await service.getListingAnalytics('user-1', 'ad-1');

    expect(analytics.totalViews).toBe(15);
    expect(analytics.uniqueViews).toBe(2);
    expect(analytics.viewsLast7Days).toBe(2);
    expect(analytics.viewsLast30Days).toBe(2);
    expect(analytics.favoritesCount).toBe(4);
    expect(analytics.inquiriesCount).toBe(4);
    expect(analytics.dailyViews.length).toBe(7);
    expect(analytics.moderationHistory).toHaveLength(1);
    expect(analytics.moderationHistory[0].decision).toBe('REJECTED');
  });

  it('duplicates an owned ad into a clean Draft after re-checking category permissions', async () => {
    prisma.listing.findFirst.mockResolvedValue({
      id: 'ad-src',
      accountId: 'acc-1',
      categoryId: 'cat-1',
      areaId: 'area-1',
      branchId: null,
      projectId: null,
      title: 'Original Villa',
      description: 'Nice villa',
      price: 5000000,
      currency: 'EGP',
      listingKind: 'sale',
      contactChannel: 'in_app',
      attributes: { rooms: 4 },
      media: [
        {
          mediaType: 'image',
          storageKey: 'k1',
          publicUrl: 'https://cdn/k1.jpg',
          thumbnailUrl: null,
          sortOrder: 0,
          isPrimary: true,
          processingStatus: 'ready',
        },
      ],
    });
    prisma.listing.create.mockResolvedValue({
      id: 'ad-copy-new',
      title: 'Original Villa',
      moderationStatus: ModerationStatus.DRAFT,
      publicationStatus: PublicationStatus.UNPUBLISHED,
      availabilityStatus: 'available',
      createdAt: new Date(),
    });

    const copy = await service.duplicateListingAsDraft('user-1', 'ad-src');

    expect(
      categoryPermissions.assertSellerCategoryAuthorized,
    ).toHaveBeenCalledWith('acc-1', 'real-estate');
    expect(copy.id).toBe('ad-copy-new');
    expect(copy.moderationStatus).toBe(ModerationStatus.DRAFT);
    expect(copy.publicationStatus).toBe(PublicationStatus.UNPUBLISHED);
    expect(prisma.listing.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          moderationStatus: ModerationStatus.DRAFT,
          publicationStatus: PublicationStatus.UNPUBLISHED,
          viewsCount: 0,
          rejectionReason: null,
          approvedAt: null,
        }),
      }),
    );
    expect(prisma.listingMedia.createMany).toHaveBeenCalled();
  });

  it('bulk delete_drafts deletes only owned drafts and rejects non-drafts/unowned', async () => {
    prisma.listing.findMany.mockResolvedValue([
      {
        id: 'draft-1',
        moderationStatus: ModerationStatus.DRAFT,
        publicationStatus: PublicationStatus.UNPUBLISHED,
      },
      {
        id: 'pub-1',
        moderationStatus: ModerationStatus.APPROVED,
        publicationStatus: PublicationStatus.PUBLISHED,
      },
    ]);

    const res = await service.bulkListingAction('user-1', {
      action: 'delete_drafts',
      listingIds: ['draft-1', 'pub-1', 'other-seller-id'],
    });

    expect(res.succeeded).toBe(1);
    expect(res.failed).toBe(2);
    expect(prisma.listing.update).toHaveBeenCalledTimes(1);
    expect(prisma.listing.update).toHaveBeenCalledWith(
      expect.objectContaining({ where: { id: 'draft-1' } }),
    );
  });

  it('blocks renewing a rejected or archived advertisement', async () => {
    prisma.listing.findFirst.mockResolvedValue({
      id: 'rej-1',
      moderationStatus: ModerationStatus.REJECTED,
      publicationStatus: PublicationStatus.UNPUBLISHED,
    });

    await expect(service.renewListing('user-1', 'rej-1')).rejects.toThrow(
      BadRequestException,
    );
  });

  it('renews an approved expired advertisement and logs audit + notification', async () => {
    const past = new Date(Date.now() - 86400000);
    prisma.listing.findFirst.mockResolvedValue({
      id: 'exp-1',
      title: 'Expired Apartment',
      moderationStatus: ModerationStatus.APPROVED,
      publicationStatus: PublicationStatus.EXPIRED,
      expiresAt: past,
    });
    prisma.listing.update.mockImplementation(async ({ data }: any) => ({
      id: 'exp-1',
      publicationStatus: data.publicationStatus,
      refreshedAt: data.refreshedAt,
      expiresAt: data.expiresAt,
    }));

    const renewed = await service.renewListing('user-1', 'exp-1');

    expect(renewed.publicationStatus).toBe(PublicationStatus.PUBLISHED);
    expect(renewed.expiresAt.getTime()).toBeGreaterThan(Date.now());
    expect(prisma.auditLog.create).toHaveBeenCalled();
    expect(prisma.notification.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          userId: 'user-1',
          type: 'listing_renewed',
        }),
      }),
    );
  });

  it('blocks renewing an admin-suspended listing with ForbiddenException', async () => {
    prisma.listing.findFirst.mockResolvedValue({
      id: 'susp-1',
      title: 'Suspended Listing',
      moderationStatus: ModerationStatus.APPROVED,
      publicationStatus: PublicationStatus.HIDDEN,
      availabilityStatus: 'available',
      isAdminSuspended: true,
      adminSuspensionReason: 'Policy violation',
      expiresAt: new Date(Date.now() - 86400000),
    });

    await expect(service.renewListing('user-1', 'susp-1')).rejects.toThrow(
      'suspended by an administrator',
    );
  });

  it('isolates seller listing detail by ownership (404 for another seller)', async () => {
    prisma.listing.findFirst.mockResolvedValue(null);

    await expect(
      service.getSellerListingDetail('user-1', 'other-seller-listing'),
    ).rejects.toThrow(NotFoundException);
  });

  it('maps paused, sold, price range, and highest_price sort in getSellerListings', async () => {
    prisma.listing.count.mockResolvedValue(0);
    prisma.listing.findMany.mockResolvedValue([]);

    await service.getSellerListings('user-1', {
      status: 'paused',
      minPrice: 1000,
      maxPrice: 5000,
      sort: 'highest_price',
      page: 1,
      limit: 20,
    });

    expect(prisma.listing.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          moderationStatus: 'approved',
          publicationStatus: 'hidden',
          isAdminSuspended: false,
          price: { gte: 1000, lte: 5000 },
        }),
        orderBy: { price: 'desc' },
      }),
    );
  });
});
