import {
  BadRequestException,
  ForbiddenException,
  NotFoundException,
} from '@nestjs/common';
import {
  ReelsFeedService,
  decodeReelCursor,
  decodeSavedReelCursor,
  encodeReelCursor,
  encodeSavedReelCursor,
} from './reels-feed.service';

describe('ReelsFeedService', () => {
  const makePrisma = () => ({
    accountFollow: { findMany: jest.fn() },
    reel: {
      findMany: jest.fn(),
      findFirst: jest.fn(),
      findUnique: jest.fn(),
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
    signPlaybackToken: jest.fn(() => 'signed-token'),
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

  it('encodes saved cursor and rejects malformed saved pagination input', () => {
    const cursor = {
      savedAt: '2027-01-01T10:00:00.000Z',
      id: '550e8400-e29b-41d4-a716-446655440000',
    };
    expect(decodeSavedReelCursor(encodeSavedReelCursor(cursor))).toEqual(
      cursor,
    );
    expect(() => decodeSavedReelCursor('not-a-cursor')).toThrow(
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

  it('lists only the caller saved reels with stable cursor ordering and isSaved', async () => {
    const savedAt = new Date('2027-01-01T10:00:00.000Z');
    prisma.reelSave.findMany.mockResolvedValue([
      {
        id: '550e8400-e29b-41d4-a716-446655440001',
        createdAt: savedAt,
        reel: {
          id: 'r1',
          sectionSlug: 'fashion',
          videoAsset: { streamUid: 'uid-fashion' },
        },
      },
      {
        id: '550e8400-e29b-41d4-a716-446655440002',
        createdAt: savedAt,
        reel: { id: 'r2', sectionSlug: 'cars', videoAsset: null },
      },
    ]);
    prisma.reelLike.findMany.mockResolvedValue([{ reelId: 'r1' }]);

    const result = await service.listSavedReels({
      userId: 'buyer-1',
      sectionSlug: 'fashion',
      limit: 1,
    });

    expect(prisma.reelSave.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: expect.objectContaining({
          userId: 'buyer-1',
          reel: {
            is: expect.objectContaining({
              sectionSlug: 'fashion',
              publicationStatus: 'PUBLISHED',
              moderationStatus: 'APPROVED',
              processingStatus: 'READY',
              deletedAt: null,
            }),
          },
        }),
        orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
        take: 2,
      }),
    );
    expect(result.items).toHaveLength(1);
    expect(result.items[0]).toMatchObject({
      id: 'r1',
      isSaved: true,
      isLiked: true,
    });
    expect(result.hasMore).toBe(true);
    expect(decodeSavedReelCursor(result.nextCursor!)?.id).toBe(
      '550e8400-e29b-41d4-a716-446655440001',
    );
  });

  it('keeps save and unsave counts consistent for an authenticated buyer', async () => {
    prisma.reel.findFirst.mockResolvedValue({ id: 'r1' });
    prisma.reelSave.findUnique
      .mockResolvedValueOnce(null)
      .mockResolvedValueOnce({ id: 'save-1' });
    prisma.reel.update
      .mockResolvedValueOnce({ savesCount: 1 })
      .mockResolvedValueOnce({ savesCount: 0 });

    await expect(service.toggleSave('r1', 'buyer-1')).resolves.toEqual({
      saved: true,
      savesCount: 1,
    });
    await expect(service.toggleSave('r1', 'buyer-1')).resolves.toEqual({
      saved: false,
      savesCount: 0,
    });
    expect(prisma.reelSave.create).toHaveBeenCalledWith({
      data: { reelId: 'r1', userId: 'buyer-1' },
    });
    expect(prisma.reelSave.delete).toHaveBeenCalledWith({
      where: { id: 'save-1' },
    });
  });

  it('does not expose moderation metadata or upload errors in public reel responses', async () => {
    prisma.reel.findFirst.mockResolvedValue({
      id: 'r1',
      accountId: 'account-1',
      creatorUserId: 'private-user-id',
      title: 'Public reel',
      moderationStatus: 'APPROVED',
      rejectionReason: 'internal note',
      videoAsset: {
        streamUid: 'uid123456',
        processingStatus: 'READY',
        errorMessage: 'private provider diagnostic',
        uploadExpiresAt: new Date('2027-01-02T10:00:00.000Z'),
        requireSignedUrls: true,
      },
      account: { id: 'account-1', displayName: 'Seller' },
      linkedListing: null,
    });
    prisma.reelLike.findUnique.mockResolvedValue(null);
    prisma.reelSave.findUnique.mockResolvedValue(null);

    const result = await service.getReelById('r1', 'buyer-1');
    expect(result).not.toHaveProperty('creatorUserId');
    expect(result).not.toHaveProperty('moderationStatus');
    expect(result).not.toHaveProperty('rejectionReason');
    expect(result.videoAsset).not.toHaveProperty('errorMessage');
    expect(result.videoAsset).not.toHaveProperty('uploadExpiresAt');
    expect(streamService.signPlaybackToken).toHaveBeenCalledWith('uid123456');
    expect(streamService.buildPlaybackUrls).toHaveBeenCalledWith(
      'uid123456',
      'signed-token',
    );
  });

  it('rejects a hidden reel before allowing save or like mutations', async () => {
    prisma.reel.findFirst.mockResolvedValue(null);
    await expect(service.toggleSave('hidden-reel', 'buyer-1')).rejects.toThrow(
      NotFoundException,
    );
    await expect(service.toggleLike('hidden-reel', 'buyer-1')).rejects.toThrow(
      NotFoundException,
    );
    expect(prisma.reelSave.create).not.toHaveBeenCalled();
    expect(prisma.reelLike.create).not.toHaveBeenCalled();
  });

  it('toggles like on and off atomically', async () => {
    prisma.reel.findFirst.mockResolvedValue({ id: 'r1' });
    prisma.reelLike.findUnique.mockResolvedValueOnce(null);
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
    prisma.reel.findFirst.mockResolvedValue({ id: 'r1' });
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
    prisma.reel.findUnique.mockResolvedValueOnce({
      viewsCount: 1,
      uniqueViewsCount: 1,
    });
    const second = await service.recordView('r1', 'u1', 9000, true);
    expect(second.unique).toBe(false);
    expect(second.viewsCount).toBe(1);
    expect(prisma.reel.update).toHaveBeenCalledTimes(1);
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
