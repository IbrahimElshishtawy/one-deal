import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../../../core/database/prisma.service';
import {
  CreateListingCommentDto,
  CreateListingReviewDto,
  ListListingFeedbackQueryDto,
  ModerateFeedbackDto,
  SellerReviewReplyDto,
  UpdateListingCommentDto,
  UpdateListingReviewDto,
} from '../dto/listing-feedback.dto';

@Injectable()
export class ListingFeedbackService {
  constructor(private readonly prisma: PrismaService) {}

  private sanitizePlainText(input: string): string {
    // Strip HTML tags to mitigate XSS/HTML injection while preserving Arabic/English text
    return input.replace(/<[^>]*>?/gm, '').trim();
  }

  private safeDisplayName(user: any): string {
    const raw = user?.fullName || user?.displayName || '';
    const trimmed = String(raw).trim();
    return trimmed || 'مستخدم Deal One';
  }

  private async verifyListingExists(listingId: string) {
    const listing = await this.prisma.listing.findFirst({
      where: { id: listingId, deletedAt: null },
      select: {
        id: true,
        accountId: true,
        account: { select: { ownerUserId: true } },
      },
    });
    if (!listing) {
      throw new NotFoundException('Property listing not found');
    }
    return listing;
  }

  private async verifySellerOwnsListing(userId: string, listingId: string) {
    const listing = await this.verifyListingExists(listingId);
    if (listing.account.ownerUserId !== userId) {
      throw new ForbiddenException(
        'Only the property owner can perform this seller action',
      );
    }
    return listing;
  }

  // ==================== COMMENTS ====================

  async listComments(listingId: string, query: ListListingFeedbackQueryDto) {
    await this.verifyListingExists(listingId);
    const limit = query.limit ?? 20;

    const rows = await this.prisma.listingComment.findMany({
      where: {
        listingId,
        parentCommentId: null,
        deletedAt: null,
        moderationStatus: 'approved',
      },
      orderBy: [{ isPinned: 'desc' }, { createdAt: 'desc' }],
      take: limit + 1,
      ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
      include: {
        author: { select: { id: true, fullName: true, avatarUrl: true } },
        replies: {
          where: { deletedAt: null, moderationStatus: 'approved' },
          orderBy: { createdAt: 'asc' },
          include: {
            author: { select: { id: true, fullName: true, avatarUrl: true } },
          },
        },
      },
    });

    const hasMore = rows.length > limit;
    const items = (hasMore ? rows.slice(0, limit) : rows).map((c) => ({
      id: c.id,
      listingId: c.listingId,
      authorUserId: c.authorUserId,
      authorDisplayName: this.safeDisplayName(c.author),
      authorAvatarUrl: c.author?.avatarUrl ?? null,
      body: c.body,
      isSellerReply: c.isSellerReply,
      isPinned: c.isPinned,
      createdAt: c.createdAt,
      updatedAt: c.updatedAt,
      replies: c.replies.map((r) => ({
        id: r.id,
        authorUserId: r.authorUserId,
        authorDisplayName: this.safeDisplayName(r.author),
        authorAvatarUrl: r.author?.avatarUrl ?? null,
        body: r.body,
        isSellerReply: r.isSellerReply,
        createdAt: r.createdAt,
        updatedAt: r.updatedAt,
      })),
    }));

    return {
      items,
      nextCursor: hasMore ? items[items.length - 1]?.id ?? null : null,
      hasMore,
    };
  }

  async createComment(
    userId: string,
    listingId: string,
    dto: CreateListingCommentDto,
  ) {
    await this.verifyListingExists(listingId);
    const cleanBody = this.sanitizePlainText(dto.body);
    if (cleanBody.length < 2) {
      throw new BadRequestException('Comment text is too short after sanitization');
    }

    const created = await this.prisma.listingComment.create({
      data: {
        listingId,
        authorUserId: userId,
        body: cleanBody,
        isSellerReply: false,
        moderationStatus: 'approved',
      },
      include: {
        author: { select: { id: true, fullName: true, avatarUrl: true } },
      },
    });

    return {
      id: created.id,
      listingId: created.listingId,
      authorUserId: created.authorUserId,
      authorDisplayName: this.safeDisplayName(created.author),
      authorAvatarUrl: created.author?.avatarUrl ?? null,
      body: created.body,
      isSellerReply: created.isSellerReply,
      isPinned: created.isPinned,
      createdAt: created.createdAt,
      updatedAt: created.updatedAt,
      replies: [],
    };
  }

