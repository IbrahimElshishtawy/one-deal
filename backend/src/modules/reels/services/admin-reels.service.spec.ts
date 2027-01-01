import { BadRequestException, NotFoundException } from '@nestjs/common';
import { ReelModerationStatus, ReelPublicationStatus } from '@prisma/client';
import { AdminReelsService } from './admin-reels.service';

describe('AdminReelsService', () => {
  const makePrisma = () => ({
    reel: {
      findMany: jest.fn(),
      findFirst: jest.fn(),
      count: jest.fn(),
      update: jest.fn(),
      aggregate: jest.fn(),
    },
    reelModerationHistory: {
      create: jest.fn(),
    },
    $transaction: jest.fn(),
  });

  let prisma: ReturnType<typeof makePrisma>;
  let service: AdminReelsService;

  beforeEach(() => {
    prisma = makePrisma();
    prisma.$transaction = jest.fn((cb: any) => cb(prisma));
    service = new AdminReelsService(prisma as any);
  });

  it('requires a reason when rejecting or removing a reel', async () => {
    await expect(
      service.moderateReel('r1', 'staff-1', 'REJECT', ''),
    ).rejects.toThrow(BadRequestException);
    await expect(
      service.moderateReel('r1', 'staff-1', 'REMOVE', '   '),
    ).rejects.toThrow(BadRequestException);
  });

  it('throws NotFoundException when moderating missing reel', async () => {
    prisma.reel.findFirst.mockResolvedValue(null);
    await expect(
      service.moderateReel('missing', 'staff-1', 'APPROVE'),
    ).rejects.toThrow(NotFoundException);
  });

  it('approves and publishes a reel and records moderation history', async () => {
    prisma.reel.findFirst.mockResolvedValue({
      id: 'r1',
      moderationStatus: ReelModerationStatus.PENDING_REVIEW,
      publicationStatus: ReelPublicationStatus.UNPUBLISHED,
      processingStatus: 'READY',
      publishedAt: null,
    });
    prisma.reel.update.mockResolvedValue({
      id: 'r1',
      moderationStatus: ReelModerationStatus.APPROVED,
      publicationStatus: ReelPublicationStatus.PUBLISHED,
    });

    const res = await service.moderateReel('r1', 'staff-1', 'APPROVE');
    expect(res.moderationStatus).toBe(ReelModerationStatus.APPROVED);
    expect(prisma.reelModerationHistory.create).toHaveBeenCalledTimes(1);
  });

  it('does not publish a reel while video processing has failed or is incomplete', async () => {
    prisma.reel.findFirst.mockResolvedValue({
      id: 'r1',
      moderationStatus: ReelModerationStatus.PENDING_REVIEW,
      publicationStatus: ReelPublicationStatus.UNPUBLISHED,
      processingStatus: 'FAILED',
      publishedAt: null,
    });

    await expect(
      service.moderateReel('r1', 'staff-1', 'APPROVE'),
    ).rejects.toThrow('finish video processing');
    expect(prisma.reel.update).not.toHaveBeenCalled();
    expect(prisma.reelModerationHistory.create).not.toHaveBeenCalled();
  });

  it('returns analytics summary totals', async () => {
    prisma.reel.count
      .mockResolvedValueOnce(10)
      .mockResolvedValueOnce(6)
      .mockResolvedValueOnce(2)
      .mockResolvedValueOnce(2);
    prisma.reel.aggregate.mockResolvedValue({
      _sum: {
        viewsCount: 500,
        likesCount: 40,
        commentsCount: 10,
        savesCount: 8,
        sharesCount: 5,
      },
    });

    const summary = await service.getAnalyticsSummary();
    expect(summary).toEqual({
      totalReels: 10,
      publishedReels: 6,
      pendingReviewReels: 2,
      rejectedReels: 2,
      engagement: {
        views: 500,
        likes: 40,
        comments: 10,
        saves: 8,
        shares: 5,
      },
    });
  });
});
