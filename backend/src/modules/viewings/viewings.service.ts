import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  Logger,
  NotFoundException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import {
  AvailabilityStatus,
  MarketplaceSection,
  ModerationStatus,
  PublicationStatus,
  SellerApplicationStatus,
  VerificationStatus,
} from '../../core/enums/domain.enums';
import {
  BookViewingDto,
  CancelViewingBookingDto,
  ReportViewingDto,
} from './dto/booking-actions.dto';
import { CreateViewingDto } from './dto/create-viewing.dto';
import { GetViewingsQueryDto } from './dto/get-viewings-query.dto';
import { UpdateViewingDto } from './dto/update-viewing.dto';
import {
  PropertyViewingBookingStatus,
  PropertyViewingReportStatus,
  PropertyViewingStatus,
  PropertyViewingType,
  ViewingSortOption,
  ViewingTimeframeFilter,
} from './viewings.enums';

const SELLER_MANAGE_ROLES = new Set(['owner', 'manager', 'lister']);

const VIEWING_INCLUDE = {
  property: {
    select: {
      id: true,
      title: true,
      price: true,
      currency: true,
      listingKind: true,
      moderationStatus: true,
      publicationStatus: true,
      availabilityStatus: true,
      deletedAt: true,
      governorateName: true,
      cityName: true,
      districtName: true,
      fullAddress: true,
      latitude: true,
      longitude: true,
      category: {
        select: {
          id: true,
          slug: true,
          nameAr: true,
          nameEn: true,
          parent: { select: { slug: true, nameAr: true, nameEn: true } },
        },
      },
      area: {
        select: {
          id: true,
          nameAr: true,
          nameEn: true,
          city: {
            select: {
              nameAr: true,
              nameEn: true,
              governorate: { select: { nameAr: true, nameEn: true } },
            },
          },
        },
      },
      media: {
        orderBy: [{ isPrimary: 'desc' as const }, { sortOrder: 'asc' as const }],
        take: 6,
        select: {
          id: true,
          mediaType: true,
          publicUrl: true,
          thumbnailUrl: true,
          isPrimary: true,
          sortOrder: true,
        },
      },
    },
  },
  seller: {
    select: {
      id: true,
      fullName: true,
      avatarUrl: true,
    },
  },
  sellerAccount: {
    select: {
      id: true,
      ownerUserId: true,
      displayName: true,
      logoUrl: true,
      sellerType: true,
      verificationStatus: true,
      verificationTier: true,
    },
  },
  _count: {
    select: {
      bookings: {
        where: { status: PropertyViewingBookingStatus.CONFIRMED },
      },
    },
  },
} satisfies Prisma.PropertyViewingInclude;

type ViewingWithRelations = Prisma.PropertyViewingGetPayload<{
  include: typeof VIEWING_INCLUDE;
}>;

interface LockedViewingRow {
  id: string;
  property_id: string;
  seller_id: string;
  seller_account_id: string;
  title: string;
  scheduled_date: Date;
  start_time: string;
  end_time: string;
  starts_at: Date;
  ends_at: Date;
  capacity: number;
  available_slots: number;
  status: string;
}

@Injectable()
export class ViewingsService {
  private readonly logger = new Logger(ViewingsService.name);

  constructor(private readonly prisma: PrismaService) {}

  // ---------------------------------------------------------------------------
  // Time & Date Helpers (Africa/Cairo UTC+2 / DST-aware ISO calculation)
  // ---------------------------------------------------------------------------

  private parseViewingWindow(
    scheduledDate: string,
    startTime: string,
    endTime: string,
  ): { scheduledDateObj: Date; startsAt: Date; endsAt: Date } {
    const [year, month, day] = scheduledDate.split('-').map(Number);
    const [startH, startM] = startTime.split(':').map(Number);
    const [endH, endM] = endTime.split(':').map(Number);

    const scheduledDateObj = new Date(Date.UTC(year, month - 1, day, 0, 0, 0));
    if (
      Number.isNaN(scheduledDateObj.getTime()) ||
      scheduledDateObj.getUTCFullYear() !== year ||
      scheduledDateObj.getUTCMonth() !== month - 1 ||
      scheduledDateObj.getUTCDate() !== day
    ) {
      throw new BadRequestException({
        code: 'INVALID_DATE',
        message: 'Invalid scheduledDate value',
      });
    }

    const startsAt = this.cairoLocalToUtc(year, month, day, startH, startM);
    const endsAt = this.cairoLocalToUtc(year, month, day, endH, endM);

    if (endsAt.getTime() <= startsAt.getTime()) {
      throw new BadRequestException({
        code: 'INVALID_TIME_RANGE',
        message: 'endTime must be after startTime',
      });
    }

    return { scheduledDateObj, startsAt, endsAt };
  }

  private cairoLocalToUtc(
    year: number,
    month: number,
    day: number,
    hour: number,
    minute: number,
  ): Date {
    // Determine Africa/Cairo offset at this date via Intl.DateTimeFormat
    const roughUtc = new Date(Date.UTC(year, month - 1, day, hour, minute, 0));
    const parts = new Intl.DateTimeFormat('en-US', {
      timeZone: 'Africa/Cairo',
      timeZoneName: 'shortOffset',
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
      hour: '2-digit',
      minute: '2-digit',
      hour12: false,
    }).formatToParts(roughUtc);

    const tzPart = parts.find((p) => p.type === 'timeZoneName')?.value ?? 'GMT+2';
    const match = tzPart.match(/GMT([+-])(\d{1,2})(?::?(\d{2}))?/);
    let offsetMinutes = 120; // default UTC+2
    if (match) {
      const sign = match[1] === '-' ? -1 : 1;
      const hrs = parseInt(match[2], 10);
      const mins = match[3] ? parseInt(match[3], 10) : 0;
      offsetMinutes = sign * (hrs * 60 + mins);
    }

    return new Date(roughUtc.getTime() - offsetMinutes * 60_000);
  }

  private getTodayCairoDateBounds(): { startOfDay: Date; endOfDay: Date } {
    const now = new Date();
    const fmt = new Intl.DateTimeFormat('en-CA', {
      timeZone: 'Africa/Cairo',
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
    });
    const todayStr = fmt.format(now); // YYYY-MM-DD
    const [y, m, d] = todayStr.split('-').map(Number);
    const startOfDay = this.cairoLocalToUtc(y, m, d, 0, 0);
    const endOfDay = new Date(startOfDay.getTime() + 24 * 60 * 60 * 1000 - 1);
    return { startOfDay, endOfDay };
  }

  private formatDateYmd(date: Date): string {
    return date.toISOString().slice(0, 10);
  }

  // ---------------------------------------------------------------------------
  // Outbox Notification Helper (Transactional)
  // ---------------------------------------------------------------------------

