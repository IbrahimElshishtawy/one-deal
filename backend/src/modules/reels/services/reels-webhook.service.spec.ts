import { UnauthorizedException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { ReelsWebhookService } from './reels-webhook.service';

describe('ReelsWebhookService', () => {
  const makeMocks = (opts: { hasSecret?: boolean; nodeEnv?: string } = {}) => {
    const prisma: any = {
      reelWebhookEvent: { create: jest.fn() },
      reelVideoAsset: { findUnique: jest.fn(), update: jest.fn() },
      reel: { update: jest.fn() },
      listingMedia: { updateMany: jest.fn() },
      $transaction: jest.fn((cb: any) => cb(prisma)),
    };

    const cloudflareStream: any = {
      hasWebhookSecret: jest.fn(() => opts.hasSecret ?? false),
      parseSignatureHeader: jest.fn(() => ({
        time: '1700000000',
        sig1: 'a'.repeat(64),
      })),
      isTimestampFresh: jest.fn(() => true),
      verifyWebhookSignature: jest.fn(() => true),
    };

    const config: any = {
      get: jest.fn((key: string, def: any) =>
        key === 'NODE_ENV' ? (opts.nodeEnv ?? 'test') : def,
      ),
    } as unknown as ConfigService;

    const service = new ReelsWebhookService(prisma, cloudflareStream, config);
    return { prisma, cloudflareStream, service };
  };

  it('rejects missing signature in production', async () => {
    const { service } = makeMocks({ hasSecret: true, nodeEnv: 'production' });
    await expect(
      service.handleCloudflareWebhook({
        uid: 'uid123456',
        readyToStream: true,
      }),
    ).rejects.toThrow(UnauthorizedException);
  });

  it('returns duplicate: true on idempotent replay (P2002)', async () => {
    const { prisma, service } = makeMocks();
    prisma.reelWebhookEvent.create.mockRejectedValue({ code: 'P2002' });

    const res = await service.handleCloudflareWebhook({
      uid: 'uid123456',
      readyToStream: true,
    });

    expect(res).toEqual({ received: true, duplicate: true });
    expect(prisma.reelVideoAsset.findUnique).not.toHaveBeenCalled();
  });

  it('updates ReelVideoAsset by unique streamUid and syncs Reel.processingStatus', async () => {
    const { prisma, service } = makeMocks();
    prisma.reelWebhookEvent.create.mockResolvedValue({ id: 'evt-1' });
    prisma.reelVideoAsset.findUnique.mockResolvedValue({
      id: 'asset-1',
      reelId: 'reel-1',
    });

    const res = await service.handleCloudflareWebhook({
      uid: 'uid123456',
      readyToStream: true,
      duration: 24.5,
      input: { width: 1080, height: 1920 },
      thumbnail: 'https://videodelivery.net/uid123456/thumbnails/thumbnail.jpg',
    });

    expect(res).toEqual({ received: true });
    expect(prisma.reelVideoAsset.findUnique).toHaveBeenCalledWith({
      where: { streamUid: 'uid123456' },
      select: { id: true, reelId: true },
    });
    expect(prisma.reelVideoAsset.update).toHaveBeenCalledWith({
      where: { id: 'asset-1' },
      data: expect.objectContaining({
        processingStatus: 'READY',
        durationSeconds: 24.5,
        width: 1080,
        height: 1920,
        aspectRatio: '1080:1920',
      }),
    });
    expect(prisma.reel.update).toHaveBeenCalledWith({
      where: { id: 'reel-1' },
      data: { processingStatus: 'READY' },
    });
  });
});
