import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';
import {
  AdminPropertyListQueryDto,
  AdminSuspendPropertyDto,
} from './dto/property-operations.dto';

@Injectable()
export class PropertyOperationsService {
  constructor(private readonly prisma: PrismaService) {}

  async listProperties(query: AdminPropertyListQueryDto) {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const skip = (page - 1) * limit;

    const where: any = { deletedAt: null };

    if (query.listingId?.trim()) {
      where.id = query.listingId.trim();
    }
    if (query.sellerId?.trim()) {
      where.accountId = query.sellerId.trim();
    }
    if (query.listingKind) {
      where.listingKind = query.listingKind;
    }
    if (query.city?.trim()) {
      where.cityName = { contains: query.city.trim(), mode: 'insensitive' };
    }
    if (query.status?.trim()) {
      const s = query.status.trim();
      if (s === 'suspended') {
        where.isAdminSuspended = true;
      } else if (['sold', 'rented', 'reserved', 'available'].includes(s)) {
        where.availabilityStatus = s;
      } else if (['published', 'hidden', 'archived', 'expired', 'unpublished'].includes(s)) {
        where.publicationStatus = s;
      } else {
        where.moderationStatus = s;
      }
    }
    if (query.search?.trim()) {
      const q = query.search.trim();
      where.OR = [
        { title: { contains: q, mode: 'insensitive' } },
        { cityName: { contains: q, mode: 'insensitive' } },
        { account: { displayName: { contains: q, mode: 'insensitive' } } },
      ];
    }

    const [items, total] = await Promise.all([
      this.prisma.listing.findMany({
        where,
        orderBy: { updatedAt: 'desc' },
        skip,
        take: limit,
        include: {
          account: {
            select: {
              id: true,
              displayName: true,
              ownerUserId: true,
            },
          },
          category: {
            select: { id: true, nameAr: true, nameEn: true },
          },
          _count: {
            select: {
              favorites: true,
              conversations: true,
              bookings: true,
              sellerDeals: true,
            },
          },
        },
      }),
      this.prisma.listing.count({ where }),
    ]);

    return {
      items: items.map((l) => ({
        id: l.id,
        title: l.title,
        price: Number(l.price),
        currency: l.currency,
        listingKind: l.listingKind,
        cityName: l.cityName,
        districtName: l.districtName,
        moderationStatus: l.moderationStatus,
        publicationStatus: l.publicationStatus,
        availabilityStatus: l.availabilityStatus,
        isAdminSuspended: l.isAdminSuspended,
        viewsCount: l.viewsCount,
        contactRevealsCount: l.contactRevealsCount,
        favoritesCount: l._count.favorites,
        inquiriesCount: l._count.conversations,
        bookingsCount: l._count.bookings,
        dealsCount: l._count.sellerDeals,
        seller: {
          accountId: l.account?.id ?? l.accountId,
          displayName: l.account?.displayName ?? 'Unknown Seller',
        },
        category: l.category,
        createdAt: l.createdAt,
        updatedAt: l.updatedAt,
        expiresAt: l.expiresAt,
      })),
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    };
  }

