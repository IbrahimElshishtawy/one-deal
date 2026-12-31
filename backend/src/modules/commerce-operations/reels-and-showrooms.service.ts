import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  IsIn,
  IsOptional,
  IsString,
  IsUrl,
  IsUUID,
  MaxLength,
  MinLength,
} from 'class-validator';
import { PrismaService } from '../../core/database/prisma.service';

export class CreateReelDto {
  @IsUUID()
  businessId!: string;

  @IsOptional()
  @IsString()
  @MaxLength(30)
  reelType?: string;

  @IsString()
  @MinLength(2)
  @MaxLength(200)
  title!: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  description?: string;

  @IsUrl({ protocols: ['https'], require_protocol: true })
  @MaxLength(600)
  videoUrl!: string;

  @IsOptional()
  @IsUrl({ protocols: ['https'], require_protocol: true })
  @MaxLength(600)
  coverImageUrl?: string;

  @IsOptional()
  @IsUUID()
  linkedListingId?: string;

  @IsOptional()
  @IsUUID()
  linkedBundleId?: string;

  @IsOptional()
  @IsUUID()
  linkedBranchId?: string;
}

export class ModerateReelDto {
  @IsIn(['approve', 'reject', 'suspend'])
  action!: 'approve' | 'reject' | 'suspend';

  @IsOptional()
  @IsString()
  @MaxLength(1000)
  reason?: string;
}

export class BookShowroomAppointmentDto {
  @IsUUID()
  businessId!: string;

  @IsUUID()
  branchId!: string;

  @IsString()
  scheduledAt!: string;

  @IsOptional()
  @IsString()
  @MaxLength(1000)
  notes?: string;
}

@Injectable()
export class ReelsAndShowroomsService {
  constructor(private readonly prisma: PrismaService) {}

  async listPublishedReels(
    query: { businessId?: string; limit?: number } = {},
  ) {
    const limit = Math.min(Math.max(query.limit ?? 20, 1), 50);
    const reels = await this.prisma.productReel.findMany({
      where: {
        status: 'PUBLISHED',
        deletedAt: null,
        ...(query.businessId ? { businessId: query.businessId } : {}),
      },
      orderBy: { createdAt: 'desc' },
      take: limit,
    });

    // Resolve live linked product availability (never duplicate price in Reel!)
    const listingIds = reels
      .map((r) => r.linkedListingId)
      .filter((id): id is string => Boolean(id));
    const listings = listingIds.length
      ? await this.prisma.listing.findMany({
          where: { id: { in: listingIds } },
          select: {
            id: true,
            title: true,
            price: true,
            currency: true,
            publicationStatus: true,
            availabilityStatus: true,
            deletedAt: true,
          },
        })
      : [];
    const listingMap = new Map(listings.map((l) => [l.id, l]));

    return reels.map((reel) => {
      const linked = reel.linkedListingId
        ? listingMap.get(reel.linkedListingId)
        : null;
      const linkedItemAvailable =
        linked != null &&
        linked.deletedAt === null &&
        linked.publicationStatus === 'published' &&
        linked.availabilityStatus === 'available';

      return {
        ...reel,
        linkedProduct: linked
          ? {
              id: linked.id,
              title: linked.title,
              price: Number(linked.price),
              currency: linked.currency,
              isAvailable: linkedItemAvailable,
            }
          : null,
        linkedItemAvailable: reel.linkedListingId ? linkedItemAvailable : true,
      };
    });
  }

  async createSellerReel(userId: string, dto: CreateReelDto) {
    if (!dto.title?.trim()) {
      throw new BadRequestException('Reel title is required');
    }
    if (!dto.videoUrl?.startsWith('https://')) {
      throw new BadRequestException('videoUrl must be a valid HTTPS URL');
    }

    const business = await this.prisma.sellerBusinessProfile.findUnique({
      where: { id: dto.businessId },
      include: {
        account: { select: { id: true, ownerUserId: true, isActive: true } },
      },
    });
    if (!business || !business.account.isActive) {
      throw new NotFoundException('Business profile not found');
    }
    if (business.account.ownerUserId !== userId) {
      throw new ForbiddenException(
        'You do not have permission to publish reels for this business',
      );
    }

    if (dto.linkedListingId) {
      const listing = await this.prisma.listing.findFirst({
        where: {
          id: dto.linkedListingId,
          accountId: business.accountId,
          deletedAt: null,
        },
        select: { id: true },
      });
      if (!listing) {
        throw new NotFoundException(
          'Linked product not found for this business',
        );
      }
    }

    return this.prisma.productReel.create({
      data: {
        businessId: business.id,
        reelType: dto.reelType ?? 'PRODUCT_SHOWCASE',
        title: dto.title.trim(),
        description: dto.description?.trim() || null,
        videoUrl: dto.videoUrl.trim(),
        coverImageUrl: dto.coverImageUrl?.trim() || null,
        linkedListingId: dto.linkedListingId ?? null,
        linkedBundleId: dto.linkedBundleId ?? null,
        linkedBranchId: dto.linkedBranchId ?? null,
        status: 'PENDING_REVIEW',
      },
    });
  }

