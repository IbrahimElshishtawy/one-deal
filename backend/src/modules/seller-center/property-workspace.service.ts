import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { randomUUID } from 'crypto';
import { PrismaService } from '../../core/database/prisma.service';
import {
  ClosePropertyDealDto,
  PropertyInterestedQueryDto,
  PropertyOutreachDto,
} from './dto/property-workspace.dto';

export interface SmartAlertItem {
  code: string;
  severity: 'info' | 'warning' | 'error';
  titleAr: string;
  titleEn: string;
  actionType: 'edit' | 'renew' | 'open_inquiries' | 'open_viewings';
}

@Injectable()
export class PropertyWorkspaceService {
  constructor(private readonly prisma: PrismaService) {}

  private async getAuthorizedSellerAccountIds(userId: string): Promise<string[]> {
    const accounts = await this.prisma.account.findMany({
      where: {
        ownerUserId: userId,
        deletedAt: null,
      },
      select: { id: true },
    });
    if (accounts.length === 0) {
      throw new ForbiddenException('No seller account found for this user');
    }
    return accounts.map((a) => a.id);
  }

  private async findOwnedListingOrThrow(userId: string, listingId: string) {
    const accountIds = await this.getAuthorizedSellerAccountIds(userId);
    const listing = await this.prisma.listing.findFirst({
      where: {
        id: listingId,
        accountId: { in: accountIds },
        deletedAt: null,
      },
      include: {
        category: {
          select: {
            id: true,
            slug: true,
            nameAr: true,
            nameEn: true,
          },
        },
        area: {
          select: {
            id: true,
            nameAr: true,
            nameEn: true,
            city: {
              select: {
                id: true,
                nameAr: true,
                nameEn: true,
                governorate: { select: { nameAr: true, nameEn: true } },
              },
            },
          },
        },
        media: {
          orderBy: { sortOrder: 'asc' },
          select: {
            id: true,
            mediaType: true,
            publicUrl: true,
            thumbnailUrl: true,
            sortOrder: true,
            isPrimary: true,
          },
        },
        _count: {
          select: {
            favorites: true,
            conversations: true,
            bookings: true,
            propertyViewings: true,
          },
        },
      },
    });

    if (!listing) {
      throw new NotFoundException('Property listing not found');
    }
    return listing;
  }

  private computeCompletenessScore(listing: any): number {
    let score = 0;
    if (listing.title && listing.title.trim().length >= 8) score += 20;
    if (listing.description && listing.description.trim().length >= 30) score += 20;
    if (Number(listing.price) > 0) score += 15;
    if ((listing.media?.length ?? 0) >= 3) score += 20;
    else if ((listing.media?.length ?? 0) > 0) score += 10;
    if (listing.latitude != null && listing.longitude != null) score += 15;
    const attrs =
      listing.attributes && typeof listing.attributes === 'object'
        ? Object.keys(listing.attributes).length
        : 0;
    if (attrs >= 3) score += 10;
    else if (attrs > 0) score += 5;
    return Math.min(100, score);
  }

  private safeBuyerDisplayName(user: any): string {
    const raw =
      user?.fullName ||
      user?.displayName ||
      user?.profile?.displayName ||
      '';
    const trimmed = String(raw).trim();
    if (!trimmed) return 'مشتري مهتم';
    return trimmed;
  }