  private async enqueueNotification(
    tx: Prisma.TransactionClient,
    targetUserId: string,
    type: string,
    title: string,
    body: string,
    extraData: Record<string, string> = {},
  ): Promise<void> {
    await tx.outboxEvent.create({
      data: {
        aggregateType: 'PropertyViewing',
        aggregateId: extraData.viewingId || targetUserId,
        eventType: 'PUSH_NOTIFICATION',
        payload: {
          targetUserId,
          title,
          body,
          dataPayload: {
            type,
            ...extraData,
          },
        },
        status: 'PENDING',
      },
    });
  }

  // ---------------------------------------------------------------------------
  // Ownership & Eligibility Helpers
  // ---------------------------------------------------------------------------

  private async getAuthorizedSellerAccountIds(userId: string): Promise<string[]> {
    const accounts = await this.prisma.account.findMany({
      where: {
        isActive: true,
        deletedAt: null,
        OR: [
          { ownerUserId: userId },
          {
            members: {
              some: {
                userId,
                role: { in: Array.from(SELLER_MANAGE_ROLES) },
              },
            },
          },
        ],
      },
      select: { id: true },
    });
    return accounts.map((a) => a.id);
  }

  private async assertSellerCanManageAccount(
    tx: Prisma.TransactionClient,
    userId: string,
    accountId: string,
  ): Promise<void> {
    const account = await tx.account.findUnique({
      where: { id: accountId },
      select: {
        id: true,
        ownerUserId: true,
        isActive: true,
        deletedAt: true,
        verificationStatus: true,
        members: {
          where: { userId },
          select: { role: true },
        },
      },
    });

    if (!account || !account.isActive || account.deletedAt) {
      throw new ForbiddenException({
        code: 'SELLER_ACCOUNT_INACTIVE',
        message: 'Seller account is inactive or unavailable',
      });
    }

    const isOwner = account.ownerUserId === userId;
    const isAuthorizedMember = account.members.some((m) =>
      SELLER_MANAGE_ROLES.has(m.role),
    );

    if (!isOwner && !isAuthorizedMember) {
      throw new ForbiddenException({
        code: 'VIEWING_OWNERSHIP_REQUIRED',
        message: 'You do not have permission to manage viewings for this property',
      });
    }
  }

  private isListingPubliclyAvailable(listing: {
    moderationStatus: string;
    publicationStatus: string;
    availabilityStatus: string;
    deletedAt: Date | null;
  }): boolean {
    return (
      listing.deletedAt === null &&
      listing.moderationStatus === ModerationStatus.APPROVED &&
      listing.publicationStatus === PublicationStatus.PUBLISHED &&
      listing.availabilityStatus === AvailabilityStatus.AVAILABLE
    );
  }

  private mapViewingResponse(
    v: ViewingWithRelations,
    options?: {
      myBooking?: { id: string; status: string; bookedAt: Date; notes: string | null } | null;
      authorizedAccountIds?: Set<string>;
      currentUserId?: string | null;
    },
  ) {
    const primaryMedia = v.property.media[0];
    const propertyLocation =
      v.property.fullAddress ||
      [v.property.districtName, v.property.cityName, v.property.governorateName]
        .filter(Boolean)
        .join('، ') ||
      [
        v.property.area?.nameAr,
        v.property.area?.city?.nameAr,
        v.property.area?.city?.governorate?.nameAr,
      ]
        .filter(Boolean)
        .join('، ') ||
      v.location;

    const isOwner = Boolean(
      options?.currentUserId &&
        (v.sellerId === options.currentUserId ||
          v.sellerAccount.ownerUserId === options.currentUserId ||
          options?.authorizedAccountIds?.has(v.sellerAccountId)),
    );

    const confirmedBookingsCount = v._count?.bookings ?? Math.max(0, v.capacity - v.availableSlots);

    return {
      id: v.id,
      propertyId: v.propertyId,
      sellerId: v.sellerId,
      sellerAccountId: v.sellerAccountId,
      title: v.title,
      description: v.description,
      viewingType: v.viewingType,
      scheduledDate: this.formatDateYmd(v.scheduledDate),
      startTime: v.startTime,
      endTime: v.endTime,
      startsAt: v.startsAt.toISOString(),
      endsAt: v.endsAt.toISOString(),
      location: v.location,
      meetingUrl: v.meetingUrl,
      meetingInstructions: v.meetingInstructions,
      capacity: v.capacity,
      availableSlots: v.availableSlots,
      bookedCount: confirmedBookingsCount,
      status: v.status,
      cancellationReason: v.cancellationReason,
      cancelledAt: v.cancelledAt?.toISOString() ?? null,
      suspensionReason: v.suspensionReason,
      createdAt: v.createdAt.toISOString(),
      updatedAt: v.updatedAt.toISOString(),
      isOwner,
      myBooking: options?.myBooking
        ? {
            id: options.myBooking.id,
            status: options.myBooking.status,
            bookedAt: options.myBooking.bookedAt.toISOString(),
            notes: options.myBooking.notes,
          }
        : null,
      property: {
        id: v.property.id,
        title: v.property.title,
        price: Number(v.property.price),
        currency: v.property.currency,
        listingKind: v.property.listingKind,
        primaryImageUrl: primaryMedia?.publicUrl ?? null,
        images: v.property.media.map((m) => ({
          id: m.id,
          mediaType: m.mediaType,
          publicUrl: m.publicUrl,
          thumbnailUrl: m.thumbnailUrl,
          isPrimary: m.isPrimary,
        })),
        location: propertyLocation,
        governorateName:
          v.property.governorateName ?? v.property.area?.city?.governorate?.nameAr ?? null,
        cityName: v.property.cityName ?? v.property.area?.city?.nameAr ?? null,
        districtName: v.property.districtName ?? v.property.area?.nameAr ?? null,
        latitude: v.property.latitude ? Number(v.property.latitude) : null,
        longitude: v.property.longitude ? Number(v.property.longitude) : null,
        categorySlug: v.property.category?.slug ?? null,
        categoryNameAr: v.property.category?.nameAr ?? null,
        categoryNameEn: v.property.category?.nameEn ?? null,
        publicationStatus: v.property.publicationStatus,
        availabilityStatus: v.property.availabilityStatus,
        isAvailable: this.isListingPubliclyAvailable(v.property),
      },
      seller: {
        id: v.seller.id,
        accountId: v.sellerAccount.id,
        name: v.sellerAccount.displayName || v.seller.fullName,
        avatarUrl: v.sellerAccount.logoUrl || v.seller.avatarUrl,
        sellerType: v.sellerAccount.sellerType,
        isVerified: v.sellerAccount.verificationStatus === VerificationStatus.APPROVED,
        verificationTier: v.sellerAccount.verificationTier,
      },
    };
  }

  // ---------------------------------------------------------------------------
  // 1. Create Viewing (Seller Only, Property Ownership Verified)
  // ---------------------------------------------------------------------------

