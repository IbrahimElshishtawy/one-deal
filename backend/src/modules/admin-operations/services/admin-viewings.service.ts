import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma } from '@prisma/client';
import { PrismaService } from '../../../core/database/prisma.service';
import {
  PropertyViewingBookingStatus,
  PropertyViewingReportStatus,
  PropertyViewingStatus,
} from '../../viewings/viewings.enums';

export interface AdminViewingsQuery {
  page?: number;
  limit?: number;
  q?: string;
  status?: string;
  viewingType?: string;
}

export interface AdminViewingReportsQuery {
  page?: number;
  limit?: number;
  status?: string;
}

@Injectable()
export class AdminViewingsService {
  constructor(private readonly prisma: PrismaService) {}

  async getStats() {
    const now = new Date();
    const [
      totalViewings,
      upcomingViewings,
      liveViewings,
      completedViewings,
      cancelledViewings,
      suspendedViewings,
      totalConfirmedBookings,
      totalBookings,
      openReports,
      capacityAgg,
    ] = await Promise.all([
      this.prisma.propertyViewing.count(),
      this.prisma.propertyViewing.count({
        where: {
          status: PropertyViewingStatus.SCHEDULED,
          endsAt: { gt: now },
        },
      }),
      this.prisma.propertyViewing.count({
        where: { status: PropertyViewingStatus.LIVE },
      }),
      this.prisma.propertyViewing.count({
        where: { status: PropertyViewingStatus.COMPLETED },
      }),
      this.prisma.propertyViewing.count({
        where: { status: PropertyViewingStatus.CANCELLED },
      }),
      this.prisma.propertyViewing.count({
        where: { status: PropertyViewingStatus.SUSPENDED },
      }),
      this.prisma.propertyViewingBooking.count({
        where: { status: PropertyViewingBookingStatus.CONFIRMED },
      }),
      this.prisma.propertyViewingBooking.count(),
      this.prisma.propertyViewingReport.count({
        where: { status: PropertyViewingReportStatus.OPEN },
      }),
      this.prisma.propertyViewing.aggregate({
        _sum: { capacity: true, availableSlots: true },
      }),
    ]);

    const totalCapacity = capacityAgg._sum.capacity ?? 0;
    const totalAvailable = capacityAgg._sum.availableSlots ?? 0;
    const occupancyRate =
      totalCapacity > 0
        ? Math.round(((totalCapacity - totalAvailable) / totalCapacity) * 100)
        : 0;

    return {
      totalViewings,
      upcomingViewings,
      liveViewings,
      completedViewings,
      cancelledViewings,
      suspendedViewings,
      totalConfirmedBookings,
      totalBookings,
      openReports,
      occupancyRate,
    };
  }

  async listViewings(query: AdminViewingsQuery) {
    const page = Math.max(1, Number(query.page) || 1);
    const limit = Math.min(50, Math.max(1, Number(query.limit) || 20));
    const skip = (page - 1) * limit;

    const where: Prisma.PropertyViewingWhereInput = {};
    if (query.status) where.status = query.status;
    if (query.viewingType) where.viewingType = query.viewingType;
    if (query.q && query.q.trim()) {
      const term = query.q.trim();
      where.OR = [
        { title: { contains: term, mode: 'insensitive' } },
        { location: { contains: term, mode: 'insensitive' } },
        { property: { title: { contains: term, mode: 'insensitive' } } },
        { seller: { fullName: { contains: term, mode: 'insensitive' } } },
        {
          sellerAccount: {
            displayName: { contains: term, mode: 'insensitive' },
          },
        },
      ];
    }

    const [total, items] = await Promise.all([
      this.prisma.propertyViewing.count({ where }),
      this.prisma.propertyViewing.findMany({
        where,
        orderBy: [{ createdAt: 'desc' }],
        skip,
        take: limit,
        include: {
          property: {
            select: {
              id: true,
              title: true,
              price: true,
              currency: true,
              publicationStatus: true,
              availabilityStatus: true,
              cityName: true,
              governorateName: true,
            },
          },
          seller: {
            select: { id: true, fullName: true, phone: true },
          },
          sellerAccount: {
            select: {
              id: true,
              displayName: true,
              verificationStatus: true,
            },
          },
          _count: {
            select: {
              bookings: {
                where: { status: PropertyViewingBookingStatus.CONFIRMED },
              },
              reports: {
                where: { status: PropertyViewingReportStatus.OPEN },
              },
            },
          },
        },
      }),
    ]);

    return {
      items: items.map((v) => ({
        id: v.id,
        propertyId: v.propertyId,
        title: v.title,
        viewingType: v.viewingType,
        scheduledDate: v.scheduledDate.toISOString().slice(0, 10),
        startTime: v.startTime,
        endTime: v.endTime,
        startsAt: v.startsAt.toISOString(),
        endsAt: v.endsAt.toISOString(),
        location: v.location,
        capacity: v.capacity,
        availableSlots: v.availableSlots,
        bookedCount: v._count.bookings,
        openReportsCount: v._count.reports,
        status: v.status,
        suspensionReason: v.suspensionReason,
        cancellationReason: v.cancellationReason,
        createdAt: v.createdAt.toISOString(),
        property: {
          id: v.property.id,
          title: v.property.title,
          price: Number(v.property.price),
          currency: v.property.currency,
          publicationStatus: v.property.publicationStatus,
          availabilityStatus: v.property.availabilityStatus,
          cityName: v.property.cityName,
          governorateName: v.property.governorateName,
        },
        seller: {
          id: v.seller.id,
          fullName: v.seller.fullName,
          phone: v.seller.phone,
          accountName: v.sellerAccount.displayName,
          verificationStatus: v.sellerAccount.verificationStatus,
        },
      })),
      pagination: {
        total,
        page,
        limit,
        totalPages: Math.max(1, Math.ceil(total / limit)),
      },
    };
  }