  async getPropertyWorkspace(userId: string, listingId: string) {
    const listing = await this.findOwnedListingOrThrow(userId, listingId);

    const [
      unansweredInquiriesCount,
      pendingIndividualBookingsCount,
      openHouseBookingsCount,
      dealsCount,
      commentsCount,
      reviewsCount,
    ] = await Promise.all([
      this.prisma.conversation.count({
        where: {
          listingId,
          messages: {
            some: {
              readAt: null,
              senderUserId: { not: userId },
            },
          },
        },
      }),
      this.prisma.booking.count({
        where: {
          listingId,
          status: 'pending',
        },
      }),
      this.prisma.propertyViewingBooking.count({
        where: {
          viewing: { propertyId: listingId },
        },
      }),
      this.prisma.sellerDeal.count({
        where: { listingId },
      }),
      this.prisma.listingComment.count({
        where: {
          listingId,
          parentCommentId: null,
          deletedAt: null,
          moderationStatus: 'approved',
        },
      }),
      this.prisma.listingReview.count({
        where: {
          listingId,
          deletedAt: null,
          moderationStatus: 'approved',
        },
      }),
    ]);

    const completenessScore = this.computeCompletenessScore(listing);
    const pendingViewingsCount = pendingIndividualBookingsCount;
    const totalViewingsCount =
      (listing._count?.bookings ?? 0) + openHouseBookingsCount;

    const alerts: SmartAlertItem[] = [];
    const now = Date.now();
    const expiresMs = listing.expiresAt ? new Date(listing.expiresAt).getTime() : null;
    const daysToExpire =
      expiresMs != null ? Math.ceil((expiresMs - now) / (1000 * 60 * 60 * 24)) : null;

    if ((listing.media?.length ?? 0) < 3) {
      alerts.push({
        code: 'missing_photos',
        severity: 'warning',
        titleAr: 'أضف المزيد من الصور لزيادة التفاعل مع عقارك',
        titleEn: 'Add more photos to boost buyer engagement',
        actionType: 'edit',
      });
    }
    if (listing.latitude == null || listing.longitude == null) {
      alerts.push({
        code: 'missing_location',
        severity: 'warning',
        titleAr: 'الموقع على الخريطة غير محدد بدقة',
        titleEn: 'Map location is not set accurately',
        actionType: 'edit',
      });
    }
    if (
      daysToExpire != null &&
      daysToExpire <= 7 &&
      listing.publicationStatus === 'published' &&
      !listing.isAdminSuspended &&
      listing.availabilityStatus !== 'sold' &&
      listing.availabilityStatus !== 'rented'
    ) {
      alerts.push({
        code: 'expiring_soon',
        severity: 'warning',
        titleAr:
          daysToExpire <= 0
            ? 'انتهت صلاحية الإعلان — جدده لإعادة الظهور'
            : `الإعلان ينتهي خلال ${daysToExpire} أيام`,
        titleEn:
          daysToExpire <= 0
            ? 'Listing has expired — renew to republish'
            : `Listing expires in ${daysToExpire} days`,
        actionType: 'renew',
      });
    }
    if (unansweredInquiriesCount > 0) {
      alerts.push({
        code: 'unanswered_inquiries',
        severity: 'info',
        titleAr: `لديك ${unansweredInquiriesCount} استفسار بحاجة للرد`,
        titleEn: `You have ${unansweredInquiriesCount} unanswered inquiries`,
        actionType: 'open_inquiries',
      });
    }
    if (pendingViewingsCount > 0) {
      alerts.push({
        code: 'pending_viewings',
        severity: 'info',
        titleAr: `لديك ${pendingViewingsCount} طلب معاينة معلق`,
        titleEn: `You have ${pendingViewingsCount} pending viewing requests`,
        actionType: 'open_viewings',
      });
    }

    const isSoldOrRented =
      listing.availabilityStatus === 'sold' ||
      listing.availabilityStatus === 'rented';
    const canRenew =
      !isSoldOrRented &&
      !listing.isAdminSuspended &&
      (listing.publicationStatus === 'expired' ||
        (listing.publicationStatus === 'published' &&
          daysToExpire != null &&
          daysToExpire <= 7));

    return {
      listing: {
        id: listing.id,
        title: listing.title,
        description: listing.description,
        price: Number(listing.price),
        currency: listing.currency,
        listingKind: listing.listingKind,
        moderationStatus: listing.moderationStatus,
        publicationStatus: listing.publicationStatus,
        availabilityStatus: listing.availabilityStatus,
        isAdminSuspended: listing.isAdminSuspended,
        adminSuspensionReason: listing.adminSuspensionReason,
        rejectionReason: listing.rejectionReason,
        cityName:
          listing.cityName ||
          listing.area?.city?.nameAr ||
          listing.area?.nameAr ||
          null,
        districtName: listing.districtName || listing.area?.nameAr || null,
        governorateName:
          listing.governorateName ||
          listing.area?.city?.governorate?.nameAr ||
          null,
        fullAddress: listing.fullAddress,
        latitude: listing.latitude,
        longitude: listing.longitude,
        attributes: listing.attributes ?? {},
        category: listing.category,
        media: listing.media,
        thumbnailUrl:
          listing.media.find((m) => m.isPrimary)?.thumbnailUrl ||
          listing.media[0]?.thumbnailUrl ||
          listing.media[0]?.publicUrl ||
          null,
        createdAt: listing.createdAt,
        updatedAt: listing.updatedAt,
        approvedAt: listing.approvedAt,
        expiresAt: listing.expiresAt,
      },
      kpis: {
        viewsCount: listing.viewsCount ?? 0,
        favoritesCount: listing._count?.favorites ?? 0,
        inquiriesCount: listing._count?.conversations ?? 0,
        contactRevealsCount: listing.contactRevealsCount ?? 0,
        viewingsCount: totalViewingsCount,
        completenessScore,
      },
      alerts,
      tabs: {
        interestedCount:
          (listing._count?.favorites ?? 0) +
          (listing._count?.conversations ?? 0) +
          totalViewingsCount,
        favoritesCount: listing._count?.favorites ?? 0,
        inquiriesCount: listing._count?.conversations ?? 0,
        unansweredInquiriesCount,
        viewingsCount: totalViewingsCount,
        pendingViewingsCount,
        commentsCount,
        reviewsCount,
        commentsSupported: true,
        reviewsSupported: true,
      },
      lifecycle: {
        canEdit: !listing.isAdminSuspended,
        canRenew,
        canPause:
          listing.publicationStatus === 'published' && !listing.isAdminSuspended,
        canResume:
          listing.publicationStatus === 'hidden' &&
          listing.moderationStatus === 'approved' &&
          !listing.isAdminSuspended,
        canMarkSoldOrRented:
          !isSoldOrRented &&
          !listing.isAdminSuspended &&
          listing.moderationStatus === 'approved',
        canDuplicate: true,
        canArchive: listing.publicationStatus !== 'archived',
        canDelete: true,
        dealsCount,
      },
    };
  }

