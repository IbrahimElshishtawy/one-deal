import { BadRequestException, ForbiddenException } from '@nestjs/common';
import {
  ReelsFeedService,
  decodeReelCursor,
  encodeReelCursor,
} from './reels-feed.service';

describe('ReelsFeedService', () => {
  const makePrisma = () => ({
    accountFollow: { findMany: jest.fn() },
    reel: {
      findMany: jest.fn(),
      findFirst: jest.fn(),
      update: jest.fn(),
    },
    reelLike: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
      delete: jest.fn(),
    },
    reelSave: {
      findMany: jest.fn(),
      findUnique: jest.fn(),
      create: jest.fn(),
      delete: jest.fn(),
    },
    reelViewEvent: {
      findUnique: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
    },
    reelComment: {
      findMany: jest.fn(),
      findFirst: jest.fn(),
      count: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
    },
    $transaction: jest.fn(),
  });

  const streamService: any = {
    buildPlaybackUrls: jest.fn((uid: string) => ({
      hlsUrl: `https://stream.example/${uid}/manifest/video.m3u8`,
    })),
  };

  let prisma: ReturnType<typeof makePrisma>;
  let service: ReelsFeedService;

  beforeEach(() => {
    prisma = makePrisma();
    prisma.$transaction = jest.fn((cb: any) => cb(prisma));
    service = new ReelsFeedService(prisma as any, streamService);
  });

  it('encodes and decodes cursor round-trip and rejects invalid cursor', () => {
    const cursor = { publishedAt: '2027-01-01T10:00:00.000Z', id: 'abc-123' };
    const encoded = encodeReelCursor(cursor);
    expect(decodeReelCursor(encoded)).toEqual(cursor);
    expect(decodeReelCursor(undefined)).toBeNull();
    expect(() => decodeReelCursor('not-valid-base64-json')).toThrow(
      BadRequestException,
    );
  });

  it('returns empty feed for followingOnly when viewer is anonymous', async () => {
    const res = await service.listFeed({ followingOnly: true });
    expect(res).toEqual({ items: [], nextCursor: null, hasMore: false });
  });

  it('paginates feed with cursor and hydrates like/save state', async () => {
    const now = new Date('2027-01-01T10:00:00.000Z');
    prisma.reel.findMany.mockResolvedValue([
      {
        id: 'r1',
        publishedAt: now,
        videoAsset: { streamUid: 'uid1' },
      },
      {
        id: 'r2',
        publishedAt: now,
        videoAsset: { streamUid: 'uid2' },
      },
    ]);
    prisma.reelLike.findMany.mockResolvedValue([{ reelId: 'r1' }]);
    prisma.reelSave.findMany.mockResolvedValue([]);

    const res = await service.listFeed({ viewerUserId: 'u1', limit: 1 });
    expect(res.items).toHaveLength(1);
    expect(res.items[0].isLiked).toBe(true);
    expect(res.items[0].isSaved).toBe(false);
    expect(res.hasMore).toBe(true);
    expect(res.nextCursor).toBeTruthy();
  });

  it('toggles like on and off atomically', async () => {
    prisma.reelLike.findUnique.mockResolvedValueOnce(null);
    prisma.reel.findFirst.mockResolvedValueOnce({ id: 'r1' });
    prisma.reel.update.mockResolvedValueOnce({ likesCount: 1 });
    const liked = await service.toggleLike('r1', 'u1');
    expect(liked).toEqual({ liked: true, likesCount: 1 });

    prisma.reelLike.findUnique.mockResolvedValueOnce({ id: 'l1' });
    prisma.reel.update.mockResolvedValueOnce({ likesCount: 0 });
    const unliked = await service.toggleLike('r1', 'u1');
    expect(unliked).toEqual({ liked: false, likesCount: 0 });
  });

  it('rejects deleting another user comment with ForbiddenException', async () => {
    prisma.reelComment.findFirst.mockResolvedValue({
      id: 'c1',
      reelId: 'r1',
      userId: 'owner-user',
    });
    await expect(service.deleteComment('c1', 'other-user')).rejects.toThrow(
      ForbiddenException,
    );
  });

  it('records unique view on first daily view and non-unique on repeat', async () => {
    prisma.reelViewEvent.findUnique.mockResolvedValueOnce(null);
    prisma.reel.update.mockResolvedValueOnce({
      viewsCount: 1,
      uniqueViewsCount: 1,
    });
    const first = await service.recordView('r1', 'u1', 5000, false);
    expect(first.unique).toBe(true);

    prisma.reelViewEvent.findUnique.mockResolvedValueOnce({
      id: 'v1',
      watchDurationMs: 5000,
      completed: false,
    });
    prisma.reel.update.mockResolvedValueOnce({
      viewsCount: 2,
      uniqueViewsCount: 1,
    });
    const second = await service.recordView('r1', 'u1', 9000, true);
    expect(second.unique).toBe(false);
  });

  it('rejects negative or excessively large watchDurationMs', async () => {
    await expect(service.recordView('r1', 'u1', -100, false)).rejects.toThrow(
      BadRequestException,
    );
    await expect(
      service.recordView('r1', 'u1', 700_000, false),
    ).rejects.toThrow(BadRequestException);
    await expect(
      service.recordView('r1', 'u1', Number.NaN, false),
    ).rejects.toThrow(BadRequestException);
  });
});