  async adminModerateReel(
    staffId: string,
    reelId: string,
    dto: ModerateReelDto,
    requestId?: string,
  ) {
    if (!['approve', 'reject', 'suspend'].includes(dto.action)) {
      throw new BadRequestException('Invalid reel moderation action');
    }
    if (
      (dto.action === 'reject' || dto.action === 'suspend') &&
      !dto.reason?.trim()
    ) {
      throw new BadRequestException('Reason is required for reject/suspend');
    }

    const reel = await this.prisma.productReel.findFirst({
      where: { id: reelId, deletedAt: null },
    });
    if (!reel) throw new NotFoundException('Reel not found');

    const nextStatus =
      dto.action === 'approve'
        ? 'PUBLISHED'
        : dto.action === 'reject'
          ? 'REJECTED'
          : 'SUSPENDED';

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.productReel.update({
        where: { id: reel.id },
        data: {
          status: nextStatus,
          rejectionReason: dto.action === 'approve' ? null : dto.reason!.trim(),
        },
      });

      await tx.auditLog.create({
        data: {
          actorId: staffId,
          actorType: 'staff',
          action: 'HOME_LIVING_REEL_MODERATED',
          targetEntity: 'product_reel',
          targetId: reel.id,
          requestId: requestId ?? null,
          oldStatus: reel.status,
          newStatus: nextStatus,
          diffPayload: {
            action: dto.action,
            reason: dto.reason?.trim() || null,
          },
        },
      });

      return updated;
    });
  }

  async bookShowroomAppointment(
    buyerUserId: string,
    dto: BookShowroomAppointmentDto,
  ) {
    const scheduledDate = new Date(dto.scheduledAt);
    if (Number.isNaN(scheduledDate.getTime()) || scheduledDate <= new Date()) {
      throw new BadRequestException('scheduledAt must be a valid future date');
    }

    const business = await this.prisma.sellerBusinessProfile.findUnique({
      where: { id: dto.businessId },
      select: { id: true, accountId: true },
    });
    if (!business) throw new NotFoundException('Business not found');

    const branch = await this.prisma.branch.findFirst({
      where: { id: dto.branchId, accountId: business.accountId },
      select: { id: true },
    });
    if (!branch) {
      throw new NotFoundException(
        'Showroom branch not found for this business',
      );
    }

    return this.prisma.showroomAppointment.create({
      data: {
        buyerUserId,
        businessId: business.id,
        branchId: branch.id,
        scheduledAt: scheduledDate,
        notes: dto.notes?.trim() || null,
        status: 'REQUESTED',
      },
    });
  }

  async listMyAppointments(buyerUserId: string) {
    return this.prisma.showroomAppointment.findMany({
      where: { buyerUserId },
      orderBy: { scheduledAt: 'desc' },
      take: 50,
    });
  }

  async cancelMyAppointment(
    buyerUserId: string,
    appointmentId: string,
    reason?: string,
  ) {
    const appointment = await this.prisma.showroomAppointment.findUnique({
      where: { id: appointmentId },
    });
    if (!appointment) throw new NotFoundException('Appointment not found');
    if (appointment.buyerUserId !== buyerUserId) {
      throw new ForbiddenException(
        'You do not have permission to cancel this appointment',
      );
    }

    return this.prisma.showroomAppointment.update({
      where: { id: appointment.id },
      data: {
        status: 'CANCELLED',
        cancelReason: reason?.trim() || 'Cancelled by buyer',
      },
    });
  }
}