  async getPropertyInterested(
    userId: string,
    listingId: string,
    query: PropertyInterestedQueryDto,
  ) {
    await this.findOwnedListingOrThrow(userId, listingId);
    const limit = query.limit ?? 20;
    const section = query.section ?? 'all';

    const [favoritesRaw, conversationsRaw, individualBookingsRaw, openHouseRaw] =
      await Promise.all([
        section === 'all' || section === 'favorites'
          ? this.prisma.favorite.findMany({
              where: { listingId },
              orderBy: { createdAt: 'desc' },
              take: limit,
              include: {
                user: {
                  select: {
                    id: true,
                    fullName: true,
                    avatarUrl: true,
                  },
                },
              },
            })
          : Promise.resolve([]),
        section === 'all' || section === 'inquiries' || section === 'favorites'
          ? this.prisma.conversation.findMany({
              where: { listingId },
              orderBy: { lastMessageAt: 'desc' },
              take: limit,
              include: {
                buyer: {
                  select: {
                    id: true,
                    fullName: true,
                    avatarUrl: true,
                  },
                },
                messages: {
                  orderBy: { sentAt: 'desc' },
                  take: 1,
                  select: {
                    id: true,
                    body: true,
                    senderUserId: true,
                    sentAt: true,
                    readAt: true,
                  },
                },
              },
            })
          : Promise.resolve([]),
        section === 'all' || section === 'viewings'
          ? this.prisma.booking.findMany({
              where: { listingId },
              orderBy: { createdAt: 'desc' },
              take: limit,
              include: {
                user: {
                  select: {
                    id: true,
                    fullName: true,
                    avatarUrl: true,
                  },
                },
              },
            })
          : Promise.resolve([]),
        section === 'all' || section === 'viewings'
          ? this.prisma.propertyViewingBooking.findMany({
              where: { viewing: { propertyId: listingId } },
              orderBy: { createdAt: 'desc' },
              take: limit,
              include: {
                viewing: {
                  select: {
                    id: true,
                    startsAt: true,
                    title: true,
                  },
                },
                user: {
                  select: {
                    id: true,
                    fullName: true,
                    avatarUrl: true,
                  },
                },
              },
            })
          : Promise.resolve([]),
      ]);

    const conversationByBuyer = new Map<string, string>();
    for (const c of conversationsRaw) {
      conversationByBuyer.set(c.buyerUserId, c.id);
    }

    const favorites = favoritesRaw.map((fav: any) => {
      const existingConvId = conversationByBuyer.get(fav.userId) ?? null;
      return {
        id: fav.id,
        buyerUserId: fav.userId,
        buyerDisplayName: this.safeBuyerDisplayName(fav.user),
        buyerAvatarUrl: fav.user?.avatarUrl ?? null,
        favoritedAt: fav.createdAt,
        contactStatus: existingConvId ? 'in_conversation' : 'not_contacted',
        conversationId: existingConvId,
        canInitiateOutreach: !existingConvId,
      };
    });

    const inquiries =
      section === 'favorites'
        ? []
        : conversationsRaw.map((conv: any) => {
            const lastMsg = conv.messages?.[0] ?? null;
            const isUnanswered =
              lastMsg != null &&
              lastMsg.senderUserId !== userId &&
              lastMsg.readAt == null;
            return {
              conversationId: conv.id,
              buyerUserId: conv.buyerUserId,
              buyerDisplayName: this.safeBuyerDisplayName(conv.buyer),
              buyerAvatarUrl: conv.buyer?.avatarUrl ?? null,
              lastMessageText: lastMsg?.body ?? conv.lastMessageText ?? '',
              lastMessageAt: lastMsg?.sentAt ?? conv.lastMessageAt,
              replyStatus: isUnanswered ? 'unanswered' : 'replied',
            };
          });

    const individualBookings = individualBookingsRaw.map((b: any) => ({
      id: b.id,
      type: 'individual',
      buyerUserId: b.userId,
      buyerDisplayName: this.safeBuyerDisplayName(b.user),
      buyerAvatarUrl: b.user?.avatarUrl ?? null,
      scheduledAt: b.scheduledAt,
      status: b.status,
      notes: b.notes ?? null,
      rejectionReason: b.cancellationReason ?? null,
      createdAt: b.createdAt,
      updatedAt: b.updatedAt,
    }));

    const openHouseBookings = openHouseRaw.map((ob: any) => ({
      id: ob.id,
      type: 'open_house',
      viewingId: ob.viewingId,
      viewingTitle: ob.viewing?.title ?? null,
      buyerUserId: ob.userId,
      buyerDisplayName: this.safeBuyerDisplayName(ob.user),
      buyerAvatarUrl: ob.user?.avatarUrl ?? null,
      scheduledAt: ob.viewing?.startsAt ?? ob.createdAt,
      status: ob.status,
      createdAt: ob.createdAt,
    }));

    return {
      favorites,
      inquiries,
      viewings: {
        individualBookings,
        openHouseBookings,
      },
    };
  }