  async updateOwnComment(
    userId: string,
    listingId: string,
    commentId: string,
    dto: UpdateListingCommentDto,
  ) {
    const comment = await this.prisma.listingComment.findFirst({
      where: { id: commentId, listingId, deletedAt: null },
    });
    if (!comment) {
      throw new NotFoundException('Comment not found');
    }
    if (comment.authorUserId !== userId) {
      throw new ForbiddenException('You can only edit your own comment');
    }
    const cleanBody = this.sanitizePlainText(dto.body);
    if (cleanBody.length < 2) {
      throw new BadRequestException('Comment text is too short');
    }
    const updated = await this.prisma.listingComment.update({
      where: { id: commentId },
      data: { body: cleanBody },
    });
    return { id: updated.id, body: updated.body, updatedAt: updated.updatedAt };
  }

  async deleteOwnComment(userId: string, listingId: string, commentId: string) {
    const comment = await this.prisma.listingComment.findFirst({
      where: { id: commentId, listingId, deletedAt: null },
    });
    if (!comment) {
      throw new NotFoundException('Comment not found');
    }
    if (comment.authorUserId !== userId) {
      throw new ForbiddenException('You can only delete your own comment');
    }
    await this.prisma.listingComment.update({
      where: { id: commentId },
      data: { deletedAt: new Date(), isPinned: false },
    });
    return { id: commentId, deleted: true };
  }

  async createSellerReply(
    userId: string,
    listingId: string,
    parentCommentId: string,
    dto: CreateListingCommentDto,
  ) {
    await this.verifySellerOwnsListing(userId, listingId);
    const parent = await this.prisma.listingComment.findFirst({
      where: {
        id: parentCommentId,
        listingId,
        parentCommentId: null,
        deletedAt: null,
      },
    });
    if (!parent) {
      throw new NotFoundException('Parent comment not found');
    }
    const cleanBody = this.sanitizePlainText(dto.body);
    if (cleanBody.length < 2) {
      throw new BadRequestException('Reply text is too short');
    }
    const reply = await this.prisma.listingComment.create({
      data: {
        listingId,
        authorUserId: userId,
        parentCommentId,
        body: cleanBody,
        isSellerReply: true,
        moderationStatus: 'approved',
      },
      include: {
        author: { select: { id: true, fullName: true, avatarUrl: true } },
      },
    });
    return {
      id: reply.id,
      parentCommentId: reply.parentCommentId,
      authorUserId: reply.authorUserId,
      authorDisplayName: this.safeDisplayName(reply.author),
      body: reply.body,
      isSellerReply: true,
      createdAt: reply.createdAt,
    };
  }

  async pinComment(
    userId: string,
    listingId: string,
    commentId: string,
    pinned: boolean,
  ) {
    await this.verifySellerOwnsListing(userId, listingId);
    const target = await this.prisma.listingComment.findFirst({
      where: {
        id: commentId,
        listingId,
        parentCommentId: null,
        deletedAt: null,
        moderationStatus: 'approved',
      },
    });
    if (!target) {
      throw new NotFoundException('Comment not found');
    }

    // Atomic pin swap: max 1 pinned comment per listing
    await this.prisma.$transaction(async (tx) => {
      if (pinned) {
        await tx.listingComment.updateMany({
          where: { listingId, isPinned: true },
          data: { isPinned: false },
        });
      }
      await tx.listingComment.update({
        where: { id: commentId },
        data: { isPinned: pinned },
      });
    });

    return { id: commentId, isPinned: pinned };
  }

  // ==================== VERIFIED REVIEWS ====================

  private async resolveServerSideEligibility(userId: string, listingId: string) {
    const listing = await this.verifyListingExists(listingId);
    if (listing.account.ownerUserId === userId) {
      return {
        eligible: false,
        reasonCode: 'self_review_not_allowed',
        hasExistingReview: false,
      };
    }

    const existing = await this.prisma.listingReview.findUnique({
      where: {
        uq_listing_reviews_listing_reviewer: {
          listingId,
          reviewerUserId: userId,
        },
      },
      select: { id: true, deletedAt: true },
    });
    if (existing && !existing.deletedAt) {
      return {
        eligible: false,
        reasonCode: 'already_reviewed',
        hasExistingReview: true,
        existingReviewId: existing.id,
      };
    }

    const [completedBooking, attendedViewing, verifiedDeal] = await Promise.all([
      this.prisma.booking.findFirst({
        where: { listingId, userId, status: 'completed' },
        select: { id: true },
      }),
      this.prisma.propertyViewingBooking.findFirst({
        where: {
          userId,
          status: 'ATTENDED',
          viewing: { propertyId: listingId },
        },
        select: { id: true },
      }),
      this.prisma.sellerDeal.findFirst({
        where: {
          listingId,
          customerUserId: userId,
          status: 'COMPLETED',
          sellerReportedOnly: false,
        },
        select: { id: true },
      }),
    ]);

    if (completedBooking) {
      return {
        eligible: true,
        reasonCode: 'eligible_completed_booking',
        eligibilitySource: 'booking' as const,
        verifiedBookingId: completedBooking.id,
        hasExistingReview: false,
      };
    }
    if (attendedViewing) {
      return {
        eligible: true,
        reasonCode: 'eligible_attended_viewing',
        eligibilitySource: 'viewing_booking' as const,
        verifiedViewingBookingId: attendedViewing.id,
        hasExistingReview: false,
      };
    }
    if (verifiedDeal) {
      return {
        eligible: true,
        reasonCode: 'eligible_verified_deal',
        eligibilitySource: 'seller_deal' as const,
        verifiedDealId: verifiedDeal.id,
        hasExistingReview: false,
      };
    }

    return {
      eligible: false,
      reasonCode: 'no_verified_interaction',
      hasExistingReview: false,
    };
  }