  async getViewingDetail(id: string) {
    const viewing = await this.prisma.propertyViewing.findUnique({
      where: { id },
      include: {
        property: {
          select: {
            id: true,
            title: true,
            price: true,
            currency: true,
            publicationStatus: true,
            availabilityStatus: true,
            fullAddress: true,
            cityName: true,
            governorateName: true,
          },
        },
        seller: {
          select: { id: true, fullName: true, phone: true, email: true },
        },
        sellerAccount: {
          select: { id: true, displayName: true, verificationStatus: true },
        },
        bookings: {
          orderBy: { bookedAt: 'desc' },
          include: {
            user: {
              select: { id: true, fullName: true, phone: true, email: true },
            },
          },
        },
        reports: {
          orderBy: { createdAt: 'desc' },
          include: {
            reporter: {
              select: { id: true, fullName: true, phone: true },
            },
          },
        },
      },
    });

    if (!viewing) {
      throw new NotFoundException('Property viewing not found');
    }

    return {
      id: viewing.id,
      propertyId: viewing.propertyId,
      title: viewing.title,
      description: viewing.description,
      viewingType: viewing.viewingType,
      scheduledDate: viewing.scheduledDate.toISOString().slice(0, 10),
      startTime: viewing.startTime,
      endTime: viewing.endTime,
      startsAt: viewing.startsAt.toISOString(),
      endsAt: viewing.endsAt.toISOString(),
      location: viewing.location,
      meetingUrl: viewing.meetingUrl,
      meetingInstructions: viewing.meetingInstructions,
      capacity: viewing.capacity,
      availableSlots: viewing.availableSlots,
      status: viewing.status,
      cancellationReason: viewing.cancellationReason,
      suspensionReason: viewing.suspensionReason,
      createdAt: viewing.createdAt.toISOString(),
      property: {
        ...viewing.property,
        price: Number(viewing.property.price),
      },
      seller: {
        ...viewing.seller,
        accountId: viewing.sellerAccount.id,
        accountName: viewing.sellerAccount.displayName,
        verificationStatus: viewing.sellerAccount.verificationStatus,
      },
      bookings: viewing.bookings.map((b) => ({
        id: b.id,
        status: b.status,
        notes: b.notes,
        bookedAt: b.bookedAt.toISOString(),
        cancelledAt: b.cancelledAt?.toISOString() ?? null,
        buyer: b.user,
      })),
      reports: viewing.reports.map((r) => ({
        id: r.id,
        reason: r.reason,
        details: r.details,
        status: r.status,
        resolutionNotes: r.resolutionNotes,
        createdAt: r.createdAt.toISOString(),
        resolvedAt: r.resolvedAt?.toISOString() ?? null,
        reporter: r.reporter,
      })),
    };
  }