  async initiateOutreach(
    userId: string,
    listingId: string,
    dto: PropertyOutreachDto,
    requestId?: string,
  ) {
    const listing = await this.findOwnedListingOrThrow(userId, listingId);

    if (dto.buyerUserId === userId) {
      throw new BadRequestException('Cannot initiate outreach to yourself');
    }

    const favorite = await this.prisma.favorite.findFirst({
      where: { listingId, userId: dto.buyerUserId },
      select: { id: true },
    });
    if (!favorite) {
      throw new ForbiddenException(
        'Outreach is only allowed for buyers who favorited this property',
      );
    }

    const existingConv = await this.prisma.conversation.findFirst({
      where: { listingId, buyerUserId: dto.buyerUserId },
      select: { id: true },
    });
    if (existingConv) {
      throw new ConflictException(
        'Outreach already initiated for this buyer; continue in existing conversation',
      );
    }

    const bodyText =
      dto.offerPrice != null
        ? `${dto.message.trim()}\n[عرض خاص: ${dto.offerPrice} ${listing.currency}]`
        : dto.message.trim();

    const result = await this.prisma.$transaction(async (tx) => {
      const conversation = await tx.conversation.create({
        data: {
          listingId,
          buyerUserId: dto.buyerUserId,
          sellerAccountId: listing.accountId,
          lastMessageText: bodyText.slice(0, 500),
          lastMessageAt: new Date(),
        },
        select: { id: true },
      });

      await tx.message.create({
        data: {
          conversationId: conversation.id,
          senderUserId: userId,
          body: bodyText,
          clientMessageId: dto.idempotencyKey ?? null,
        },
      });

      await tx.auditLog.create({
        data: {
          actorId: userId,
          actorType: 'user',
          action: 'seller.property_outreach',
          targetEntity: 'listing',
          targetId: listingId,
          diffPayload: {
            conversationId: conversation.id,
            buyerUserId: dto.buyerUserId,
            hasOfferPrice: dto.offerPrice != null,
            requestId: requestId ?? null,
          },
        },
        select: { id: true },
      });

      return conversation;
    });

    return {
      conversationId: result.id,
      created: true,
    };
  }