  async checkReviewEligibility(userId: string, listingId: string) {
    const res = await this.resolveServerSideEligibility(userId, listingId);
    // Privacy: never expose internal booking/deal IDs in public eligibility response
    return {
      eligible: res.eligible,
      reasonCode: res.reasonCode,
      eligibilitySource: res.eligibilitySource ?? null,
      hasExistingReview: res.hasExistingReview,
      existingReviewId: res.existingReviewId ?? null,
    };
  }

  async createReview(
    userId: string,
    listingId: string,
    dto: CreateListingReviewDto,
  ) {
    const elig = await this.resolveServerSideEligibility(userId, listingId);
    if (!elig.eligible) {
      if (elig.reasonCode === 'already_reviewed') {
        throw new ConflictException('You have already reviewed this property');
      }
      throw new ForbiddenException(
        elig.reasonCode === 'self_review_not_allowed'
          ? 'Property owners cannot review their own listing'
          : 'A completed viewing or verified platform deal is required to submit a review',
      );
    }

    const cleanComment = dto.comment
      ? this.sanitizePlainText(dto.comment)
      : null;

    try {
      const created = await this.prisma.listingReview.create({
        data: {
          listingId,
          reviewerUserId: userId,
          eligibilitySource: elig.eligibilitySource!,
          verifiedBookingId: elig.verifiedBookingId ?? null,
          verifiedViewingBookingId: elig.verifiedViewingBookingId ?? null,
          verifiedDealId: elig.verifiedDealId ?? null,
          rating: dto.rating,
          comment: cleanComment,
          moderationStatus: 'approved',
        },
        include: {
          reviewer: { select: { id: true, fullName: true, avatarUrl: true } },
        },
      });

      return {
        id: created.id,
        listingId: created.listingId,
        reviewerUserId: created.reviewerUserId,
        reviewerDisplayName: this.safeDisplayName(created.reviewer),
        reviewerAvatarUrl: created.reviewer?.avatarUrl ?? null,
        rating: created.rating,
        comment: created.comment,
        isVerified: true,
        eligibilitySource: created.eligibilitySource,
        sellerReply: created.sellerReply,
        createdAt: created.createdAt,
      };
    } catch (err: any) {
      if (err?.code === 'P2002') {
        throw new ConflictException('You have already reviewed this property');
      }
      throw err;
    }
  }

  async updateOwnReview(
    userId: string,
    listingId: string,
    reviewId: string,
    dto: UpdateListingReviewDto,
  ) {
    const review = await this.prisma.listingReview.findFirst({
      where: { id: reviewId, listingId, deletedAt: null },
    });
    if (!review) {
      throw new NotFoundException('Review not found');
    }
    if (review.reviewerUserId !== userId) {
      throw new ForbiddenException('You can only edit your own review');
    }

    const updated = await this.prisma.listingReview.update({
      where: { id: reviewId },
      data: {
        ...(dto.rating != null ? { rating: dto.rating } : {}),
        ...(dto.comment !== undefined
          ? { comment: dto.comment ? this.sanitizePlainText(dto.comment) : null }
          : {}),
      },
    });
    return {
      id: updated.id,
      rating: updated.rating,
      comment: updated.comment,
      updatedAt: updated.updatedAt,
    };
  }

  async replyToReview(
    userId: string,
    listingId: string,
    reviewId: string,
    dto: SellerReviewReplyDto,
  ) {
    await this.verifySellerOwnsListing(userId, listingId);
    const review = await this.prisma.listingReview.findFirst({
      where: { id: reviewId, listingId, deletedAt: null },
    });
    if (!review) {
      throw new NotFoundException('Review not found');
    }
    const cleanReply = this.sanitizePlainText(dto.reply);
    const updated = await this.prisma.listingReview.update({
      where: { id: reviewId },
      data: { sellerReply: cleanReply, sellerRepliedAt: new Date() },
    });
    return {
      id: updated.id,
      sellerReply: updated.sellerReply,
      sellerRepliedAt: updated.sellerRepliedAt,
    };
  }

