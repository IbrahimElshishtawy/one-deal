import {
  Injectable,
  NotFoundException,
  BadRequestException,
  ForbiddenException,
} from '@nestjs/common';
import { createHash } from 'crypto';
import {
  ReelModerationStatus,
  ReelProcessingStatus,
  ReelPublicationStatus,
} from '@prisma/client';
import { PrismaService } from '../../../core/database/prisma.service';
import { CloudflareStreamService } from './cloudflare-stream.service';

export interface ReelFeedCursor {
  publishedAt: string;
  id: string;
}

export interface SavedReelCursor {
  savedAt: string;
  id: string;
}

export function encodeReelCursor(cursor: ReelFeedCursor): string {
  return Buffer.from(JSON.stringify(cursor), 'utf8').toString('base64url');
}

export function encodeSavedReelCursor(cursor: SavedReelCursor): string {
  return Buffer.from(JSON.stringify(cursor), 'utf8').toString('base64url');
}

export function decodeSavedReelCursor(raw?: string): SavedReelCursor | null {
  if (!raw) return null;
  try {
    const parsed = JSON.parse(
      Buffer.from(raw, 'base64url').toString('utf8'),
    ) as Partial<SavedReelCursor>;
    if (
      typeof parsed.savedAt !== 'string' ||
      !Number.isFinite(Date.parse(parsed.savedAt)) ||
      typeof parsed.id !== 'string' ||
      !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(
        parsed.id,
      )
    ) {
      throw new Error('Invalid saved reel cursor');
    }
    return { savedAt: parsed.savedAt, id: parsed.id };
  } catch {
    throw new BadRequestException('Invalid pagination cursor');
  }
}

export function decodeReelCursor(raw?: string): ReelFeedCursor | null {
  if (!raw || raw.trim().length === 0) return null;
  try {
    const parsed = JSON.parse(
      Buffer.from(raw, 'base64url').toString('utf8'),
    ) as Partial<ReelFeedCursor>;
    if (
      typeof parsed.publishedAt !== 'string' ||
      !Number.isFinite(Date.parse(parsed.publishedAt)) ||
      typeof parsed.id !== 'string' ||
      parsed.id.length < 1 ||
      parsed.id.length > 128
    ) {
      throw new Error('Invalid reel feed cursor');
    }
    return { publishedAt: parsed.publishedAt, id: parsed.id };
  } catch {
    throw new BadRequestException('Invalid pagination cursor');
  }
}