  async createViewing(userId: string, dto: CreateViewingDto) {
    const dbUser = await this.prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true,
        isActive: true,
        deletedAt: true,
        moderationStatus: true,
        sellerStatus: true,
      },
    });

    if (
      !dbUser ||
      !dbUser.isActive ||
      dbUser.deletedAt ||
      dbUser.moderationStatus !== 'active'
    ) {
      throw new ForbiddenException({
        code: 'ACCOUNT_INACTIVE',
        message: 'Your account is inactive or restricted',
      });
    }

    if (dbUser.sellerStatus !== SellerApplicationStatus.APPROVED) {
      throw new ForbiddenException({
        code: 'SELLER_VERIFICATION_REQUIRED',
        message: 'Only verified sellers can create property viewings',
      });
    }

    const { scheduledDateObj, startsAt, endsAt } = this.parseViewingWindow(
      dto.scheduledDate,
      dto.startTime,
      dto.endTime,
    );

    if (startsAt.getTime() <= Date.now()) {
      throw new BadRequestException({
        code: 'VIEWING_IN_PAST',
        message: 'Viewing start time must be in the future',
      });
    }

    const listing = await this.prisma.listing.findUnique({
      where: { id: dto.propertyId },
      include: {
        category: { include: { parent: true } },
        account: {
          select: {
            id: true,
            ownerUserId: true,
            isActive: true,
            deletedAt: true,
            verificationStatus: true,
            members: { where: { userId }, select: { role: true } },
          },
        },
        area: {
          select: {
            nameAr: true,
            city: {
              select: {
                nameAr: true,
                governorate: { select: { nameAr: true } },
              },
            },
          },
        },
      },
    });

    if (!listing || listing.deletedAt) {
      throw new NotFoundException({
        code: 'PROPERTY_NOT_FOUND',
        message: 'Property listing not found',
      });
    }

    const rootSlug = listing.category?.parent?.slug ?? listing.category?.slug;
    if (rootSlug !== MarketplaceSection.REAL_ESTATE) {
      throw new BadRequestException({
        code: 'NOT_REAL_ESTATE_PROPERTY',
        message: 'Live property viewings can only be created for real estate listings',
      });
    }

    if (!this.isListingPubliclyAvailable(listing)) {
      throw new BadRequestException({
        code: 'PROPERTY_NOT_AVAILABLE',
        message:
          'Viewings can only be scheduled for approved, published, and available properties',
      });
    }

    const isOwner = listing.account.ownerUserId === userId;
    const isAuthorizedMember = listing.account.members.some((m) =>
      SELLER_MANAGE_ROLES.has(m.role),
    );
    if (
      (!isOwner && !isAuthorizedMember) ||
      !listing.account.isActive ||
      listing.account.deletedAt ||
      listing.account.verificationStatus !== VerificationStatus.APPROVED
    ) {
      throw new ForbiddenException({
        code: 'PROPERTY_OWNERSHIP_REQUIRED',
        message: 'You can only create viewings for your own approved properties',
      });
    }

    const resolvedLocation =
      dto.location?.trim() ||
      listing.fullAddress ||
      [listing.districtName, listing.cityName, listing.governorateName]
        .filter(Boolean)
        .join('، ') ||
      [
        listing.area?.nameAr,
        listing.area?.city?.nameAr,
        listing.area?.city?.governorate?.nameAr,
      ]
        .filter(Boolean)
        .join('، ') ||
      listing.title;

    const created = await this.prisma.$transaction(async (tx) => {
      const viewing = await tx.propertyViewing.create({
        data: {
          propertyId: listing.id,
          sellerId: userId,
          sellerAccountId: listing.accountId,
          title: dto.title.trim(),
          description: dto.description?.trim() || null,
          viewingType: dto.viewingType,
          scheduledDate: scheduledDateObj,
          startTime: dto.startTime,
          endTime: dto.endTime,
          startsAt,
          endsAt,
          location: resolvedLocation,
          meetingUrl: dto.meetingUrl?.trim() || null,
          meetingInstructions: dto.meetingInstructions?.trim() || null,
          capacity: dto.capacity,
          availableSlots: dto.capacity,
          status: PropertyViewingStatus.SCHEDULED,
        },
        include: VIEWING_INCLUDE,
      });

      await this.enqueueNotification(
        tx,
        userId,
        'VIEWING_CREATED',
        'تم إنشاء معاينة جديدة',
        `تم نشر معاينة "${viewing.title}" بتاريخ ${dto.scheduledDate} الساعة ${dto.startTime}.`,
        {
          viewingId: viewing.id,
          propertyId: viewing.propertyId,
          targetRoute: `/real-estate/live-viewings/${viewing.id}`,
        },
      );

      return viewing;
    });

    this.logger.log(
      `Viewing created: id=${created.id} propertyId=${created.propertyId} sellerId=${userId}`,
    );

    return this.mapViewingResponse(created, {
      currentUserId: userId,
      authorizedAccountIds: new Set([created.sellerAccountId]),
    });
  }

  // ---------------------------------------------------------------------------
  // 2. List Public Viewings (Search, Filter, Sort, Pagination)
  // ---------------------------------------------------------------------------

  async listViewings(query: GetViewingsQueryDto, currentUserId?: string | null) {
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const skip = (page - 1) * limit;
    const now = new Date();

    const andConditions: Prisma.PropertyViewingWhereInput[] = [
      // Never expose admin-suspended viewings publicly
      { status: { not: PropertyViewingStatus.SUSPENDED } },
    ];

    if (query.propertyId) {
      andConditions.push({ propertyId: query.propertyId });
    }

    if (query.viewingType) {
      andConditions.push({ viewingType: query.viewingType });
    }

    // Timeframe tabs
    if (query.status) {
      andConditions.push({ status: query.status });
    } else if (query.timeframe === ViewingTimeframeFilter.UPCOMING) {
      andConditions.push({
        status: { in: [PropertyViewingStatus.SCHEDULED, PropertyViewingStatus.LIVE] },
        endsAt: { gt: now },
        property: {
          deletedAt: null,
          publicationStatus: PublicationStatus.PUBLISHED,
          availabilityStatus: AvailabilityStatus.AVAILABLE,
        },
      });
    } else if (query.timeframe === ViewingTimeframeFilter.TODAY) {
      const { startOfDay, endOfDay } = this.getTodayCairoDateBounds();
      andConditions.push({
        status: { in: [PropertyViewingStatus.SCHEDULED, PropertyViewingStatus.LIVE] },
        startsAt: { gte: startOfDay, lte: endOfDay },
        property: {
          deletedAt: null,
          publicationStatus: PublicationStatus.PUBLISHED,
          availabilityStatus: AvailabilityStatus.AVAILABLE,
        },
      });
    } else if (query.timeframe === ViewingTimeframeFilter.COMPLETED) {
      andConditions.push({
        OR: [
          { status: PropertyViewingStatus.COMPLETED },
          {
            status: { in: [PropertyViewingStatus.SCHEDULED, PropertyViewingStatus.LIVE] },
            endsAt: { lte: now },
          },
        ],
      });
    } else if (query.timeframe === ViewingTimeframeFilter.CANCELLED) {
      andConditions.push({ status: PropertyViewingStatus.CANCELLED });
    } else {
      // ALL: hide deleted properties unless specifically viewing cancelled/completed
      andConditions.push({ property: { deletedAt: null } });
    }

    // Free-text search
    if (query.q && query.q.trim().length > 0) {
      const term = query.q.trim();
      andConditions.push({
        OR: [
          { title: { contains: term, mode: 'insensitive' } },
          { description: { contains: term, mode: 'insensitive' } },
          { location: { contains: term, mode: 'insensitive' } },
          { property: { title: { contains: term, mode: 'insensitive' } } },
          { property: { cityName: { contains: term, mode: 'insensitive' } } },
          { property: { districtName: { contains: term, mode: 'insensitive' } } },
          { property: { governorateName: { contains: term, mode: 'insensitive' } } },
        ],
      });
    }

    // Area / Location filter
    if (query.area && query.area.trim().length > 0) {
      const areaTerm = query.area.trim();
      andConditions.push({
        OR: [
          { location: { contains: areaTerm, mode: 'insensitive' } },
          { property: { governorateName: { contains: areaTerm, mode: 'insensitive' } } },
          { property: { cityName: { contains: areaTerm, mode: 'insensitive' } } },
          { property: { districtName: { contains: areaTerm, mode: 'insensitive' } } },
          { property: { area: { nameAr: { contains: areaTerm, mode: 'insensitive' } } } },
          { property: { area: { nameEn: { contains: areaTerm, mode: 'insensitive' } } } },
        ],
      });
    }

    // Property type / sub-category / listingKind filter
    if (query.propertyType && query.propertyType.trim().length > 0) {
      const pType = query.propertyType.trim();
      andConditions.push({
        OR: [
          { property: { listingKind: { equals: pType, mode: 'insensitive' } } },
          { property: { category: { slug: { contains: pType, mode: 'insensitive' } } } },
          { property: { category: { nameAr: { contains: pType, mode: 'insensitive' } } } },
          { property: { category: { nameEn: { contains: pType, mode: 'insensitive' } } } },
        ],
      });
    }

    // Price range filter
    if (query.minPrice !== undefined || query.maxPrice !== undefined) {
      const priceFilter: Prisma.DecimalFilter = {};
      if (query.minPrice !== undefined) priceFilter.gte = query.minPrice;
      if (query.maxPrice !== undefined) priceFilter.lte = query.maxPrice;
      andConditions.push({ property: { price: priceFilter } });
    }

    // Date range filter
    if (query.dateFrom) {
      andConditions.push({ scheduledDate: { gte: new Date(`${query.dateFrom}T00:00:00.000Z`) } });
    }
    if (query.dateTo) {
      andConditions.push({ scheduledDate: { lte: new Date(`${query.dateTo}T23:59:59.999Z`) } });
    }

    const where: Prisma.PropertyViewingWhereInput = { AND: andConditions };

    let orderBy: Prisma.PropertyViewingOrderByWithRelationInput[] = [
      { startsAt: 'asc' },
      { createdAt: 'desc' },
    ];
    switch (query.sort) {
      case ViewingSortOption.NEWEST:
        orderBy = [{ createdAt: 'desc' }];
        break;
      case ViewingSortOption.PRICE_ASC:
        orderBy = [{ property: { price: 'asc' } }, { startsAt: 'asc' }];
        break;
      case ViewingSortOption.PRICE_DESC:
        orderBy = [{ property: { price: 'desc' } }, { startsAt: 'asc' }];
        break;
      case ViewingSortOption.SLOTS_DESC:
        orderBy = [{ availableSlots: 'desc' }, { startsAt: 'asc' }];
        break;
      case ViewingSortOption.SOONEST:
      default:
        orderBy = [{ startsAt: 'asc' }, { createdAt: 'desc' }];
        break;
    }

    const [total, items] = await Promise.all([
      this.prisma.propertyViewing.count({ where }),
      this.prisma.propertyViewing.findMany({
        where,
        include: VIEWING_INCLUDE,
        orderBy,
        skip,
        take: limit,
      }),
    ]);

    let myBookingsMap = new Map<
      string,
      { id: string; status: string; bookedAt: Date; notes: string | null }
    >();
    let authorizedAccountIds = new Set<string>();

    if (currentUserId && items.length > 0) {
      const [bookings, accountIds] = await Promise.all([
        this.prisma.propertyViewingBooking.findMany({
          where: {
            userId: currentUserId,
            viewingId: { in: items.map((i) => i.id) },
          },
          select: { id: true, viewingId: true, status: true, bookedAt: true, notes: true },
        }),
        this.getAuthorizedSellerAccountIds(currentUserId),
      ]);
      myBookingsMap = new Map(bookings.map((b) => [b.viewingId, b]));
      authorizedAccountIds = new Set(accountIds);
    }

    return {
      items: items.map((item) =>
        this.mapViewingResponse(item, {
          myBooking: myBookingsMap.get(item.id) ?? null,
          authorizedAccountIds,
          currentUserId,
        }),
      ),
      pagination: {
        total,
        page,
        limit,
        totalPages: Math.max(1, Math.ceil(total / limit)),
      },
    };
  }

  // ---------------------------------------------------------------------------
  // 3. Get Viewing By ID
  // ---------------------------------------------------------------------------

  async getViewingById(viewingId: string, currentUserId?: string | null) {
    const viewing = await this.prisma.propertyViewing.findUnique({
      where: { id: viewingId },
      include: VIEWING_INCLUDE,
    });

    if (!viewing) {
      throw new NotFoundException({
        code: 'VIEWING_NOT_FOUND',
        message: 'Property viewing not found',
      });
    }

    let myBooking: { id: string; status: string; bookedAt: Date; notes: string | null } | null =
      null;
    let authorizedAccountIds = new Set<string>();

    if (currentUserId) {
      const [booking, accountIds] = await Promise.all([
        this.prisma.propertyViewingBooking.findUnique({
          where: {
            uq_property_viewing_booking_user: {
              viewingId,
              userId: currentUserId,
            },
          },
          select: { id: true, status: true, bookedAt: true, notes: true },
        }),
        this.getAuthorizedSellerAccountIds(currentUserId),
      ]);
      myBooking = booking;
      authorizedAccountIds = new Set(accountIds);
    }

    return this.mapViewingResponse(viewing, {
      myBooking,
      authorizedAccountIds,
      currentUserId,
    });
  }

  // ---------------------------------------------------------------------------
  // 4. Update Viewing (Seller Only, Transactional)
  // ---------------------------------------------------------------------------

  async updateViewing(viewingId: string, userId: string, dto: UpdateViewingDto) {
    const updated = await this.prisma.$transaction(async (tx) => {
      const rows = await tx.$queryRaw<LockedViewingRow[]>`
        SELECT id, property_id, seller_id, seller_account_id, title, scheduled_date,
               start_time, end_time, starts_at, ends_at, capacity, available_slots, status
        FROM property_viewings
        WHERE id = ${viewingId}::uuid
        FOR UPDATE
      `;

      const existing = rows[0];
      if (!existing) {
        throw new NotFoundException({
          code: 'VIEWING_NOT_FOUND',
          message: 'Property viewing not found',
        });
      }

      await this.assertSellerCanManageAccount(tx, userId, existing.seller_account_id);

      if (existing.status === PropertyViewingStatus.SUSPENDED) {
        throw new ForbiddenException({
          code: 'VIEWING_SUSPENDED',
          message: 'Suspended viewings cannot be modified by the seller',
        });
      }

      const nextDate = dto.scheduledDate ?? this.formatDateYmd(existing.scheduled_date);
      const nextStart = dto.startTime ?? existing.start_time;
      const nextEnd = dto.endTime ?? existing.end_time;
      const scheduleChanged =
        dto.scheduledDate !== undefined ||
        dto.startTime !== undefined ||
        dto.endTime !== undefined;

      let scheduledDateObj = existing.scheduled_date;
      let startsAt = existing.starts_at;
      let endsAt = existing.ends_at;

      if (scheduleChanged) {
        const parsed = this.parseViewingWindow(nextDate, nextStart, nextEnd);
        if (parsed.startsAt.getTime() <= Date.now()) {
          throw new BadRequestException({
            code: 'VIEWING_IN_PAST',
            message: 'Rescheduled viewing start time must be in the future',
          });
        }
        scheduledDateObj = parsed.scheduledDateObj;
        startsAt = parsed.startsAt;
        endsAt = parsed.endsAt;
      }

      const bookedCount = Math.max(0, existing.capacity - existing.available_slots);
      const nextCapacity = dto.capacity ?? existing.capacity;
      if (nextCapacity < bookedCount) {
        throw new BadRequestException({
          code: 'CAPACITY_BELOW_BOOKED',
          message: `Capacity cannot be less than current confirmed bookings (${bookedCount})`,
        });
      }
      const nextAvailableSlots = nextCapacity - bookedCount;

      const nextStatus = dto.status ?? (existing.status as PropertyViewingStatus);
      const becameCancelled =
        nextStatus === PropertyViewingStatus.CANCELLED &&
        existing.status !== PropertyViewingStatus.CANCELLED;

      const saved = await tx.propertyViewing.update({
        where: { id: viewingId },
        data: {
          title: dto.title !== undefined ? dto.title.trim() : undefined,
          description: dto.description !== undefined ? dto.description.trim() : undefined,
          viewingType: dto.viewingType,
          scheduledDate: scheduleChanged ? scheduledDateObj : undefined,
          startTime: scheduleChanged ? nextStart : undefined,
          endTime: scheduleChanged ? nextEnd : undefined,
          startsAt: scheduleChanged ? startsAt : undefined,
          endsAt: scheduleChanged ? endsAt : undefined,
          location: dto.location !== undefined ? dto.location.trim() : undefined,
          meetingUrl: dto.meetingUrl !== undefined ? dto.meetingUrl.trim() : undefined,
          meetingInstructions:
            dto.meetingInstructions !== undefined
              ? dto.meetingInstructions.trim()
              : undefined,
          capacity: nextCapacity,
          availableSlots: nextAvailableSlots,
          status: nextStatus,
          cancellationReason: becameCancelled
            ? dto.cancellationReason?.trim() || 'Cancelled by seller'
            : undefined,
          cancelledAt: becameCancelled ? new Date() : undefined,
          reminderSentAt: scheduleChanged ? null : undefined,
        },
        include: VIEWING_INCLUDE,
      });

      if (scheduleChanged || becameCancelled) {
        const confirmedBookings = await tx.propertyViewingBooking.findMany({
          where: {
            viewingId,
            status: PropertyViewingBookingStatus.CONFIRMED,
          },
          select: { userId: true },
        });

        for (const booking of confirmedBookings) {
          if (becameCancelled) {
            await this.enqueueNotification(
              tx,
              booking.userId,
              'VIEWING_CANCELLED',
              'تم إلغاء المعاينة',
              `تم إلغاء معاينة "${saved.title}".${saved.cancellationReason ? ` السبب: ${saved.cancellationReason}` : ''}`,
              {
                viewingId: saved.id,
                propertyId: saved.propertyId,
                targetRoute: `/real-estate/live-viewings/${saved.id}`,
              },
            );
          } else if (scheduleChanged) {
            await this.enqueueNotification(
              tx,
              booking.userId,
              'VIEWING_RESCHEDULED',
              'تم تعديل موعد المعاينة',
              `تم تعديل موعد معاينة "${saved.title}" إلى ${nextDate} من ${nextStart} إلى ${nextEnd}.`,
              {
                viewingId: saved.id,
                propertyId: saved.propertyId,
                targetRoute: `/real-estate/live-viewings/${saved.id}`,
              },
            );
          }
        }
      }

      return saved;
    });

    this.logger.log(`Viewing updated: id=${viewingId} by userId=${userId}`);

    return this.mapViewingResponse(updated, {
      currentUserId: userId,
      authorizedAccountIds: new Set([updated.sellerAccountId]),
    });
  }

  // ---------------------------------------------------------------------------
  // 5. Cancel / Delete Viewing (Seller Only, Transactional)
  // ---------------------------------------------------------------------------

  async cancelViewing(viewingId: string, userId: string, reason?: string) {
    const cancelled = await this.prisma.$transaction(async (tx) => {
      const rows = await tx.$queryRaw<LockedViewingRow[]>`
        SELECT id, property_id, seller_id, seller_account_id, title, scheduled_date,
               start_time, end_time, starts_at, ends_at, capacity, available_slots, status
        FROM property_viewings
        WHERE id = ${viewingId}::uuid
        FOR UPDATE
      `;

      const existing = rows[0];
      if (!existing) {
        throw new NotFoundException({
          code: 'VIEWING_NOT_FOUND',
          message: 'Property viewing not found',
        });
      }

      await this.assertSellerCanManageAccount(tx, userId, existing.seller_account_id);

      if (existing.status === PropertyViewingStatus.CANCELLED) {
        return tx.propertyViewing.findUniqueOrThrow({
          where: { id: viewingId },
          include: VIEWING_INCLUDE,
        });
      }

      const saved = await tx.propertyViewing.update({
        where: { id: viewingId },
        data: {
          status: PropertyViewingStatus.CANCELLED,
          cancellationReason: reason?.trim() || 'Cancelled by seller',
          cancelledAt: new Date(),
        },
        include: VIEWING_INCLUDE,
      });

      const confirmedBookings = await tx.propertyViewingBooking.findMany({
        where: {
          viewingId,
          status: PropertyViewingBookingStatus.CONFIRMED,
        },
        select: { userId: true },
      });

      for (const booking of confirmedBookings) {
        await this.enqueueNotification(
          tx,
          booking.userId,
          'VIEWING_CANCELLED',
          'تم إلغاء المعاينة',
          `تم إلغاء معاينة "${saved.title}".${saved.cancellationReason ? ` السبب: ${saved.cancellationReason}` : ''}`,
          {
            viewingId: saved.id,
            propertyId: saved.propertyId,
            targetRoute: `/real-estate/live-viewings/${saved.id}`,
          },
        );
      }

      return saved;
    });

    this.logger.log(`Viewing cancelled: id=${viewingId} by userId=${userId}`);

    return this.mapViewingResponse(cancelled, {
      currentUserId: userId,
      authorizedAccountIds: new Set([cancelled.sellerAccountId]),
    });
  }

  // ---------------------------------------------------------------------------
  // 6. Book a Slot (Buyer, Transactional with FOR UPDATE Lock)
  // ---------------------------------------------------------------------------

  async bookViewing(viewingId: string, userId: string, dto: BookViewingDto) {
    const result = await this.prisma.$transaction(async (tx) => {
      const rows = await tx.$queryRaw<LockedViewingRow[]>`
        SELECT id, property_id, seller_id, seller_account_id, title, scheduled_date,
               start_time, end_time, starts_at, ends_at, capacity, available_slots, status
        FROM property_viewings
        WHERE id = ${viewingId}::uuid
        FOR UPDATE
      `;

      const viewing = rows[0];
      if (!viewing) {
        throw new NotFoundException({
          code: 'VIEWING_NOT_FOUND',
          message: 'Property viewing not found',
        });
      }

      if (
        viewing.status !== PropertyViewingStatus.SCHEDULED &&
        viewing.status !== PropertyViewingStatus.LIVE
      ) {
        throw new BadRequestException({
          code: 'VIEWING_NOT_BOOKABLE',
          message: `Viewing cannot be booked in status ${viewing.status}`,
        });
      }

      if (new Date(viewing.ends_at).getTime() <= Date.now()) {
        throw new BadRequestException({
          code: 'VIEWING_ENDED',
          message: 'This viewing has already ended',
        });
      }

      // Verify property is still available
      const property = await tx.listing.findUnique({
        where: { id: viewing.property_id },
        select: {
          id: true,
          moderationStatus: true,
          publicationStatus: true,
          availabilityStatus: true,
          deletedAt: true,
          account: {
            select: {
              ownerUserId: true,
              members: { where: { userId }, select: { role: true } },
            },
          },
        },
      });

      if (!property || !this.isListingPubliclyAvailable(property)) {
        throw new BadRequestException({
          code: 'PROPERTY_NOT_AVAILABLE',
          message: 'The associated property is no longer available',
        });
      }

      // Prevent seller/team from booking their own viewing
      if (
        viewing.seller_id === userId ||
        property.account.ownerUserId === userId ||
        property.account.members.length > 0
      ) {
        throw new BadRequestException({
          code: 'CANNOT_BOOK_OWN_VIEWING',
          message: 'Sellers cannot book a slot in their own viewing',
        });
      }

      // Prevent duplicate active booking
      const existingBooking = await tx.propertyViewingBooking.findUnique({
        where: {
          uq_property_viewing_booking_user: {
            viewingId,
            userId,
          },
        },
      });

      if (existingBooking?.status === PropertyViewingBookingStatus.CONFIRMED) {
        throw new ConflictException({
          code: 'ALREADY_BOOKED',
          message: 'You have already booked a slot in this viewing',
        });
      }

      // Enforce capacity strictly inside the lock
      if (viewing.available_slots <= 0) {
        throw new ConflictException({
          code: 'VIEWING_FULL',
          message: 'No available slots remaining for this viewing',
        });
      }

      const booking = existingBooking
        ? await tx.propertyViewingBooking.update({
            where: { id: existingBooking.id },
            data: {
              status: PropertyViewingBookingStatus.CONFIRMED,
              notes: dto.notes?.trim() || null,
              cancellationReason: null,
              cancelledAt: null,
              bookedAt: new Date(),
            },
          })
        : await tx.propertyViewingBooking.create({
            data: {
              viewingId,
              userId,
              status: PropertyViewingBookingStatus.CONFIRMED,
              notes: dto.notes?.trim() || null,
            },
          });

      const updatedViewing = await tx.propertyViewing.update({
        where: { id: viewingId },
        data: { availableSlots: { decrement: 1 } },
        select: { availableSlots: true, capacity: true },
      });

      // Notify buyer (confirmation) and seller (new attendee)
      await this.enqueueNotification(
        tx,
        userId,
        'VIEWING_BOOKING_CONFIRMED',
        'تم تأكيد حجز المعاينة',
        `تم تأكيد حجزك في معاينة "${viewing.title}" بتاريخ ${this.formatDateYmd(viewing.scheduled_date)} الساعة ${viewing.start_time}.`,
        {
          viewingId,
          bookingId: booking.id,
          propertyId: viewing.property_id,
          targetRoute: `/real-estate/live-viewings/${viewingId}`,
        },
      );

      await this.enqueueNotification(
        tx,
        viewing.seller_id,
        'VIEWING_NEW_BOOKING',
        'حجز جديد على معاينتك',
        `قام مشترٍ بحجز مقعد في معاينة "${viewing.title}". المقاعد المتبقية: ${updatedViewing.availableSlots}.`,
        {
          viewingId,
          bookingId: booking.id,
          propertyId: viewing.property_id,
          targetRoute: `/real-estate/live-viewings/${viewingId}`,
        },
      );

      return {
        booking: {
          id: booking.id,
          viewingId: booking.viewingId,
          userId: booking.userId,
          status: booking.status,
          notes: booking.notes,
          bookedAt: booking.bookedAt.toISOString(),
        },
        availableSlots: updatedViewing.availableSlots,
        capacity: updatedViewing.capacity,
      };
    });

    this.logger.log(`Viewing booked: viewingId=${viewingId} userId=${userId}`);
    return result;
  }

  // ---------------------------------------------------------------------------
  // 7. Cancel Buyer Booking (Transactional)
  // ---------------------------------------------------------------------------

  async cancelBooking(
    viewingId: string,
    userId: string,
    dto?: CancelViewingBookingDto,
  ) {
    const result = await this.prisma.$transaction(async (tx) => {
      const rows = await tx.$queryRaw<LockedViewingRow[]>`
        SELECT id, property_id, seller_id, seller_account_id, title, scheduled_date,
               start_time, end_time, starts_at, ends_at, capacity, available_slots, status
        FROM property_viewings
        WHERE id = ${viewingId}::uuid
        FOR UPDATE
      `;

      const viewing = rows[0];
      if (!viewing) {
        throw new NotFoundException({
          code: 'VIEWING_NOT_FOUND',
          message: 'Property viewing not found',
        });
      }

      if (viewing.status === PropertyViewingStatus.COMPLETED) {
        throw new BadRequestException({
          code: 'VIEWING_ALREADY_COMPLETED',
          message: 'Cannot cancel booking for a completed viewing',
        });
      }

      const threeHoursMs = 3 * 60 * 60 * 1000;
      if (
        viewing.starts_at &&
        new Date(viewing.starts_at).getTime() - Date.now() < threeHoursMs
      ) {
        throw new BadRequestException({
          code: 'CANCELLATION_WINDOW_CLOSED',
          message: 'لا يمكن إلغاء المعاينة قبل الموعد بأقل من 3 ساعات',
        });
      }

      const existingBooking = await tx.propertyViewingBooking.findUnique({
        where: {
          uq_property_viewing_booking_user: {
            viewingId,
            userId,
          },
        },
      });

      if (
        !existingBooking ||
        existingBooking.status !== PropertyViewingBookingStatus.CONFIRMED
      ) {
        throw new NotFoundException({
          code: 'BOOKING_NOT_FOUND',
          message: 'Active booking not found for this viewing',
        });
      }

      const updatedBooking = await tx.propertyViewingBooking.update({
        where: { id: existingBooking.id },
        data: {
          status: PropertyViewingBookingStatus.CANCELLED,
          cancellationReason: dto?.reason?.trim() || 'Cancelled by buyer',
          cancelledAt: new Date(),
        },
      });

      const nextAvailable = Math.min(viewing.capacity, viewing.available_slots + 1);
      await tx.propertyViewing.update({
        where: { id: viewingId },
        data: { availableSlots: nextAvailable },
      });

      await this.enqueueNotification(
        tx,
        userId,
        'VIEWING_BOOKING_CANCELLED',
        'تم إلغاء حجز المعاينة',
        `تم إلغاء حجزك في معاينة "${viewing.title}".`,
        {
          viewingId,
          bookingId: updatedBooking.id,
          propertyId: viewing.property_id,
          targetRoute: `/real-estate/live-viewings/${viewingId}`,
        },
      );

      await this.enqueueNotification(
        tx,
        viewing.seller_id,
        'VIEWING_BOOKING_CANCELLED_BY_BUYER',
        'تم إلغاء حجز في معاينتك',
        `ألغى أحد المشترين حجزه في معاينة "${viewing.title}". المقاعد المتاحة الآن: ${nextAvailable}.`,
        {
          viewingId,
          bookingId: updatedBooking.id,
          propertyId: viewing.property_id,
          targetRoute: `/real-estate/live-viewings/${viewingId}`,
        },
      );

      return {
        booking: {
          id: updatedBooking.id,
          viewingId: updatedBooking.viewingId,
          status: updatedBooking.status,
          cancelledAt: updatedBooking.cancelledAt?.toISOString() ?? null,
          cancellationReason: updatedBooking.cancellationReason,
        },
        availableSlots: nextAvailable,
        capacity: viewing.capacity,
      };
    });

    this.logger.log(`Viewing booking cancelled: viewingId=${viewingId} userId=${userId}`);
    return result;
  }

  // ---------------------------------------------------------------------------
  // 8. Get Viewing Bookings (Seller Only)
  // ---------------------------------------------------------------------------

  async getViewingBookings(viewingId: string, userId: string) {
    const viewing = await this.prisma.propertyViewing.findUnique({
      where: { id: viewingId },
      select: {
        id: true,
        propertyId: true,
        sellerAccountId: true,
        title: true,
        capacity: true,
        availableSlots: true,
        status: true,
      },
    });

    if (!viewing) {
      throw new NotFoundException({
        code: 'VIEWING_NOT_FOUND',
        message: 'Property viewing not found',
      });
    }

    await this.assertSellerCanManageAccount(this.prisma, userId, viewing.sellerAccountId);

    const bookings = await this.prisma.propertyViewingBooking.findMany({
      where: { viewingId },
      orderBy: [{ status: 'asc' }, { bookedAt: 'desc' }],
      include: {
        user: {
          select: {
            id: true,
            fullName: true,
            avatarUrl: true,
            phone: true,
          },
        },
      },
    });

    return {
      viewingId: viewing.id,
      propertyId: viewing.propertyId,
      title: viewing.title,
      capacity: viewing.capacity,
      availableSlots: viewing.availableSlots,
      status: viewing.status,
      items: bookings.map((b) => ({
        id: b.id,
        viewingId: b.viewingId,
        userId: b.userId,
        status: b.status,
        notes: b.notes,
        cancellationReason: b.cancellationReason,
        bookedAt: b.bookedAt.toISOString(),
        cancelledAt: b.cancelledAt?.toISOString() ?? null,
        buyer: {
          id: b.user.id,
          fullName: b.user.fullName,
          avatarUrl: b.user.avatarUrl,
          phone: b.user.phone,
        },
      })),
    };
  }

  // ---------------------------------------------------------------------------
  // 9. Get Seller's Own Viewings (Seller Center)
  // ---------------------------------------------------------------------------

  async getSellerViewings(userId: string, query: GetViewingsQueryDto) {
    const accountIds = await this.getAuthorizedSellerAccountIds(userId);
    if (accountIds.length === 0) {
      return {
        items: [],
        pagination: { total: 0, page: query.page ?? 1, limit: query.limit ?? 20, totalPages: 1 },
        summary: {
          totalViewings: 0,
          upcomingCount: 0,
          todayCount: 0,
          totalConfirmedBookings: 0,
        },
      };
    }

    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const skip = (page - 1) * limit;
    const now = new Date();
    const { startOfDay, endOfDay } = this.getTodayCairoDateBounds();

    const baseWhere: Prisma.PropertyViewingWhereInput = {
      sellerAccountId: { in: accountIds },
    };

    const filterAnd: Prisma.PropertyViewingWhereInput[] = [baseWhere];
    if (query.status) filterAnd.push({ status: query.status });
    if (query.propertyId) filterAnd.push({ propertyId: query.propertyId });
    if (query.viewingType) filterAnd.push({ viewingType: query.viewingType });
    if (query.q && query.q.trim()) {
      const term = query.q.trim();
      filterAnd.push({
        OR: [
          { title: { contains: term, mode: 'insensitive' } },
          { location: { contains: term, mode: 'insensitive' } },
          { property: { title: { contains: term, mode: 'insensitive' } } },
        ],
      });
    }

    const where: Prisma.PropertyViewingWhereInput = { AND: filterAnd };

    const [total, items, totalViewings, upcomingCount, todayCount, totalConfirmedBookings] =
      await Promise.all([
        this.prisma.propertyViewing.count({ where }),
        this.prisma.propertyViewing.findMany({
          where,
          include: VIEWING_INCLUDE,
          orderBy: [{ startsAt: 'asc' }, { createdAt: 'desc' }],
          skip,
          take: limit,
        }),
        this.prisma.propertyViewing.count({ where: baseWhere }),
        this.prisma.propertyViewing.count({
          where: {
            ...baseWhere,
            status: { in: [PropertyViewingStatus.SCHEDULED, PropertyViewingStatus.LIVE] },
            endsAt: { gt: now },
          },
        }),
        this.prisma.propertyViewing.count({
          where: {
            ...baseWhere,
            status: { in: [PropertyViewingStatus.SCHEDULED, PropertyViewingStatus.LIVE] },
            startsAt: { gte: startOfDay, lte: endOfDay },
          },
        }),
        this.prisma.propertyViewingBooking.count({
          where: {
            status: PropertyViewingBookingStatus.CONFIRMED,
            viewing: baseWhere,
          },
        }),
      ]);

    const authorizedSet = new Set(accountIds);

    return {
      items: items.map((item) =>
        this.mapViewingResponse(item, {
          currentUserId: userId,
          authorizedAccountIds: authorizedSet,
        }),
      ),
      pagination: {
        total,
        page,
        limit,
        totalPages: Math.max(1, Math.ceil(total / limit)),
      },
      summary: {
        totalViewings,
        upcomingCount,
        todayCount,
        totalConfirmedBookings,
      },
    };
  }

  // ---------------------------------------------------------------------------
  // 10. Get Authenticated Buyer's Booked Viewings
  // ---------------------------------------------------------------------------

  async getMyBookedViewings(userId: string, page = 1, limit = 20) {
    const skip = (page - 1) * limit;
    const where: Prisma.PropertyViewingBookingWhereInput = { userId };

    const [total, bookings] = await Promise.all([
      this.prisma.propertyViewingBooking.count({ where }),
      this.prisma.propertyViewingBooking.findMany({
        where,
        orderBy: [{ bookedAt: 'desc' }],
        skip,
        take: limit,
        include: {
          viewing: {
            include: VIEWING_INCLUDE,
          },
        },
      }),
    ]);

    return {
      items: bookings.map((b) => ({
        id: b.id,
        status: b.status,
        notes: b.notes,
        cancellationReason: b.cancellationReason,
        bookedAt: b.bookedAt.toISOString(),
        cancelledAt: b.cancelledAt?.toISOString() ?? null,
        viewing: this.mapViewingResponse(b.viewing, {
          myBooking: {
            id: b.id,
            status: b.status,
            bookedAt: b.bookedAt,
            notes: b.notes,
          },
          currentUserId: userId,
        }),
      })),
      pagination: {
        total,
        page,
        limit,
        totalPages: Math.max(1, Math.ceil(total / limit)),
      },
    };
  }

  // ---------------------------------------------------------------------------
  // 11. Report Viewing (Buyer / User)
  // ---------------------------------------------------------------------------

  async reportViewing(viewingId: string, userId: string, dto: ReportViewingDto) {
    const viewing = await this.prisma.propertyViewing.findUnique({
      where: { id: viewingId },
      select: { id: true },
    });
    if (!viewing) {
      throw new NotFoundException({
        code: 'VIEWING_NOT_FOUND',
        message: 'Property viewing not found',
      });
    }

    const report = await this.prisma.propertyViewingReport.create({
      data: {
        viewingId,
        reporterUserId: userId,
        reason: dto.reason,
        details: dto.details?.trim() || null,
        status: PropertyViewingReportStatus.OPEN,
      },
    });

    return {
      id: report.id,
      viewingId: report.viewingId,
      reason: report.reason,
      status: report.status,
      createdAt: report.createdAt.toISOString(),
    };
  }

  // ---------------------------------------------------------------------------
  // 12. Business Rule Hook: Auto-cancel Active Viewings when Property Unavailable
  // ---------------------------------------------------------------------------

  async cancelActiveViewingsForProperty(
    propertyId: string,
    reason = 'PROPERTY_UNAVAILABLE',
  ): Promise<number> {
    const activeViewings = await this.prisma.propertyViewing.findMany({
      where: {
        propertyId,
        status: { in: [PropertyViewingStatus.SCHEDULED, PropertyViewingStatus.LIVE] },
      },
      include: {
        bookings: {
          where: { status: PropertyViewingBookingStatus.CONFIRMED },
          select: { userId: true },
        },
      },
    });

    if (activeViewings.length === 0) {
      return 0;
    }

    await this.prisma.$transaction(async (tx) => {
      const now = new Date();
      await tx.propertyViewing.updateMany({
        where: {
          id: { in: activeViewings.map((v) => v.id) },
        },
        data: {
          status: PropertyViewingStatus.CANCELLED,
          cancellationReason: reason,
          cancelledAt: now,
        },
      });

      for (const viewing of activeViewings) {
        await this.enqueueNotification(
          tx,
          viewing.sellerId,
          'VIEWING_CANCELLED',
          'تم إلغاء المعاينة تلقائياً',
          `تم إلغاء معاينة "${viewing.title}" لأن العقار المرتبط لم يعد متاحاً للنشر.`,
          {
            viewingId: viewing.id,
            propertyId: viewing.propertyId,
            targetRoute: `/real-estate/live-viewings/${viewing.id}`,
          },
        );

        for (const booking of viewing.bookings) {
          await this.enqueueNotification(
            tx,
            booking.userId,
            'VIEWING_CANCELLED',
            'تم إلغاء المعاينة',
            `تم إلغاء معاينة "${viewing.title}" لأن العقار المرتبط لم يعد متاحاً.`,
            {
              viewingId: viewing.id,
              propertyId: viewing.propertyId,
              targetRoute: `/real-estate/live-viewings/${viewing.id}`,
            },
          );
        }
      }
    });

    this.logger.log(
      `Auto-cancelled ${activeViewings.length} active viewing(s) for unavailable propertyId=${propertyId}`,
    );

    return activeViewings.length;
  }

  // ---------------------------------------------------------------------------
  // 13. Scheduled Worker: Upcoming Viewing Reminders (60 min window)
  // ---------------------------------------------------------------------------

  async processUpcomingViewingReminders(): Promise<number> {
    const now = new Date();
    const horizon = new Date(now.getTime() + 60 * 60 * 1000);

    const dueViewings = await this.prisma.propertyViewing.findMany({
      where: {
        status: PropertyViewingStatus.SCHEDULED,
        reminderSentAt: null,
        startsAt: { gte: now, lte: horizon },
      },
      include: {
        bookings: {
          where: { status: PropertyViewingBookingStatus.CONFIRMED },
          select: { userId: true },
        },
      },
      take: 50,
    });

    if (dueViewings.length === 0) {
      return 0;
    }

    let remindedCount = 0;

    for (const viewing of dueViewings) {
      await this.prisma.$transaction(async (tx) => {
        const updated = await tx.propertyViewing.updateMany({
          where: { id: viewing.id, reminderSentAt: null },
          data: { reminderSentAt: new Date() },
        });
        if (updated.count === 0) return;

        await this.enqueueNotification(
          tx,
          viewing.sellerId,
          'VIEWING_REMINDER',
          'تذكير بموعد المعاينة',
          `تبدأ معاينة "${viewing.title}" خلال أقل من ساعة (الساعة ${viewing.startTime}).`,
          {
            viewingId: viewing.id,
            propertyId: viewing.propertyId,
            targetRoute: `/real-estate/live-viewings/${viewing.id}`,
          },
        );

        for (const booking of viewing.bookings) {
          await this.enqueueNotification(
            tx,
            booking.userId,
            'VIEWING_REMINDER',
            'تذكير بموعد المعاينة',
            `تبدأ معاينتك المحجوزة "${viewing.title}" قريباً الساعة ${viewing.startTime}.`,
            {
              viewingId: viewing.id,
              propertyId: viewing.propertyId,
              targetRoute: `/real-estate/live-viewings/${viewing.id}`,
            },
          );
        }

        remindedCount += 1;
      });
    }

    if (remindedCount > 0) {
      this.logger.log(`Dispatched reminders for ${remindedCount} upcoming viewing(s).`);
    }

    return remindedCount;
  }
}
