import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
  Optional,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { PrismaService } from '../../../core/database/prisma.service';
import { MobileConfigService } from '../../mobile-config/mobile-config.service';
import { CloudflareStreamService } from './cloudflare-stream.service';
import {
  CreateReelDto,
  SellerReelsQueryDto,
  UpdateReelDto,
} from '../dto/reels.dto';

@Injectable()
export class ReelsSellerService {
  private readonly defaultMaxDurationSeconds: number;
  private readonly publicCdnDomain: string;

  constructor(
    private readonly prisma: PrismaService,
    private readonly cloudflareStream: CloudflareStreamService,
    private readonly configService: ConfigService,
    @Optional() private readonly mobileConfig?: MobileConfigService,
  ) {
    this.defaultMaxDurationSeconds = this.configService.get<number>(
      'REELS_MAX_DURATION_SEC',
      60,
    );
    this.publicCdnDomain = this.configService.get<string>(
      'R2_PUBLIC_DOMAIN',
      'https://cdn.marketspace.eg',
    );
  }

  /**
   * Resolves the caller's active, approved seller Account and verifies that
   * the seller is authorized for the requested marketplace section.
   */
  private async resolveAuthorizedSellerAccount(
    userId: string,
    sectionSlug?: string,
  ): Promise<{ id: string }> {
    const account = await this.prisma.account.findFirst({
      where: {
        ownerUserId: userId,
        deletedAt: null,
        isActive: true,
        verificationStatus: 'approved',
      },
      select: { id: true },
    });

    if (!account) {
      throw new ForbiddenException(
        'Active verified seller account is required to manage reels',
      );
    }

    if (sectionSlug) {
      const [sectionMembership, categoryPermission] = await Promise.all([
        this.prisma.sectionMembership.findFirst({
          where: {
            userId,
            status: 'APPROVED',
            section: { slug: sectionSlug, isActive: true },
          },
          select: { id: true },
        }),
        this.prisma.sellerCategoryPermission.findFirst({
          where: {
            accountId: account.id,
            categorySlug: sectionSlug,
            status: 'APPROVED',
          },
          select: { id: true },
        }),
      ]);

      if (!sectionMembership && !categoryPermission) {
        throw new ForbiddenException(
          `Seller account is not approved to publish reels in section "${sectionSlug}"`,
        );
      }
    }

    return account;
  }

  async createUploadSession(
    userId: string,
    sectionSlug: string,
    requestedMaxDuration?: number,
  ) {
    await this.mobileConfig?.assertFeatureAllowed({
      emergencySwitch: 'disableVideoUpload',
      featureFlagKey: 'video_upload_enabled',
      userId,
    });

    const account = await this.resolveAuthorizedSellerAccount(
      userId,
      sectionSlug,
    );

    const maxDurationSeconds = Math.min(
      requestedMaxDuration ?? this.defaultMaxDurationSeconds,
      this.defaultMaxDurationSeconds,
    );

    const session = await this.cloudflareStream.createUploadSession({
      accountId: account.id,
      userId,
      sectionSlug,
      maxDurationSeconds,
    });

    const asset = await this.prisma.reelVideoAsset.create({
      data: {
        accountId: account.id,
        uploaderUserId: userId,
        provider: 'cloudflare_stream',
        streamUid: session.streamUid,
        requireSignedUrls: session.requireSignedUrls,
        processingStatus: 'UPLOADING',
        uploadExpiresAt: session.expiresAt,
      },
      select: {
        id: true,
        streamUid: true,
        processingStatus: true,
        uploadExpiresAt: true,
      },
    });

    return {
      assetId: asset.id,
      streamUid: asset.streamUid,
      uploadUrl: session.uploadUrl,
      maxDurationSeconds: session.maxDurationSeconds,
      expiresAt: asset.uploadExpiresAt,
    };
  }