@Injectable()
export class ReelsFeedService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly streamService: CloudflareStreamService,
  ) {}

  private readonly publicReelWhere = {
    deletedAt: null,
    publicationStatus: ReelPublicationStatus.PUBLISHED,
    moderationStatus: ReelModerationStatus.APPROVED,
    processingStatus: ReelProcessingStatus.READY,
    account: {
      is: {
        deletedAt: null,
        isActive: true,
        verificationStatus: 'approved',
      },
    },
  };

  private async requirePublicReel(tx: any, reelId: string): Promise<void> {
    const reel = await tx.reel.findFirst({
      where: { id: reelId, ...this.publicReelWhere },
      select: { id: true },
    });
    if (!reel) throw new NotFoundException('Reel not found');
  }

  private playbackForAsset(
    asset?: {
      streamUid?: string | null;
      requireSignedUrls?: boolean;
    } | null,
  ) {
    if (!asset?.streamUid) return null;
    const token = asset.requireSignedUrls
      ? this.streamService.signPlaybackToken(asset.streamUid)
      : null;
    return this.streamService.buildPlaybackUrls(asset.streamUid, token);
  }

  private toPublicReel(reel: any) {
    const asset = reel.videoAsset;
    return {
      id: reel.id,
      accountId: reel.accountId,
      sectionSlug: reel.sectionSlug,
      categoryId: reel.categoryId,
      linkedListingId: reel.linkedListingId,
      title: reel.title,
      caption: reel.caption,
      tags: reel.tags,
      coverImageUrl: reel.coverImageUrl,
      language: reel.language,
      publishedAt: reel.publishedAt,
      createdAt: reel.createdAt,
      viewsCount: reel.viewsCount,
      uniqueViewsCount: reel.uniqueViewsCount,
      likesCount: reel.likesCount,
      commentsCount: reel.commentsCount,
      savesCount: reel.savesCount,
      sharesCount: reel.sharesCount,
      videoAsset: asset
        ? {
            streamUid: asset.streamUid,
            durationSeconds: asset.durationSeconds,
            width: asset.width,
            height: asset.height,
            aspectRatio: asset.aspectRatio,
            streamThumbnailUrl: asset.streamThumbnailUrl,
          }
        : null,
      account: reel.account,
      linkedListing: reel.linkedListing,
      ...(Array.isArray(reel.linkedEntities)
        ? {
            linkedEntities: reel.linkedEntities.map((entity: any) => ({
              id: entity.id,
              entityType: entity.entityType,
              listingId: entity.listingId,
              entityId: entity.entityId,
              ctaType: entity.ctaType,
              sortOrder: entity.sortOrder,
            })),
          }
        : {}),
    };
  }

  async listFeed(params: {
    viewerUserId?: string;
    sectionSlug?: string;
    accountId?: string;
    followingOnly?: boolean;
    cursor?: string;
    limit?: number;
  }) {
    const take = Math.min(30, Math.max(1, params.limit ?? 15));
    const decoded = decodeReelCursor(params.cursor);

    let followingAccountIds: string[] | undefined;
    if (params.followingOnly) {
      if (!params.viewerUserId) {
        return { items: [], nextCursor: null, hasMore: false };
      }
      const follows = await this.prisma.accountFollow.findMany({
        where: { followerUserId: params.viewerUserId },
        select: { accountId: true },
        take: 500,
      });
      followingAccountIds = follows.map((f) => f.accountId);
      if (followingAccountIds.length === 0) {
        return { items: [], nextCursor: null, hasMore: false };
      }
    }

    const where: any = {
      ...this.publicReelWhere,
      ...(params.sectionSlug ? { sectionSlug: params.sectionSlug } : {}),
      ...(params.accountId ? { accountId: params.accountId } : {}),
      ...(followingAccountIds
        ? { accountId: { in: followingAccountIds } }
        : {}),
      ...(decoded
        ? {
            OR: [
              { publishedAt: { lt: new Date(decoded.publishedAt) } },
              {
                publishedAt: new Date(decoded.publishedAt),
                id: { lt: decoded.id },
              },
            ],
          }
        : {}),
    };

    const rows = await this.prisma.reel.findMany({
      where,
      orderBy: [{ publishedAt: 'desc' }, { id: 'desc' }],
      take: take + 1,
      include: {
        videoAsset: {
          select: {
            streamUid: true,
            durationSeconds: true,
            width: true,
            height: true,
            aspectRatio: true,
            streamThumbnailUrl: true,
            requireSignedUrls: true,
          },
        },
        account: {
          select: {
            id: true,
            displayName: true,
            logoUrl: true,
            verificationStatus: true,
          },
        },
        linkedListing: {
          select: {
            id: true,
            title: true,
            price: true,
            currency: true,
          },
        },
      },
    });

    const hasMore = rows.length > take;
    const pageRows = hasMore ? rows.slice(0, take) : rows;
    const reelIds = pageRows.map((r) => r.id);

    let likedSet = new Set<string>();
    let savedSet = new Set<string>();
    if (params.viewerUserId && reelIds.length > 0) {
      const [likes, saves] = await Promise.all([
        this.prisma.reelLike.findMany({
          where: { userId: params.viewerUserId, reelId: { in: reelIds } },
          select: { reelId: true },
        }),
        this.prisma.reelSave.findMany({
          where: { userId: params.viewerUserId, reelId: { in: reelIds } },
          select: { reelId: true },
        }),
      ]);
      likedSet = new Set(likes.map((l) => l.reelId));
      savedSet = new Set(saves.map((s) => s.reelId));
    }

    const items = pageRows.map((r) => {
      return {
        ...this.toPublicReel(r),
        isLiked: likedSet.has(r.id),
        isSaved: savedSet.has(r.id),
        playback: this.playbackForAsset(r.videoAsset),
      };
    });

    const last = pageRows[pageRows.length - 1];
    const nextCursor =
      hasMore && last?.publishedAt
        ? encodeReelCursor({
            publishedAt: last.publishedAt.toISOString(),
            id: last.id,
          })
        : null;

    return { items, nextCursor, hasMore };
  }

  async listSavedReels(params: {
    userId: string;
    sectionSlug?: string;
    cursor?: string;
    limit?: number;
  }) {
    const take = Math.min(30, Math.max(1, params.limit ?? 15));
    const decoded = decodeSavedReelCursor(params.cursor);
    const rows = await this.prisma.reelSave.findMany({
      where: {
        userId: params.userId,
        reel: {
          is: {
            ...this.publicReelWhere,
            ...(params.sectionSlug ? { sectionSlug: params.sectionSlug } : {}),
          },
        },
        ...(decoded
          ? {
              OR: [
                { createdAt: { lt: new Date(decoded.savedAt) } },
                {
                  createdAt: new Date(decoded.savedAt),
                  id: { lt: decoded.id },
                },
              ],
            }
          : {}),
      },
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
      take: take + 1,
      include: {
        reel: {
          include: {
            videoAsset: {
              select: {
                streamUid: true,
                durationSeconds: true,
                width: true,
                height: true,
                aspectRatio: true,
                streamThumbnailUrl: true,
                requireSignedUrls: true,
              },
            },
            account: {
              select: {
                id: true,
                displayName: true,
                logoUrl: true,
                verificationStatus: true,
              },
            },
            linkedListing: {
              select: { id: true, title: true, price: true, currency: true },
            },
          },
        },
      },
    });

    const hasMore = rows.length > take;
    const pageRows = hasMore ? rows.slice(0, take) : rows;
    const reelIds = pageRows.map((save) => save.reel.id);
    const likes =
      reelIds.length > 0
        ? await this.prisma.reelLike.findMany({
            where: { userId: params.userId, reelId: { in: reelIds } },
            select: { reelId: true },
          })
        : [];
    const likedSet = new Set(likes.map((like) => like.reelId));

    const items = pageRows.map(({ reel }) => ({
      ...this.toPublicReel(reel),
      isLiked: likedSet.has(reel.id),
      isSaved: true,
      playback: this.playbackForAsset(reel.videoAsset),
    }));

    const last = pageRows[pageRows.length - 1];
    const nextCursor =
      hasMore && last
        ? encodeSavedReelCursor({
            savedAt: last.createdAt.toISOString(),
            id: last.id,
          })
        : null;

    return { items, nextCursor, hasMore };
  }

  async getReelById(reelId: string, viewerUserId?: string) {
    const reel = await this.prisma.reel.findFirst({
      where: {
        id: reelId,
        ...this.publicReelWhere,
      },
      include: {
        videoAsset: {
          select: {
            streamUid: true,
            durationSeconds: true,
            width: true,
            height: true,
            aspectRatio: true,
            streamThumbnailUrl: true,
            requireSignedUrls: true,
          },
        },
        account: {
          select: {
            id: true,
            displayName: true,
            logoUrl: true,
            verificationStatus: true,
          },
        },
        linkedListing: {
          select: { id: true, title: true, price: true, currency: true },
        },
        linkedEntities: {
          select: {
            id: true,
            entityType: true,
            listingId: true,
            entityId: true,
            ctaType: true,
            sortOrder: true,
          },
        },
      },
    });
    if (!reel) throw new NotFoundException('Reel not found');

    let isLiked = false;
    let isSaved = false;
    if (viewerUserId) {
      const [like, save] = await Promise.all([
        this.prisma.reelLike.findUnique({
          where: { uq_reel_likes_reel_user: { reelId, userId: viewerUserId } },
        }),
        this.prisma.reelSave.findUnique({
          where: { uq_reel_saves_reel_user: { reelId, userId: viewerUserId } },
        }),
      ]);
      isLiked = Boolean(like);
      isSaved = Boolean(save);
    }

    return {
      ...this.toPublicReel(reel),
      isLiked,
      isSaved,
      playback: this.playbackForAsset(reel.videoAsset),
    };
  }

  async toggleLike(reelId: string, userId: string) {
    return this.prisma.$transaction(async (tx) => {
      await this.requirePublicReel(tx, reelId);
      const existing = await tx.reelLike.findUnique({
        where: { uq_reel_likes_reel_user: { reelId, userId } },
      });
      if (existing) {
        await tx.reelLike.delete({ where: { id: existing.id } });
        const updated = await tx.reel.update({
          where: { id: reelId },
          data: { likesCount: { decrement: 1 } },
          select: { likesCount: true },
        });
        return { liked: false, likesCount: Math.max(0, updated.likesCount) };
      }

      await tx.reelLike.create({ data: { reelId, userId } });
      const updated = await tx.reel.update({
        where: { id: reelId },
        data: { likesCount: { increment: 1 } },
        select: { likesCount: true },
      });
      return { liked: true, likesCount: updated.likesCount };
    });
  }

  async toggleSave(reelId: string, userId: string) {
    return this.prisma.$transaction(async (tx) => {
      await this.requirePublicReel(tx, reelId);
      const existing = await tx.reelSave.findUnique({
        where: { uq_reel_saves_reel_user: { reelId, userId } },
      });
      if (existing) {
        await tx.reelSave.delete({ where: { id: existing.id } });
        const updated = await tx.reel.update({
          where: { id: reelId },
          data: { savesCount: { decrement: 1 } },
          select: { savesCount: true },
        });
        return { saved: false, savesCount: Math.max(0, updated.savesCount) };
      }

      await tx.reelSave.create({ data: { reelId, userId } });
      const updated = await tx.reel.update({
        where: { id: reelId },
        data: { savesCount: { increment: 1 } },
        select: { savesCount: true },
      });
      return { saved: true, savesCount: updated.savesCount };
    });
  }

  async recordView(
    reelId: string,
    viewerKey: string,
    watchDurationMs = 0,
    completed = false,
  ) {
    if (
      !Number.isFinite(watchDurationMs) ||
      watchDurationMs < 0 ||
      watchDurationMs > 600_000
    ) {
      throw new BadRequestException(
        'watchDurationMs must be between 0 and 600000 milliseconds',
      );
    }
    const viewerHash = createHash('sha256').update(viewerKey).digest('hex');
    const now = new Date();
    const viewDay = new Date(
      Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate()),
    );

    return this.prisma.$transaction(async (tx) => {
      await this.requirePublicReel(tx, reelId);
      const existing = await tx.reelViewEvent.findUnique({
        where: {
          uq_reel_view_daily_viewer: { reelId, viewerHash, viewDay },
        },
      });

      if (existing) {
        await tx.reelViewEvent.update({
          where: { id: existing.id },
          data: {
            watchDurationMs: Math.max(
              existing.watchDurationMs,
              watchDurationMs,
            ),
            completed: existing.completed || completed,
          },
        });
        const updated = await tx.reel.findUnique({
          where: { id: reelId },
          select: { viewsCount: true, uniqueViewsCount: true },
        });
        return { ...updated, unique: false };
      }

      await tx.reelViewEvent.create({
        data: {
          reelId,
          viewerHash,
          viewDay,
          watchDurationMs: Math.max(0, watchDurationMs),
          completed,
        },
      });
      const updated = await tx.reel.update({
        where: { id: reelId },
        data: {
          viewsCount: { increment: 1 },
          uniqueViewsCount: { increment: 1 },
        },
        select: { viewsCount: true, uniqueViewsCount: true },
      });
      return { ...updated, unique: true };
    });
  }

  async recordShare(reelId: string) {
    const updated = await this.prisma.$transaction(async (tx) => {
      await this.requirePublicReel(tx, reelId);
      return tx.reel.update({
        where: { id: reelId },
        data: { sharesCount: { increment: 1 } },
        select: { sharesCount: true },
      });
    });
    return updated;
  }

  async listComments(reelId: string, page = 1, limit = 20) {
    await this.requirePublicReel(this.prisma, reelId);
    const take = Math.min(50, Math.max(1, limit));
    const skip = (Math.max(1, page) - 1) * take;
    const [items, total] = await Promise.all([
      this.prisma.reelComment.findMany({
        where: {
          reelId,
          parentCommentId: null,
          deletedAt: null,
          moderationStatus: 'approved',
        },
        include: {
          user: { select: { id: true, fullName: true, avatarUrl: true } },
          replies: {
            where: { deletedAt: null, moderationStatus: 'approved' },
            include: {
              user: { select: { id: true, fullName: true, avatarUrl: true } },
            },
            orderBy: { createdAt: 'asc' },
            take: 10,
          },
        },
        orderBy: { createdAt: 'desc' },
        skip,
        take,
      }),
      this.prisma.reelComment.count({
        where: {
          reelId,
          parentCommentId: null,
          deletedAt: null,
          moderationStatus: 'approved',
        },
      }),
    ]);
    return { items, total, page, limit: take };
  }

  async createComment(
    reelId: string,
    userId: string,
    body: string,
    parentCommentId?: string,
  ) {
    const trimmed = (body ?? '').trim();
    if (trimmed.length < 1 || trimmed.length > 1000) {
      throw new BadRequestException('Comment body must be 1-1000 characters');
    }

    return this.prisma.$transaction(async (tx) => {
      const reel = await tx.reel.findFirst({
        where: { id: reelId, ...this.publicReelWhere },
        select: { id: true },
      });
      if (!reel) throw new NotFoundException('Reel not found');

      if (parentCommentId) {
        const parent = await tx.reelComment.findFirst({
          where: { id: parentCommentId, reelId, deletedAt: null },
          select: { id: true },
        });
        if (!parent) throw new NotFoundException('Parent comment not found');
      }

      const comment = await tx.reelComment.create({
        data: {
          reelId,
          userId,
          parentCommentId: parentCommentId ?? null,
          body: trimmed,
        },
        include: {
          user: { select: { id: true, fullName: true, avatarUrl: true } },
        },
      });
      await tx.reel.update({
        where: { id: reelId },
        data: { commentsCount: { increment: 1 } },
      });
      return comment;
    });
  }

  async deleteComment(commentId: string, userId: string) {
    return this.prisma.$transaction(async (tx) => {
      const comment = await tx.reelComment.findFirst({
        where: { id: commentId, deletedAt: null },
      });
      if (!comment) throw new NotFoundException('Comment not found');
      if (comment.userId !== userId) {
        throw new ForbiddenException('You can only delete your own comments');
      }
      await tx.reelComment.update({
        where: { id: commentId },
        data: { deletedAt: new Date() },
      });
      await tx.reel.update({
        where: { id: comment.reelId },
        data: { commentsCount: { decrement: 1 } },
      });
      return { deleted: true };
    });
  }
}