  async suspendViewing(id: string, staffId: string, reason: string) {
    if (!reason || reason.trim().length < 3) {
      throw new BadRequestException('Suspension reason is required');
    }

    const viewing = await this.prisma.propertyViewing.findUnique({
      where: { id },
      include: {
        bookings: {
          where: { status: PropertyViewingBookingStatus.CONFIRMED },
          select: { userId: true },
        },
      },
    });

    if (!viewing) {
      throw new NotFoundException('Property viewing not found');
    }

    const cleanReason = reason.trim();

    await this.prisma.$transaction(async (tx) => {
      await tx.propertyViewing.update({
        where: { id },
        data: {
          status: PropertyViewingStatus.SUSPENDED,
          suspendedByStaffId: staffId,
          suspensionReason: cleanReason,
        },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'staff',
          actorId: staffId,
          action: 'VIEWING_SUSPENDED',
          targetEntity: 'PropertyViewing',
          targetId: id,
          diffPayload: {
            previousStatus: viewing.status,
            newStatus: PropertyViewingStatus.SUSPENDED,
            reason: cleanReason,
          },
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'PropertyViewing',
          aggregateId: id,
          eventType: 'PUSH_NOTIFICATION',
          payload: {
            targetUserId: viewing.sellerId,
            title: 'تم إيقاف المعاينة من قِبل الإدارة',
            body: `تم إيقاف معاينة "${viewing.title}". السبب: ${cleanReason}`,
            dataPayload: {
              type: 'VIEWING_SUSPENDED',
              viewingId: id,
              propertyId: viewing.propertyId,
            },
          },
          status: 'PENDING',
        },
      });

      for (const booking of viewing.bookings) {
        await tx.outboxEvent.create({
          data: {
            aggregateType: 'PropertyViewing',
            aggregateId: id,
            eventType: 'PUSH_NOTIFICATION',
            payload: {
              targetUserId: booking.userId,
              title: 'تم إيقاف المعاينة',
              body: `تم إيقاف معاينة "${viewing.title}" بواسطة إدارة المنصة.`,
              dataPayload: {
                type: 'VIEWING_CANCELLED',
                viewingId: id,
                propertyId: viewing.propertyId,
              },
            },
            status: 'PENDING',
          },
        });
      }
    });

    return { id, status: PropertyViewingStatus.SUSPENDED, reason: cleanReason };
  }

  async listReports(query: AdminViewingReportsQuery) {
    const page = Math.max(1, Number(query.page) || 1);
    const limit = Math.min(50, Math.max(1, Number(query.limit) || 20));
    const skip = (page - 1) * limit;

    const where: Prisma.PropertyViewingReportWhereInput = {};
    if (query.status) where.status = query.status;

    const [total, items] = await Promise.all([
      this.prisma.propertyViewingReport.count({ where }),
      this.prisma.propertyViewingReport.findMany({
        where,
        orderBy: [{ status: 'desc' }, { createdAt: 'desc' }],
        skip,
        take: limit,
        include: {
          reporter: { select: { id: true, fullName: true, phone: true } },
          viewing: {
            select: {
              id: true,
              title: true,
              status: true,
              propertyId: true,
              property: { select: { id: true, title: true } },
            },
          },
        },
      }),
    ]);

    return {
      items: items.map((r) => ({
        id: r.id,
        viewingId: r.viewingId,
        reason: r.reason,
        details: r.details,
        status: r.status,
        resolutionNotes: r.resolutionNotes,
        createdAt: r.createdAt.toISOString(),
        resolvedAt: r.resolvedAt?.toISOString() ?? null,
        reporter: r.reporter,
        viewing: {
          id: r.viewing.id,
          title: r.viewing.title,
          status: r.viewing.status,
          propertyId: r.viewing.propertyId,
          propertyTitle: r.viewing.property.title,
        },
      })),
      pagination: {
        total,
        page,
        limit,
        totalPages: Math.max(1, Math.ceil(total / limit)),
      },
    };
  }

  async resolveReport(
    reportId: string,
    staffId: string,
    decision: 'RESOLVED' | 'DISMISSED',
    resolutionNotes?: string,
    suspendViewing = false,
  ) {
    const report = await this.prisma.propertyViewingReport.findUnique({
      where: { id: reportId },
    });
    if (!report) {
      throw new NotFoundException('Viewing report not found');
    }

    const updated = await this.prisma.propertyViewingReport.update({
      where: { id: reportId },
      data: {
        status: decision,
        resolutionNotes: resolutionNotes?.trim() || null,
        resolvedByStaffId: staffId,
        resolvedAt: new Date(),
      },
    });

    await this.prisma.auditLog.create({
      data: {
        actorType: 'staff',
        actorId: staffId,
        action: 'VIEWING_REPORT_RESOLVED',
        targetEntity: 'PropertyViewingReport',
        targetId: reportId,
        diffPayload: {
          decision,
          suspendViewing,
          resolutionNotes: resolutionNotes?.trim() || null,
        },
      },
    });

    if (suspendViewing && decision === 'RESOLVED') {
      await this.suspendViewing(
        report.viewingId,
        staffId,
        resolutionNotes?.trim() || `Suspended following report (${report.reason})`,
      );
    }

    return {
      id: updated.id,
      status: updated.status,
      resolutionNotes: updated.resolutionNotes,
      resolvedAt: updated.resolvedAt?.toISOString() ?? null,
    };
  }
}
