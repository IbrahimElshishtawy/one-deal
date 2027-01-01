import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { ReelsSellerService } from './reels-seller.service';

describe('ReelsSellerService', () => {
  const makeMocks = () => {
    const prisma: any = {
      account: { findFirst: jest.fn() },
      sectionMembership: { findFirst: jest.fn() },
      sellerCategoryPermission: { findFirst: jest.fn() },
      reelVideoAsset: {
        create: jest.fn(),
        findUnique: jest.fn(),
        update: jest.fn(),
      },
      listing: { findFirst: jest.fn() },
      reel: {
        create: jest.fn(),
        findFirst: jest.fn(),
        findMany: jest.fn(),
        update: jest.fn(),
        count: jest.fn(),
        aggregate: jest.fn(),
      },
      reelViewEvent: {
        aggregate: jest.fn(),
        count: jest.fn(),
      },
      $transaction: jest.fn((cb: any) => cb(prisma)),
    };

    const cloudflareStream: any = {
      createUploadSession: jest.fn(),
    };

    const config: any = {
      get: jest.fn((_k: string, d: any) => d),
    } as unknown as ConfigService;

    const mobileConfig: any = {
      assertFeatureAllowed: jest.fn().mockResolvedValue(undefined),
    };

    const service = new ReelsSellerService(
      prisma,
      cloudflareStream,
      config,
      mobileConfig,
    );

    return { prisma, cloudflareStream, mobileConfig, service };
  };

  it('rejects upload session when seller has no section approval', async () => {
    const { prisma, service } = makeMocks();
    prisma.account.findFirst.mockResolvedValue({ id: 'acc-1' });
    prisma.sectionMembership.findFirst.mockResolvedValue(null);
    prisma.sellerCategoryPermission.findFirst.mockResolvedValue(null);

    await expect(service.createUploadSession('user-1', 'cars')).rejects.toThrow(
      ForbiddenException,
    );
  });

  it('rejects attaching another seller account video asset (IDOR protection)', async () => {
    const { prisma, service } = makeMocks();
    prisma.account.findFirst.mockResolvedValue({ id: 'acc-1' });
    prisma.sectionMembership.findFirst.mockResolvedValue({ id: 'mem-1' });
    prisma.reelVideoAsset.findUnique.mockResolvedValue({
      id: 'asset-1',
      accountId: 'acc-OTHER',
      reelId: null,
      processingStatus: 'READY',
    });

    await expect(
      service.createReel('user-1', {
        assetId: 'asset-1',
        sectionSlug: 'cars',
        title: 'Test Car Reel',
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('rejects reusing an already-attached video asset', async () => {
    const { prisma, service } = makeMocks();
    prisma.account.findFirst.mockResolvedValue({ id: 'acc-1' });
    prisma.sectionMembership.findFirst.mockResolvedValue({ id: 'mem-1' });
    prisma.reelVideoAsset.findUnique.mockResolvedValue({
      id: 'asset-1',
      accountId: 'acc-1',
      reelId: 'existing-reel-1',
      processingStatus: 'READY',
    });

    await expect(
      service.createReel('user-1', {
        assetId: 'asset-1',
        sectionSlug: 'cars',
        title: 'Test Car Reel',
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('rejects cross-section linkedListingId attachment', async () => {
    const { prisma, service } = makeMocks();
    prisma.account.findFirst.mockResolvedValue({ id: 'acc-1' });
    prisma.sectionMembership.findFirst.mockResolvedValue({ id: 'mem-1' });
    prisma.reelVideoAsset.findUnique.mockResolvedValue({
      id: 'asset-1',
      accountId: 'acc-1',
      reelId: null,
      processingStatus: 'READY',
    });
    prisma.listing.findFirst.mockResolvedValue({
      id: 'listing-1',
      category: {
        slug: 'apartments',
        parent: { slug: 'real-estate', parent: null },
      },
    });

    await expect(
      service.createReel('user-1', {
        assetId: 'asset-1',
        sectionSlug: 'cars',
        title: 'Car Reel with Real Estate Listing',
        linkedListingId: 'listing-1',
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('resets moderationStatus to PENDING_REVIEW and unpublishes when editing an APPROVED reel', async () => {
    const { prisma, service } = makeMocks();
    prisma.account.findFirst.mockResolvedValue({ id: 'acc-1' });
    prisma.reel.findFirst.mockResolvedValue({
      id: 'reel-1',
      accountId: 'acc-1',
      sectionSlug: 'cars',
      moderationStatus: 'APPROVED',
    });
    prisma.reel.update.mockResolvedValue({ id: 'reel-1' });

    await service.updateSellerReel('user-1', 'reel-1', { title: 'New Title' });

    expect(prisma.reel.update).toHaveBeenCalledWith({
      where: { id: 'reel-1' },
      data: expect.objectContaining({
        title: 'New Title',
        moderationStatus: 'PENDING_REVIEW',
        publicationStatus: 'UNPUBLISHED',
        autoCheckStatus: 'PENDING',
      }),
    });
  });

  it('blocks deleting a reel owned by another seller account', async () => {
    const { prisma, service } = makeMocks();
    prisma.account.findFirst.mockResolvedValue({ id: 'acc-1' });
    prisma.reel.findFirst.mockResolvedValue({
      id: 'reel-1',
      accountId: 'acc-2',
    });

    await expect(service.deleteSellerReel('user-1', 'reel-1')).rejects.toThrow(
      ForbiddenException,
    );
  });

  it('computes real seller analytics aggregations and engagement rates', async () => {
    const { prisma, service } = makeMocks();
    prisma.account.findFirst.mockResolvedValue({ id: 'acc-1' });
    prisma.sectionMembership.findFirst.mockResolvedValue({ id: 'mem-1' });
    prisma.reel.count
      .mockResolvedValueOnce(4) // total
      .mockResolvedValueOnce(2) // published
      .mockResolvedValueOnce(1) // pending
      .mockResolvedValueOnce(1); // rejected
    prisma.reel.aggregate.mockResolvedValue({
      _sum: {
        viewsCount: 200,
        uniqueViewsCount: 150,
        likesCount: 20,
        commentsCount: 5,
        savesCount: 10,
        sharesCount: 5,
      },
    });
    prisma.reel.findMany.mockResolvedValue([
      {
        id: 'r1',
        title: 'Top Reel',
        sectionSlug: 'cars',
        moderationStatus: 'APPROVED',
        viewsCount: 100,
        uniqueViewsCount: 80,
        likesCount: 10,
        commentsCount: 2,
        savesCount: 3,
        sharesCount: 5,
        coverImageUrl: null,
        videoAsset: { streamThumbnailUrl: 'https://cdn.example/t.jpg' },
      },
    ]);
    prisma.reelViewEvent.aggregate.mockResolvedValue({
      _count: { _all: 40 },
      _avg: { watchDurationMs: 12345.6 },
    });
    prisma.reelViewEvent.count.mockResolvedValue(10);

    const res = await service.getSellerAnalytics('user-1', {
      sectionSlug: 'cars',
      periodDays: 7,
    });

    expect(res.periodDays).toBe(7);
    expect(res.overview.totalReels).toBe(4);
    expect(res.overview.views).toBe(200);
    expect(res.engagement.engagementRatePct).toBe(20); // (20+5+10+5)/200*100
    expect(res.engagement.avgWatchDurationMs).toBe(12346);
    expect(res.engagement.completionRatePct).toBe(25); // 10/40*100
    expect(res.topReels[0].engagementRatePct).toBe(20);
    expect(prisma.reel.aggregate).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          accountId: 'acc-1',
          sectionSlug: 'cars',
        }),
      }),
    );
  });

  it('returns zeroed rates safely when seller has zero views', async () => {
    const { prisma, service } = makeMocks();
    prisma.account.findFirst.mockResolvedValue({ id: 'acc-1' });
    prisma.reel.count.mockResolvedValue(0);
    prisma.reel.aggregate.mockResolvedValue({
      _sum: {
        viewsCount: null,
        uniqueViewsCount: null,
        likesCount: null,
        commentsCount: null,
        savesCount: null,
        sharesCount: null,
      },
    });
    prisma.reel.findMany.mockResolvedValue([]);
    prisma.reelViewEvent.aggregate.mockResolvedValue({
      _count: { _all: 0 },
      _avg: { watchDurationMs: null },
    });
    prisma.reelViewEvent.count.mockResolvedValue(0);

    const res = await service.getSellerAnalytics('user-1');
    expect(res.engagement.engagementRatePct).toBe(0);
    expect(res.engagement.completionRatePct).toBe(0);
    expect(res.engagement.avgWatchDurationMs).toBe(0);
    expect(res.topReels).toEqual([]);
  });

  it('rejects analytics request for an unauthorized section', async () => {
    const { prisma, service } = makeMocks();
    prisma.account.findFirst.mockResolvedValue({ id: 'acc-1' });
    prisma.sectionMembership.findFirst.mockResolvedValue(null);
    prisma.sellerCategoryPermission.findFirst.mockResolvedValue(null);

    await expect(
      service.getSellerAnalytics('user-1', { sectionSlug: 'fashion' }),
    ).rejects.toThrow(ForbiddenException);
  });
});