  async getPropertyDetails(listingId: string) {
    const listing = await this.prisma.listing.findFirst({
      where: { id: listingId, deletedAt: null },
      include: {
        account: {
          select: {
            id: true,
            displayName: true,
            ownerUserId: true,
            accountType: true,
          },
        },
        category: { select: { id: true, nameAr: true, nameEn: true } },
        media: {
          orderBy: { sortOrder: 'asc' },
          select: {
            id: true,
            mediaType: true,
            publicUrl: true,
            thumbnailUrl: true,
            isPrimary: true,
          },
        },
        sellerDeals: {
          orderBy: { createdAt: 'desc' },
          take: 10,
          select: {
            id: true,
            status: true,
            initialPrice: true,
            agreedPrice: true,
            currency: true,
            notes: true,
            createdAt: true,
          },
        },
        _count: {
          select: {
            favorites: true,
            conversations: true,
            bookings: true,
            propertyViewings: true,
            reports: true,
          },
        },
      },
    });

    if (!listing) {
      throw new NotFoundException('Property listing not found');
    }

    const [unansweredInquiriesCount, openHouseBookingsCount] = await Promise.all([
      this.prisma.conversation.count({
        where: {
          listingId,
          messages: { some: { readAt: null } },
        },
      }),
      this.prisma.propertyViewingBooking.count({
        where: { viewing: { propertyId: listingId } },
      }),
    ]);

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
        adminSuspendedAt: listing.adminSuspendedAt,
        rejectionReason: listing.rejectionReason,
        cityName: listing.cityName,
        districtName: listing.districtName,
        governorateName: listing.governorateName,
        createdAt: listing.createdAt,
        updatedAt: listing.updatedAt,
        expiresAt: listing.expiresAt,
        media: listing.media,
        category: listing.category,
      },
      seller: {
        accountId: listing.account?.id ?? listing.accountId,
        displayName: listing.account?.displayName ?? 'Unknown Seller',
        accountType: listing.account?.accountType ?? null,
      },
      metrics: {
        viewsCount: listing.viewsCount,
        contactRevealsCount: listing.contactRevealsCount,
        favoritesCount: listing._count.favorites,
        inquiriesCount: listing._count.conversations,
        unansweredInquiriesCount,
        individualBookingsCount: listing._count.bookings,
        openHouseBookingsCount,
        reportsCount: listing._count.reports,
      },
      deals: listing.sellerDeals.map((d) => ({
        id: d.id,
        status: d.status,
        agreedPrice: Number(d.agreedPrice ?? d.initialPrice),
        currency: d.currency,
        notes: d.notes,
        createdAt: d.createdAt,
      })),
    };
  }

  async getPropertyTimeline(listingId: string) {
    const listing = await this.prisma.listing.findFirst({
      where: { id: listingId, deletedAt: null },
      select: { id: true, title: true, createdAt: true, approvedAt: true, updatedAt: true },
    });
    if (!listing) {
      throw new NotFoundException('Property listing not found');
    }

    const [
      moderationHistory,
      favorites,
      conversations,
      bookings,
      deals,
      auditLogs,
    ] = await Promise.all([
      this.prisma.listingModerationHistory.findMany({
        where: { listingId },
        orderBy: { createdAt: 'desc' },
        take: 30,
      }),
      this.prisma.favorite.findMany({
        where: { listingId },
        orderBy: { createdAt: 'desc' },
        take: 20,
        select: { id: true, createdAt: true },
      }),
      this.prisma.conversation.findMany({
        where: { listingId },
        orderBy: { createdAt: 'desc' },
        take: 20,
        select: { id: true, createdAt: true, lastMessageAt: true },
      }),
      this.prisma.booking.findMany({
        where: { listingId },
        orderBy: { createdAt: 'desc' },
        take: 20,
        select: { id: true, status: true, scheduledAt: true, createdAt: true },
      }),
      this.prisma.sellerDeal.findMany({
        where: { listingId },
        orderBy: { createdAt: 'desc' },
        take: 10,
        select: {
          id: true,
          status: true,
          initialPrice: true,
          agreedPrice: true,
          currency: true,
          createdAt: true,
        },
      }),
      this.prisma.auditLog.findMany({
        where: { targetEntity: 'listing', targetId: listingId },
        orderBy: { createdAt: 'desc' },
        take: 40,
        select: {
          id: true,
          action: true,
          actorType: true,
          actorId: true,
          diffPayload: true,
          createdAt: true,
        },
      }),
    ]);

    const events: Array<{
      id: string;
      type: string;
      title: string;
      details?: string | null;
      timestamp: Date;
      metadata?: Record<string, any>;
    }> = [
      {
        id: `created-${listing.id}`,
        type: 'listing_created',
        title: 'Property listing created',
        timestamp: listing.createdAt,
      },
    ];

    if (listing.approvedAt) {
      events.push({
        id: `approved-${listing.id}`,
        type: 'listing_approved',
        title: 'Property listing approved & published',
        timestamp: listing.approvedAt,
      });
    }

    for (const m of moderationHistory) {
      events.push({
        id: `mod-${m.id}`,
        type: 'moderation',
        title: `Moderation decision: ${m.decision}`,
        details: m.rejectionReason || m.adminNotes || null,
        timestamp: m.createdAt,
      });
    }

    for (const f of favorites) {
      events.push({
        id: `fav-${f.id}`,
        type: 'favorite_added',
        title: 'Buyer added property to favorites',
        timestamp: f.createdAt,
      });
    }

    for (const c of conversations) {
      events.push({
        id: `conv-${c.id}`,
        type: 'inquiry_started',
        title: 'Buyer inquiry conversation started',
        timestamp: c.createdAt,
      });
    }

    for (const b of bookings) {
      events.push({
        id: `book-${b.id}`,
        type: 'viewing_booking',
        title: `Viewing booking (${b.status})`,
        timestamp: b.createdAt,
        metadata: { scheduledAt: b.scheduledAt, status: b.status },
      });
    }

    for (const d of deals) {
      const amt = Number(d.agreedPrice ?? d.initialPrice);
      events.push({
        id: `deal-${d.id}`,
        type: 'deal_recorded',
        title: `Deal recorded (${d.status}) — ${amt} ${d.currency}`,
        timestamp: d.createdAt,
      });
    }

    for (const a of auditLogs) {
      const payload = (a.diffPayload as Record<string, any>) ?? {};
      const txId = payload.transactionId ? String(payload.transactionId) : null;
      events.push({
        id: `audit-${a.id}`,
        type: 'audit_log',
        title: a.action,
        details: txId ? `TX: ${txId}` : null,
        timestamp: a.createdAt,
        metadata: payload,
      });
    }

    events.sort((a, b) => b.timestamp.getTime() - a.timestamp.getTime());

    return {
      listingId,
      events,
    };
  }

  async suspendProperty(
    staffId: string,
    listingId: string,
    dto: AdminSuspendPropertyDto,
    requestId?: string,
  ) {
    const listing = await this.prisma.listing.findFirst({
      where: { id: listingId, deletedAt: null },
      select: { id: true, isAdminSuspended: true, publicationStatus: true },
    });
    if (!listing) {
      throw new NotFoundException('Property listing not found');
    }
    if (listing.isAdminSuspended) {
      throw new BadRequestException('Property is already suspended');
    }

    await this.prisma.$transaction(async (tx) => {
      await tx.listing.update({
        where: { id: listingId },
        data: {
          isAdminSuspended: true,
          adminSuspensionReason: dto.reason.trim(),
          adminSuspendedAt: new Date(),
          publicationStatus: 'hidden',
        },
      });

      await tx.auditLog.create({
        data: {
          actorId: staffId,
          actorType: 'staff',
          action: 'admin.property_suspended',
          targetEntity: 'listing',
          targetId: listingId,
          diffPayload: {
            reason: dto.reason.trim(),
            oldStatus: listing.publicationStatus,
            newStatus: 'suspended',
            requestId: requestId ?? null,
          },
        },
        select: { id: true },
      });
    });

    return { listingId, isAdminSuspended: true, reason: dto.reason.trim() };
  }

  async unsuspendProperty(
    staffId: string,
    listingId: string,
    reason: string,
    requestId?: string,
  ) {
    const listing = await this.prisma.listing.findFirst({
      where: { id: listingId, deletedAt: null },
      select: { id: true, isAdminSuspended: true, moderationStatus: true },
    });
    if (!listing) {
      throw new NotFoundException('Property listing not found');
    }
    if (!listing.isAdminSuspended) {
      throw new BadRequestException('Property is not suspended');
    }

    const nextPub =
      listing.moderationStatus === 'approved' ? 'published' : 'unpublished';

    await this.prisma.$transaction(async (tx) => {
      await tx.listing.update({
        where: { id: listingId },
        data: {
          isAdminSuspended: false,
          adminSuspensionReason: null,
          adminSuspendedAt: null,
          publicationStatus: nextPub,
        },
      });

      await tx.auditLog.create({
        data: {
          actorId: staffId,
          actorType: 'staff',
          action: 'admin.property_unsuspended',
          targetEntity: 'listing',
          targetId: listingId,
          diffPayload: {
            reason: reason.trim(),
            oldStatus: 'suspended',
            newStatus: nextPub,
            requestId: requestId ?? null,
          },
        },
        select: { id: true },
      });
    });

    return { listingId, isAdminSuspended: false };
  }

  async getBusinessIntelligence() {
    const [
      activePropertiesCount,
      viewsAgg,
      totalInquiries,
      totalBookings,
      completedDeals,
      unansweredPropertiesCount,
      topEngaging,
    ] = await Promise.all([
      this.prisma.listing.count({
        where: {
          deletedAt: null,
          publicationStatus: 'published',
          isAdminSuspended: false,
        },
      }),
      this.prisma.listing.aggregate({
        where: { deletedAt: null },
        _sum: { viewsCount: true },
        _avg: { viewsCount: true },
      }),
      this.prisma.conversation.count(),
      this.prisma.booking.count(),
      this.prisma.sellerDeal.count({ where: { status: 'COMPLETED' } }),
      this.prisma.listing.count({
        where: {
          deletedAt: null,
          conversations: { some: { messages: { some: { readAt: null } } } },
        },
      }),
      this.prisma.listing.findMany({
        where: { deletedAt: null, publicationStatus: 'published' },
        orderBy: { viewsCount: 'desc' },
        take: 5,
        select: {
          id: true,
          title: true,
          cityName: true,
          viewsCount: true,
          _count: {
            select: { favorites: true, conversations: true, bookings: true },
          },
        },
      }),
    ]);

    const totalViews = viewsAgg._sum.viewsCount ?? 0;
    const avgViewsPerProperty = Math.round((viewsAgg._avg.viewsCount ?? 0) * 10) / 10;
    const viewToInquiryRate =
      totalViews > 0 ? Math.round((totalInquiries / totalViews) * 10000) / 100 : 0;
    const inquiryToViewingRate =
      totalInquiries > 0
        ? Math.round((totalBookings / totalInquiries) * 10000) / 100
        : 0;
    const dealClosureRate =
      activePropertiesCount > 0
        ? Math.round((completedDeals / activePropertiesCount) * 10000) / 100
        : 0;

    return {
      activePropertiesCount,
      totalViews,
      avgViewsPerProperty,
      totalInquiries,
      totalBookings,
      completedDeals,
      viewToInquiryRate,
      inquiryToViewingRate,
      dealClosureRate,
      propertiesWithUnansweredInquiries: unansweredPropertiesCount,
      topEngagingProperties: topEngaging.map((p) => ({
        id: p.id,
        title: p.title,
        cityName: p.cityName,
        viewsCount: p.viewsCount,
        favoritesCount: p._count.favorites,
        inquiriesCount: p._count.conversations,
        bookingsCount: p._count.bookings,
      })),
    };
  }
}