  async closePropertyDeal(
    userId: string,
    listingId: string,
    dto: ClosePropertyDealDto,
    requestId?: string,
  ) {
    const listing = await this.findOwnedListingOrThrow(userId, listingId);

    if (
      listing.availabilityStatus === 'sold' ||
      listing.availabilityStatus === 'rented'
    ) {
      throw new ConflictException(
        'Property is already marked as sold or rented',
      );
    }

    if (listing.isAdminSuspended) {
      throw new ForbiddenException(
        'Cannot close deal on an admin-suspended property',
      );
    }

    const targetAvailability = dto.dealType === 'rent' ? 'rented' : 'sold';
    const transactionId = randomUUID();

    const result = await this.prisma.$transaction(async (tx) => {
      const updated = await tx.listing.updateMany({
        where: {
          id: listingId,
          availabilityStatus: { notIn: ['sold', 'rented'] },
        },
        data: {
          availabilityStatus: targetAvailability,
        },
      });

      if (updated.count === 0) {
        throw new ConflictException(
          'Property deal was already recorded concurrently',
        );
      }

      const sellerDealId = randomUUID();
      const customerName =
        dto.buyerName?.trim() ||
        (dto.viaDealOne ? 'عميل Deal One' : 'عميل خارجي');
      const dealNotes = [
        dto.viaDealOne ? 'تمت الصفقة عبر Deal One' : 'تمت الصفقة خارج المنصة',
        dto.notes?.trim() || '',
      ]
        .filter(Boolean)
        .join(' — ');

      await tx.$executeRaw`
        INSERT INTO seller_deals (
          id, seller_account_id, created_by_user_id, listing_id,
          customer_user_id, customer_name, initial_price, agreed_price,
          currency, status, seller_reported_only, notes, completed_at,
          created_at, updated_at
        ) VALUES (
          ${sellerDealId}::uuid, ${listing.accountId}::uuid, ${userId}::uuid, ${listingId}::uuid,
          ${dto.buyerUserId ?? null}::uuid, ${customerName}, ${listing.price}, ${dto.finalPrice},
          ${listing.currency}, 'COMPLETED', ${!dto.viaDealOne}, ${dealNotes}, NOW(),
          NOW(), NOW()
        )
      `;
      const sellerDeal = { id: sellerDealId };

      await tx.auditLog.create({
        data: {
          actorId: userId,
          actorType: 'user',
          action: 'seller.property_deal_closed',
          targetEntity: 'listing',
          targetId: listingId,
          diffPayload: {
            transactionId,
            sellerDealId: sellerDeal.id,
            dealType: dto.dealType,
            viaDealOne: dto.viaDealOne,
            finalPrice: dto.finalPrice,
            currency: listing.currency,
            oldStatus: listing.availabilityStatus,
            newStatus: targetAvailability,
            buyerUserId: dto.buyerUserId ?? null,
            idempotencyKey: dto.idempotencyKey ?? null,
            requestId: requestId ?? null,
          },
        },
        select: { id: true },
      });

      return {
        transactionId,
        sellerDealId: sellerDeal.id,
        availabilityStatus: targetAvailability,
        viaDealOne: dto.viaDealOne,
      };
    });

    return result;
  }
}