  async createReel(userId: string, dto: CreateReelDto) {
    const account = await this.resolveAuthorizedSellerAccount(
      userId,
      dto.sectionSlug,
    );

    const asset = await this.prisma.reelVideoAsset.findUnique({
      where: { id: dto.assetId },
    });

    if (!asset) {
      throw new NotFoundException('Video upload asset not found');
    }

    if (asset.accountId !== account.id) {
      throw new ForbiddenException(
        'You do not have permission to attach this video asset',
      );
    }

    if (asset.reelId) {
      throw new ConflictException(
        'This video asset is already attached to another reel',
      );
    }

    if (dto.linkedListingId) {
      await this.validateLinkedListing(
        account.id,
        dto.linkedListingId,
        dto.sectionSlug,
      );
    }

    if (dto.coverImageKey && !dto.coverImageKey.includes(`/${userId}/`)) {
      throw new ForbiddenException(
        'Cover image key does not belong to the authenticated seller',
      );
    }

    const coverImageUrl = dto.coverImageKey
      ? `${this.publicCdnDomain}/${dto.coverImageKey}`
      : null;

    return this.prisma.$transaction(async (tx) => {
      const reel = await tx.reel.create({
        data: {
          accountId: account.id,
          creatorUserId: userId,
          sectionSlug: dto.sectionSlug,
          categoryId: dto.categoryId ?? null,
          linkedListingId: dto.linkedListingId ?? null,
          title: dto.title.trim(),
          caption: dto.caption?.trim() || null,
          tags: dto.tags?.map((t) => t.trim()).filter(Boolean) ?? [],
          coverImageKey: dto.coverImageKey ?? null,
          coverImageUrl,
          language: dto.language ?? 'ar',
          processingStatus: asset.processingStatus,
          autoCheckStatus: 'PENDING',
          moderationStatus: 'PENDING_REVIEW',
          publicationStatus: 'UNPUBLISHED',
        },
      });

      await tx.reelVideoAsset.update({
        where: { id: asset.id },
        data: { reelId: reel.id },
      });

      return reel;
    });
  }

  private async validateLinkedListing(
    accountId: string,
    linkedListingId: string,
    sectionSlug: string,
  ) {
    const listing = await this.prisma.listing.findFirst({
      where: {
        id: linkedListingId,
        accountId,
        deletedAt: null,
      },
      select: {
        id: true,
        category: {
          select: {
            slug: true,
            parent: {
              select: {
                slug: true,
                parent: { select: { slug: true } },
              },
            },
          },
        },
      },
    });

    if (!listing) {
      throw new NotFoundException(
        'Linked listing not found for this seller account',
      );
    }

    const categorySlugs = [
      listing.category?.slug,
      listing.category?.parent?.slug,
      listing.category?.parent?.parent?.slug,
    ].filter(Boolean);

    if (!categorySlugs.includes(sectionSlug)) {
      throw new BadRequestException(
        `Linked listing does not belong to section "${sectionSlug}"`,
      );
    }
  }

  async listSellerReels(userId: string, query: SellerReelsQueryDto) {
    const account = await this.resolveAuthorizedSellerAccount(userId);
    const limit = Math.min(Math.max(query.limit ?? 20, 1), 50);

    let cursorDate: Date | null = null;
    if (query.cursor) {
      const parsed = Date.parse(query.cursor);
      if (Number.isNaN(parsed)) {
        throw new BadRequestException('Invalid cursor');
      }
      cursorDate = new Date(parsed);
    }

    const rows = await this.prisma.reel.findMany({
      where: {
        accountId: account.id,
        deletedAt: null,
        ...(query.sectionSlug ? { sectionSlug: query.sectionSlug } : {}),
        ...(query.moderationStatus
          ? { moderationStatus: query.moderationStatus as any }
          : {}),
        ...(cursorDate ? { createdAt: { lt: cursorDate } } : {}),
      },
      take: limit + 1,
      orderBy: [{ createdAt: 'desc' }, { id: 'desc' }],
      include: {
        videoAsset: {
          select: {
            id: true,
            streamUid: true,
            processingStatus: true,
            durationSeconds: true,
            streamThumbnailUrl: true,
          },
        },
      },
    });

    const hasMore = rows.length > limit;
    const items = hasMore ? rows.slice(0, limit) : rows;
    const nextCursor =
      hasMore && items.length > 0
        ? items[items.length - 1].createdAt.toISOString()
        : null;

    return { items, nextCursor, hasMore };
  }

