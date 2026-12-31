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
}