  async listReviews(listingId: string, query: ListListingFeedbackQueryDto) {
    await this.verifyListingExists(listingId);
    const limit = query.limit ?? 20;

    const where = {
      listingId,
      deletedAt: null,
      moderationStatus: 'approved',
    };

    const [agg, grouped, rows] = await Promise.all([
      this.prisma.listingReview.aggregate({
        where,
        _avg: { rating: true },
        _count: { id: true },
      }),
      this.prisma.listingReview.groupBy({
        by: ['rating'],
        where,
        _count: { rating: true },
      }),
      this.prisma.listingReview.findMany({
        where,
        orderBy: { createdAt: 'desc' },
        take: limit + 1,
        ...(query.cursor ? { cursor: { id: query.cursor }, skip: 1 } : {}),
        include: {
          reviewer: { select: { id: true, fullName: true, avatarUrl: true } },
        },
      }),
    ]);

    const distribution: Record<number, number> = { 1: 0, 2: 0, 3: 0, 4: 0, 5: 0 };
    for (const g of grouped) {
      distribution[g.rating] = g._count.rating;
    }

    const hasMore = rows.length > limit;
    const items = (hasMore ? rows.slice(0, limit) : rows).map((r) => ({
      id: r.id,
      listingId: r.listingId,
      reviewerUserId: r.reviewerUserId,
      reviewerDisplayName: this.safeDisplayName(r.reviewer),
      reviewerAvatarUrl: r.reviewer?.avatarUrl ?? null,
      rating: r.rating,
      comment: r.comment,
      isVerified: true,
      eligibilitySource: r.eligibilitySource,
      sellerReply: r.sellerReply,
      sellerRepliedAt: r.sellerRepliedAt,
      createdAt: r.createdAt,
      updatedAt: r.updatedAt,
    }));

    return {
      summary: {
        averageRating: Math.round((agg._avg.rating ?? 0) * 10) / 10,
        totalReviews: agg._count.id,
        distribution,
      },
      items,
      nextCursor: hasMore ? items[items.length - 1]?.id ?? null : null,
      hasMore,
    };
  }

  // ==================== ADMIN MODERATION ====================

  private mapModerationAction(action: ModerateFeedbackDto['action']): string {
    switch (action) {
      case 'approve':
      case 'restore':
        return 'approved';
      case 'hide':
        return 'hidden';
      case 'reject':
        return 'rejected';
    }
  }

  async moderateComment(
    staffId: string,
    commentId: string,
    dto: ModerateFeedbackDto,
    requestId?: string,
  ) {
    const existing = await this.prisma.listingComment.findFirst({
      where: { id: commentId, deletedAt: null },
    });
    if (!existing) {
      throw new NotFoundException('Comment not found');
    }
    const nextStatus = this.mapModerationAction(dto.action);

    await this.prisma.$transaction(async (tx) => {
      await tx.listingComment.update({
        where: { id: commentId },
        data: {
          moderationStatus: nextStatus,
          moderationReason: dto.reason.trim(),
          moderatedByStaffId: staffId,
          moderatedAt: new Date(),
          ...(nextStatus !== 'approved' ? { isPinned: false } : {}),
        },
      });
      await tx.auditLog.create({
        data: {
          actorId: staffId,
          actorType: 'staff',
          action: `admin.listing_comment_${dto.action}`,
          targetEntity: 'listing_comment',
          targetId: commentId,
          diffPayload: {
            listingId: existing.listingId,
            previousState: existing.moderationStatus,
            newState: nextStatus,
            reason: dto.reason.trim(),
            requestId: requestId ?? null,
          },
        },
        select: { id: true },
      });
    });

    return { id: commentId, moderationStatus: nextStatus };
  }

  async moderateReview(
    staffId: string,
    reviewId: string,
    dto: ModerateFeedbackDto,
    requestId?: string,
  ) {
    const existing = await this.prisma.listingReview.findFirst({
      where: { id: reviewId, deletedAt: null },
    });
    if (!existing) {
      throw new NotFoundException('Review not found');
    }
    const nextStatus = this.mapModerationAction(dto.action);

    await this.prisma.$transaction(async (tx) => {
      await tx.listingReview.update({
        where: { id: reviewId },
        data: {
          moderationStatus: nextStatus,
          moderationReason: dto.reason.trim(),
          moderatedByStaffId: staffId,
          moderatedAt: new Date(),
        },
      });
      await tx.auditLog.create({
        data: {
          actorId: staffId,
          actorType: 'staff',
          action: `admin.listing_review_${dto.action}`,
          targetEntity: 'listing_review',
          targetId: reviewId,
          diffPayload: {
            listingId: existing.listingId,
            previousState: existing.moderationStatus,
            newState: nextStatus,
            reason: dto.reason.trim(),
            requestId: requestId ?? null,
          },
        },
        select: { id: true },
      });
    });

    return { id: reviewId, moderationStatus: nextStatus };
  }
}