  async updateSellerReel(userId: string, reelId: string, dto: UpdateReelDto) {
    const account = await this.resolveAuthorizedSellerAccount(userId);

    const existing = await this.prisma.reel.findFirst({
      where: { id: reelId, deletedAt: null },
    });

    if (!existing) {
      throw new NotFoundException('Reel not found');
    }
    if (existing.accountId !== account.id) {
      throw new ForbiddenException(
        'You do not have permission to update this reel',
      );
    }

    if (dto.linkedListingId) {
      await this.validateLinkedListing(
        account.id,
        dto.linkedListingId,
        existing.sectionSlug,
      );
    }

    if (dto.coverImageKey && !dto.coverImageKey.includes(`/${userId}/`)) {
      throw new ForbiddenException(
        'Cover image key does not belong to the authenticated seller',
      );
    }

    const requiresReModeration =
      existing.moderationStatus === 'APPROVED' &&
      (dto.title !== undefined ||
        dto.caption !== undefined ||
        dto.coverImageKey !== undefined);

    const data: Record<string, unknown> = {};
    if (dto.title !== undefined) data.title = dto.title.trim();
    if (dto.caption !== undefined) data.caption = dto.caption?.trim() || null;
    if (dto.tags !== undefined) {
      data.tags = dto.tags.map((t) => t.trim()).filter(Boolean);
    }
    if (dto.linkedListingId !== undefined) {
      data.linkedListingId = dto.linkedListingId;
    }
    if (dto.coverImageKey !== undefined) {
      data.coverImageKey = dto.coverImageKey;
      data.coverImageUrl = dto.coverImageKey
        ? `${this.publicCdnDomain}/${dto.coverImageKey}`
        : null;
    }

    if (requiresReModeration) {
      data.moderationStatus = 'PENDING_REVIEW';
      data.publicationStatus = 'UNPUBLISHED';
      data.autoCheckStatus = 'PENDING';
    }

    return this.prisma.reel.update({
      where: { id: reelId },
      data,
    });
  }

  async deleteSellerReel(userId: string, reelId: string) {
    const account = await this.resolveAuthorizedSellerAccount(userId);

    const existing = await this.prisma.reel.findFirst({
      where: { id: reelId, deletedAt: null },
    });

    if (!existing) {
      throw new NotFoundException('Reel not found');
    }
    if (existing.accountId !== account.id) {
      throw new ForbiddenException(
        'You do not have permission to delete this reel',
      );
    }

    await this.prisma.reel.update({
      where: { id: reelId },
      data: {
        deletedAt: new Date(),
        publicationStatus: 'ARCHIVED',
      },
    });

    return { deleted: true, id: reelId };
  }

