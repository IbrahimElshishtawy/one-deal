import {
  Injectable,
  NotFoundException,
  BadRequestException,
  ConflictException,
} from '@nestjs/common';
import {
  ReelModerationActorType,
  ReelModerationStatus,
  ReelPublicationStatus,
  ReelProcessingStatus,
} from '@prisma/client';
import { PrismaService } from '../../../core/database/prisma.service';

@Injectable()
export class AdminReelsService {
  constructor(private readonly prisma: PrismaService) {}

  async listReels(params: {
    page?: number;
    limit?: number;
    moderationStatus?: ReelModerationStatus;
    sectionSlug?: string;
    search?: string;
  }) {
    const take = Math.min(50, Math.max(1, params.limit ?? 20));
    const page = Math.max(1, params.page ?? 1);
    const skip = (page - 1) * take;
    const trimmedSearch = params.search?.trim();
    const where: any = {
      deletedAt: null,
      ...(params.moderationStatus
        ? { moderationStatus: params.moderationStatus }
        : {}),
      ...(params.sectionSlug ? { sectionSlug: params.sectionSlug } : {}),
      ...(trimmedSearch
        ? {
            OR: [
              { title: { contains: trimmedSearch, mode: 'insensitive' } },
              { caption: { contains: trimmedSearch, mode: 'insensitive' } },
            ],
          }
        : {}),
    };

    const [items, total] = await Promise.all([
      this.prisma.reel.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        skip,
        take,
        include: {
          account: { select: { id: true, displayName: true } },
          creator: { select: { id: true, fullName: true } },
          videoAsset: {
            select: {
              streamUid: true,
              processingStatus: true,
              durationSeconds: true,
              streamThumbnailUrl: true,
            },
          },
        },
      }),
      this.prisma.reel.count({ where }),
    ]);

    return { items, total, page, limit: take };
  }

  async moderateReel(
    reelId: string,
    staffId: string,
    action: 'APPROVE' | 'REJECT' | 'REMOVE' | 'RESTORE',
    reason?: string,
  ) {
    if ((action === 'REJECT' || action === 'REMOVE') && !reason?.trim()) {
      throw new BadRequestException(
        `Reason is required when action is ${action}`,
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const reel = await tx.reel.findFirst({
        where: { id: reelId },
      });
      if (!reel) throw new NotFoundException('Reel not found');

      if (
        action === 'APPROVE' &&
        reel.processingStatus !== ReelProcessingStatus.READY
      ) {
        throw new ConflictException(
          'A reel must finish video processing before it can be approved',
        );
      }

      let nextModeration = reel.moderationStatus;
      let nextPublication = reel.publicationStatus;
      let deletedAt: Date | null | undefined = undefined;
      let publishedAt: Date | null | undefined = undefined;

      if (action === 'APPROVE') {
        nextModeration = ReelModerationStatus.APPROVED;
        nextPublication = ReelPublicationStatus.PUBLISHED;
        publishedAt = reel.publishedAt ?? new Date();
      } else if (action === 'REJECT') {
        nextModeration = ReelModerationStatus.REJECTED;
        nextPublication = ReelPublicationStatus.UNPUBLISHED;
      } else if (action === 'REMOVE') {
        nextModeration = ReelModerationStatus.SUSPENDED;
        nextPublication = ReelPublicationStatus.UNPUBLISHED;
        deletedAt = new Date();
      } else if (action === 'RESTORE') {
        nextModeration = ReelModerationStatus.APPROVED;
        nextPublication = ReelPublicationStatus.PUBLISHED;
        deletedAt = null;
      }

      const updated = await tx.reel.update({
        where: { id: reelId },
        data: {
          moderationStatus: nextModeration,
          publicationStatus: nextPublication,
          reviewedByStaffId: staffId,
          reviewedAt: new Date(),
          ...(reason ? { rejectionReason: reason.trim() } : {}),
          ...(deletedAt !== undefined ? { deletedAt } : {}),
          ...(publishedAt !== undefined ? { publishedAt } : {}),
        },
      });

      await tx.reelModerationHistory.create({
        data: {
          reelId,
          actorType: ReelModerationActorType.STAFF,
          staffId,
          action,
          previousStatus: reel.moderationStatus,
          newStatus: nextModeration,
          notes: reason?.trim() ?? null,
        },
      });

      return updated;
    });
  }

  async getAnalyticsSummary() {
    const [total, published, pending, rejected, aggregates] = await Promise.all(
      [
        this.prisma.reel.count({ where: { deletedAt: null } }),
        this.prisma.reel.count({
          where: {
            deletedAt: null,
            publicationStatus: ReelPublicationStatus.PUBLISHED,
            moderationStatus: ReelModerationStatus.APPROVED,
          },
        }),
        this.prisma.reel.count({
          where: {
            deletedAt: null,
            moderationStatus: ReelModerationStatus.PENDING_REVIEW,
          },
        }),
        this.prisma.reel.count({
          where: {
            deletedAt: null,
            moderationStatus: ReelModerationStatus.REJECTED,
          },
        }),
        this.prisma.reel.aggregate({
          where: { deletedAt: null },
          _sum: {
            viewsCount: true,
            likesCount: true,
            commentsCount: true,
            savesCount: true,
            sharesCount: true,
          },
        }),
      ],
    );

    return {
      totalReels: total,
      publishedReels: published,
      pendingReviewReels: pending,
      rejectedReels: rejected,
      engagement: {
        views: aggregates._sum.viewsCount ?? 0,
        likes: aggregates._sum.likesCount ?? 0,
        comments: aggregates._sum.commentsCount ?? 0,
        saves: aggregates._sum.savesCount ?? 0,
        shares: aggregates._sum.sharesCount ?? 0,
      },
    };
  }
}
