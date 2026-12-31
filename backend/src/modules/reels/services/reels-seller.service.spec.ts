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
});