  /**
   * Real seller-scoped Reels analytics using Prisma aggregations (no N+1).
   * Denominators:
   * - engagementRatePct = ((likes + comments + saves + shares) / views) * 100
   * - completionRatePct = (completedViewEvents / totalViewEvents) * 100
   */
  async getSellerAnalytics(
    userId: string,
    params: { sectionSlug?: string; periodDays?: number } = {},
  ) {
    const account = await this.resolveAuthorizedSellerAccount(
      userId,
      params.sectionSlug,
    );

    const periodDays =
      params.periodDays && [7, 30, 90].includes(params.periodDays)
        ? params.periodDays
        : 30;
    const since = new Date(Date.now() - periodDays * 86_400_000);

    const reelWhere: Record<string, unknown> = {
      accountId: account.id,
      deletedAt: null,
      ...(params.sectionSlug ? { sectionSlug: params.sectionSlug } : {}),
    };

    const [
      totalReels,
      publishedReels,
      pendingReviewReels,
      rejectedReels,
      aggregates,
      topReelsRaw,
      viewEventAgg,
      completedViewEvents,
    ] = await Promise.all([
      this.prisma.reel.count({ where: reelWhere }),
      this.prisma.reel.count({
        where: {
          ...reelWhere,
          moderationStatus: 'APPROVED',
          publicationStatus: 'PUBLISHED',
        },
      }),
      this.prisma.reel.count({
        where: { ...reelWhere, moderationStatus: 'PENDING_REVIEW' },
      }),
      this.prisma.reel.count({
        where: { ...reelWhere, moderationStatus: 'REJECTED' },
      }),
      this.prisma.reel.aggregate({
        where: reelWhere,
        _sum: {
          viewsCount: true,
          uniqueViewsCount: true,
          likesCount: true,
          commentsCount: true,
          savesCount: true,
          sharesCount: true,
        },
      }),
      this.prisma.reel.findMany({
        where: reelWhere,
        orderBy: [{ viewsCount: 'desc' }, { createdAt: 'desc' }],
        take: 10,
        select: {
          id: true,
          title: true,
          sectionSlug: true,
          moderationStatus: true,
          viewsCount: true,
          uniqueViewsCount: true,
          likesCount: true,
          commentsCount: true,
          savesCount: true,
          sharesCount: true,
          coverImageUrl: true,
          videoAsset: { select: { streamThumbnailUrl: true } },
        },
      }),
      this.prisma.reelViewEvent.aggregate({
        where: {
          viewDay: { gte: since },
          reel: reelWhere,
        },
        _count: { _all: true },
        _avg: { watchDurationMs: true },
      }),
      this.prisma.reelViewEvent.count({
        where: {
          viewDay: { gte: since },
          completed: true,
          reel: reelWhere,
        },
      }),
    ]);

    const views = aggregates._sum.viewsCount ?? 0;
    const uniqueViews = aggregates._sum.uniqueViewsCount ?? 0;
    const likes = aggregates._sum.likesCount ?? 0;
    const comments = aggregates._sum.commentsCount ?? 0;
    const saves = aggregates._sum.savesCount ?? 0;
    const shares = aggregates._sum.sharesCount ?? 0;
    const totalInteractions = likes + comments + saves + shares;

    const engagementRatePct =
      views > 0 ? Number(((totalInteractions / views) * 100).toFixed(2)) : 0;
    const trackedViewEvents = viewEventAgg._count._all ?? 0;
    const avgWatchDurationMs = Math.round(
      viewEventAgg._avg.watchDurationMs ?? 0,
    );
    const completionRatePct =
      trackedViewEvents > 0
        ? Number(((completedViewEvents / trackedViewEvents) * 100).toFixed(2))
        : 0;

    return {
      periodDays,
      overview: {
        totalReels,
        publishedReels,
        pendingReviewReels,
        rejectedReels,
        views,
        uniqueViews,
        likes,
        comments,
        saves,
        shares,
      },
      engagement: {
        engagementRatePct,
        avgWatchDurationMs,
        completionRatePct,
        trackedViewEvents,
      },
      topReels: topReelsRaw.map((r) => {
        const interactions =
          r.likesCount + r.commentsCount + r.savesCount + r.sharesCount;
        return {
          id: r.id,
          title: r.title,
          sectionSlug: r.sectionSlug,
          moderationStatus: r.moderationStatus,
          thumbnailUrl:
            r.videoAsset?.streamThumbnailUrl ?? r.coverImageUrl ?? null,
          viewsCount: r.viewsCount,
          likesCount: r.likesCount,
          savesCount: r.savesCount,
          sharesCount: r.sharesCount,
          commentsCount: r.commentsCount,
          engagementRatePct:
            r.viewsCount > 0
              ? Number(((interactions / r.viewsCount) * 100).toFixed(2))
              : 0,
        };
      }),
    };
  }
}
