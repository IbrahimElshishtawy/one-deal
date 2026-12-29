import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { createHmac, randomBytes } from 'crypto';
import {
  CarInquiryStatus,
  VehicleAppointmentStatus,
  VehicleInspectionStatus,
} from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { AutomotiveActivityService } from './automotive-activity.service';

@Injectable()
export class AutomotivePurchaseService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly activityService: AutomotiveActivityService,
  ) {}

  private genRef(prefix: string): string {
    return `${prefix}-${Date.now().toString(36).toUpperCase()}-${randomBytes(2).toString('hex').toUpperCase()}`;
  }

  private async notifyUser(userId: string, type: string, title: string, body: string, payload?: Record<string, any>) {
    try {
      await this.prisma.notification.create({
        data: {
          userId,
          type,
          sectionSlug: 'cars-maintenance',
          title,
          body,
          payload: payload ?? {},
        },
      });
    } catch {
      // Non-blocking notification persistence
    }
  }

  // ── Page 5: Car Inquiries ─────────────────────────────────────────────────

  async listInquiries(userId: string, query: { status?: CarInquiryStatus; page?: number; limit?: number }) {
    const page = Math.max(1, Number(query.page) || 1);
    const limit = Math.min(50, Math.max(1, Number(query.limit) || 20));
    const skip = (page - 1) * limit;

    const where = {
      buyerUserId: userId,
      ...(query.status ? { status: query.status } : {}),
    };

    const [items, total] = await Promise.all([
      this.prisma.carInquiry.findMany({
        where,
        orderBy: { updatedAt: 'desc' },
        skip,
        take: limit,
      }),
      this.prisma.carInquiry.count({ where }),
    ]);

    return {
      items: items.map((i) => ({ ...i, offeredPrice: i.offeredPrice ? Number(i.offeredPrice) : null })),
      total,
      page,
      limit,
    };
  }

  async createInquiry(
    userId: string,
    dto: {
      listingId: string;
      subject: string;
      question: string;
      offeredPrice?: number;
      idempotencyKey?: string;
    },
  ) {
    if (dto.idempotencyKey) {
      const existing = await this.prisma.carInquiry.findUnique({
        where: { idempotencyKey: dto.idempotencyKey },
      });
      if (existing) {
        return { ...existing, offeredPrice: existing.offeredPrice ? Number(existing.offeredPrice) : null };
      }
    }

    const listing = await this.prisma.listing.findUnique({ where: { id: dto.listingId } });
    if (!listing) throw new NotFoundException('Car listing not found');
    if (listing.accountId === userId) {
      throw new BadRequestException('Cannot create an inquiry on your own listing');
    }

    // Reuse or create Unified Chat Conversation
    let conversation = await this.prisma.conversation.findFirst({
      where: {
        listingId: listing.id,
        buyerUserId: userId,
        sellerAccountId: listing.accountId,
      },
    });
    if (!conversation) {
      conversation = await this.prisma.conversation.create({
        data: {
          listingId: listing.id,
          buyerUserId: userId,
          sellerAccountId: listing.accountId,
          contextType: 'AUTOMOTIVE_INQUIRY',
        },
      });
    }

    const inquiry = await this.prisma.carInquiry.create({
      data: {
        reference: this.genRef('INQ'),
        idempotencyKey: dto.idempotencyKey ?? null,
        listingId: listing.id,
        buyerUserId: userId,
        sellerUserId: listing.accountId,
        conversationId: conversation.id,
        status: CarInquiryStatus.NEW,
        subject: dto.subject.trim(),
        question: dto.question.trim(),
        offeredPrice: dto.offeredPrice ?? null,
        currency: listing.currency || 'EGP',
      },
    });

    await this.notifyUser(
      listing.accountId,
      'AUTOMOTIVE_INQUIRY_CREATED',
      'استفسار جديد على سيارة',
      `لديك استفسار جديد بخصوص: ${listing.title}`,
      { inquiryId: inquiry.id, listingId: listing.id, conversationId: conversation.id },
    );

    return { ...inquiry, offeredPrice: inquiry.offeredPrice ? Number(inquiry.offeredPrice) : null };
  }

  async getInquiry(userId: string, id: string) {
    const inquiry = await this.prisma.carInquiry.findUnique({ where: { id } });
    if (!inquiry) throw new NotFoundException('Inquiry not found');
    if (inquiry.buyerUserId !== userId && inquiry.sellerUserId !== userId) {
      throw new ForbiddenException('Not authorized to access this inquiry');
    }
    return { ...inquiry, offeredPrice: inquiry.offeredPrice ? Number(inquiry.offeredPrice) : null };
  }

  async updateInquiryStatus(
    userId: string,
    id: string,
    dto: { status: CarInquiryStatus; replySummary?: string; offeredPrice?: number; cancellationReason?: string },
  ) {
    const inquiry = await this.prisma.carInquiry.findUnique({ where: { id } });
    if (!inquiry) throw new NotFoundException('Inquiry not found');
    if (inquiry.buyerUserId !== userId && inquiry.sellerUserId !== userId) {
      throw new ForbiddenException('Not authorized to update this inquiry');
    }
    if (inquiry.status === CarInquiryStatus.CONVERTED || inquiry.status === CarInquiryStatus.CANCELLED) {
      throw new BadRequestException(`Cannot transition inquiry from ${inquiry.status}`);
    }

    const updated = await this.prisma.carInquiry.update({
      where: { id },
      data: {
        status: dto.status,
        lastReplySummary: dto.replySummary ?? inquiry.lastReplySummary,
        lastRepliedAt: dto.replySummary ? new Date() : inquiry.lastRepliedAt,
        offeredPrice: dto.offeredPrice ?? inquiry.offeredPrice,
        cancellationReason: dto.cancellationReason ?? inquiry.cancellationReason,
      },
    });

    const recipientId = userId === inquiry.buyerUserId ? inquiry.sellerUserId : inquiry.buyerUserId;
    await this.notifyUser(
      recipientId,
      'AUTOMOTIVE_INQUIRY_UPDATED',
      'تحديث على استفسار السيارة',
      `تم تحديث حالة الاستفسار ${inquiry.reference} إلى ${dto.status}`,
      { inquiryId: inquiry.id, status: dto.status },
    );

    return { ...updated, offeredPrice: updated.offeredPrice ? Number(updated.offeredPrice) : null };
  }

  async convertInquiryToTransaction(userId: string, id: string) {
    const inquiry = await this.prisma.carInquiry.findUnique({ where: { id } });
    if (!inquiry) throw new NotFoundException('Inquiry not found');
    if (inquiry.buyerUserId !== userId) {
      throw new ForbiddenException('Only the buyer can convert this inquiry');
    }
    if (inquiry.buyerRequestId) {
      return {
        alreadyConverted: true,
        inquiryId: inquiry.id,
        buyerRequestId: inquiry.buyerRequestId,
      };
    }
    if (inquiry.status === CarInquiryStatus.CANCELLED || inquiry.status === CarInquiryStatus.CLOSED) {
      throw new BadRequestException('Cannot convert a closed or cancelled inquiry');
    }

    // Atomic transaction to prevent double-conversion race conditions
    return this.prisma.$transaction(async (tx) => {
      const fresh = await tx.carInquiry.findUnique({ where: { id } });
      if (!fresh) throw new NotFoundException('Inquiry not found');
      if (fresh.buyerRequestId) {
        return {
          alreadyConverted: true,
          inquiryId: fresh.id,
          buyerRequestId: fresh.buyerRequestId,
        };
      }
      const listing = await tx.listing.findUnique({ where: { id: fresh.listingId } });
      if (!listing) throw new NotFoundException('Listing not found');

      const buyerRequest = await tx.buyerRequest.create({
        data: {
          buyerId: userId,
          sellerId: fresh.sellerUserId,
          listingId: fresh.listingId,
          title: fresh.subject,
          notes: fresh.question,
          targetPrice: fresh.offeredPrice ?? listing.price ?? 0,
          currency: fresh.currency || 'EGP',
        } as any,
      });

      await tx.carInquiry.update({
        where: { id: fresh.id },
        data: {
          status: CarInquiryStatus.CONVERTED,
          buyerRequestId: buyerRequest.id,
        },
      });

      return {
        alreadyConverted: false,
        inquiryId: fresh.id,
        buyerRequestId: buyerRequest.id,
      };
    });
  }

  // ── Page 6: Vehicle Inspection Reports ────────────────────────────────────

  async listInspections(userId: string, query: { status?: VehicleInspectionStatus; page?: number; limit?: number }) {
    const page = Math.max(1, Number(query.page) || 1);
    const limit = Math.min(50, Math.max(1, Number(query.limit) || 20));
    const skip = (page - 1) * limit;

    const where = {
      requesterUserId: userId,
      ...(query.status ? { status: query.status } : {}),
    };

    const [items, total] = await Promise.all([
      this.prisma.vehicleInspectionRequest.findMany({
        where,
        include: { report: true, vehicle: { select: { id: true, make: true, model: true, year: true } } },
        orderBy: { createdAt: 'desc' },
        skip,
        take: limit,
      }),
      this.prisma.vehicleInspectionRequest.count({ where }),
    ]);

    return {
      items: items.map((r) => ({
        ...r,
        report: r.report
          ? {
              ...r.report,
              estimatedRepairCost: r.report.estimatedRepairCost ? Number(r.report.estimatedRepairCost) : null,
            }
          : null,
      })),
      total,
      page,
      limit,
    };
  }

  async createInspectionRequest(
    userId: string,
    dto: {
      listingId?: string;
      vehicleId?: string;
      centerAccountId?: string;
      centerName?: string;
      inspectionType?: string;
      scheduledAt?: string;
      locationAddress?: string;
      notes?: string;
      idempotencyKey?: string;
    },
  ) {
    if (!dto.listingId && !dto.vehicleId) {
      throw new BadRequestException('Either listingId or vehicleId is required');
    }
    if (dto.idempotencyKey) {
      const existing = await this.prisma.vehicleInspectionRequest.findUnique({
        where: { idempotencyKey: dto.idempotencyKey },
        include: { report: true },
      });
      if (existing) return existing;
    }

    if (dto.vehicleId) {
      const veh = await this.prisma.garageVehicle.findFirst({
        where: { id: dto.vehicleId, ownerUserId: userId },
      });
      if (!veh) throw new ForbiddenException('Vehicle not found or not owned by user');
    }

    return this.prisma.vehicleInspectionRequest.create({
      data: {
        reference: this.genRef('INSP'),
        idempotencyKey: dto.idempotencyKey ?? null,
        requesterUserId: userId,
        listingId: dto.listingId ?? null,
        vehicleId: dto.vehicleId ?? null,
        centerAccountId: dto.centerAccountId ?? null,
        centerName: dto.centerName ?? null,
        inspectionType: dto.inspectionType ?? 'COMPREHENSIVE',
        status: dto.scheduledAt ? VehicleInspectionStatus.SCHEDULED : VehicleInspectionStatus.PENDING,
        scheduledAt: dto.scheduledAt ? new Date(dto.scheduledAt) : null,
        locationAddress: dto.locationAddress ?? null,
        notes: dto.notes ?? null,
      },
    });
  }

  async getInspection(userId: string, id: string) {
    const req = await this.prisma.vehicleInspectionRequest.findUnique({
      where: { id },
      include: { report: true, vehicle: true },
    });
    if (!req) throw new NotFoundException('Inspection request not found');
    if (req.requesterUserId !== userId && req.centerAccountId !== userId) {
      throw new ForbiddenException('Not authorized to view this inspection');
    }
    return {
      ...req,
      report: req.report
        ? {
            ...req.report,
            estimatedRepairCost: req.report.estimatedRepairCost ? Number(req.report.estimatedRepairCost) : null,
          }
        : null,
    };
  }

  async cancelInspection(userId: string, id: string, reason?: string) {
    const req = await this.prisma.vehicleInspectionRequest.findUnique({ where: { id } });
    if (!req) throw new NotFoundException('Inspection request not found');
    if (req.requesterUserId !== userId) throw new ForbiddenException('Not authorized');
    if (req.status === VehicleInspectionStatus.COMPLETED) {
      throw new BadRequestException('Cannot cancel a completed inspection');
    }
    return this.prisma.vehicleInspectionRequest.update({
      where: { id },
      data: {
        status: VehicleInspectionStatus.CANCELLED,
        cancellationReason: reason ?? null,
      },
    });
  }

  // ── Page 7: Vehicle Viewing Appointments ──────────────────────────────────

  async listAppointments(userId: string, query: { status?: VehicleAppointmentStatus; page?: number; limit?: number }) {
    const page = Math.max(1, Number(query.page) || 1);
    const limit = Math.min(50, Math.max(1, Number(query.limit) || 20));
    const skip = (page - 1) * limit;

    const where = {
      buyerUserId: userId,
      ...(query.status ? { status: query.status } : {}),
    };

    const [items, total] = await Promise.all([
      this.prisma.vehicleViewingAppointment.findMany({
        where,
        orderBy: { scheduledAt: 'desc' },
        skip,
        take: limit,
      }),
      this.prisma.vehicleViewingAppointment.count({ where }),
    ]);

    return { items, total, page, limit };
  }

  async createAppointment(
    userId: string,
    dto: {
      listingId: string;
      scheduledAt: string;
      locationAddress?: string;
      latitude?: number;
      longitude?: number;
      buyerNotes?: string;
      idempotencyKey?: string;
    },
  ) {
    if (dto.idempotencyKey) {
      const existing = await this.prisma.vehicleViewingAppointment.findUnique({
        where: { idempotencyKey: dto.idempotencyKey },
      });
      if (existing) return existing;
    }

    const listing = await this.prisma.listing.findUnique({ where: { id: dto.listingId } });
    if (!listing) throw new NotFoundException('Car listing not found');
    const scheduledDate = new Date(dto.scheduledAt);
    if (isNaN(scheduledDate.getTime()) || scheduledDate.getTime() < Date.now()) {
      throw new BadRequestException('Scheduled time must be in the future');
    }

    const appt = await this.prisma.vehicleViewingAppointment.create({
      data: {
        reference: this.genRef('VIEW'),
        idempotencyKey: dto.idempotencyKey ?? null,
        listingId: listing.id,
        buyerUserId: userId,
        sellerUserId: listing.accountId,
        scheduledAt: scheduledDate,
        locationAddress: dto.locationAddress ?? null,
        latitude: dto.latitude ?? null,
        longitude: dto.longitude ?? null,
        buyerNotes: dto.buyerNotes ?? null,
        status: VehicleAppointmentStatus.UPCOMING,
      },
    });

    await this.notifyUser(
      listing.accountId,
      'AUTOMOTIVE_VIEWING_BOOKED',
      'موعد معاينة سيارة جديد',
      `تم حجز موعد معاينة للسيارة: ${listing.title}`,
      { appointmentId: appt.id, listingId: listing.id },
    );

    return appt;
  }

  async rescheduleAppointment(userId: string, id: string, scheduledAt: string) {
    const config = await this.activityService.getAutomotiveConfig();
    const appt = await this.prisma.vehicleViewingAppointment.findUnique({ where: { id } });
    if (!appt) throw new NotFoundException('Appointment not found');
    if (appt.buyerUserId !== userId && appt.sellerUserId !== userId) {
      throw new ForbiddenException('Not authorized');
    }
    if (appt.status !== VehicleAppointmentStatus.UPCOMING) {
      throw new BadRequestException('Only upcoming appointments can be rescheduled');
    }
    if (appt.rescheduleCount >= config.maxReschedulesPerAppointment) {
      throw new BadRequestException(`Maximum reschedules (${config.maxReschedulesPerAppointment}) reached`);
    }
    const nextDate = new Date(scheduledAt);
    if (isNaN(nextDate.getTime()) || nextDate.getTime() < Date.now()) {
      throw new BadRequestException('New scheduled time must be in the future');
    }

    return this.prisma.vehicleViewingAppointment.update({
      where: { id },
      data: {
        scheduledAt: nextDate,
        rescheduleCount: { increment: 1 },
      },
    });
  }

  async cancelAppointment(userId: string, id: string, reason?: string) {
    const appt = await this.prisma.vehicleViewingAppointment.findUnique({ where: { id } });
    if (!appt) throw new NotFoundException('Appointment not found');
    if (appt.buyerUserId !== userId && appt.sellerUserId !== userId) {
      throw new ForbiddenException('Not authorized');
    }
    if (appt.status !== VehicleAppointmentStatus.UPCOMING) {
      throw new BadRequestException('Only upcoming appointments can be cancelled');
    }

    return this.prisma.vehicleViewingAppointment.update({
      where: { id },
      data: {
        status: VehicleAppointmentStatus.CANCELLED,
        cancellationReason: reason ?? null,
        cancelledAt: new Date(),
      },
    });
  }

  async completeAppointment(
    userId: string,
    id: string,
    dto: { postViewingNotes?: string; experienceRating?: number; attachmentUrls?: string[] },
  ) {
    const appt = await this.prisma.vehicleViewingAppointment.findUnique({ where: { id } });
    if (!appt) throw new NotFoundException('Appointment not found');
    if (appt.buyerUserId !== userId) throw new ForbiddenException('Only buyer can submit viewing feedback');
    if (dto.experienceRating !== undefined && (dto.experienceRating < 1 || dto.experienceRating > 5)) {
      throw new BadRequestException('Rating must be between 1 and 5');
    }

    return this.prisma.vehicleViewingAppointment.update({
      where: { id },
      data: {
        status: VehicleAppointmentStatus.COMPLETED,
        postViewingNotes: dto.postViewingNotes ?? appt.postViewingNotes,
        experienceRating: dto.experienceRating ?? appt.experienceRating,
        attachmentUrls: dto.attachmentUrls ?? (appt.attachmentUrls as any),
        completedAt: new Date(),
      },
    });
  }

  // ── Page 8: Vehicle Documents Vault (Private + Signed URL + Audit Log) ────

  async listVaultDocuments(userId: string, query: { vehicleId?: string; documentType?: string }) {
    const docs = await this.prisma.vehicleDocument.findMany({
      where: {
        ownerUserId: userId,
        ...(query.vehicleId ? { vehicleId: query.vehicleId } : {}),
        ...(query.documentType ? { documentType: query.documentType as any } : {}),
      },
      include: {
        vehicle: { select: { id: true, make: true, model: true, year: true, plateNumber: true } },
      },
      orderBy: { createdAt: 'desc' },
    });

    const now = Date.now();
    const soonThreshold = now + 30 * 86400 * 1000;
    const items = docs.map((d) => {
      const exp = d.expiresAt?.getTime() ?? null;
      const expiryAlert =
        exp === null
          ? 'NONE'
          : exp < now
            ? 'EXPIRED'
            : exp <= soonThreshold
              ? 'EXPIRING_SOON'
              : 'VALID';
      return { ...d, expiryAlert };
    });

    return { items };
  }

  async issueSignedDocumentUrl(userId: string, documentId: string) {
    const doc = await this.prisma.vehicleDocument.findUnique({ where: { id: documentId } });
    if (!doc) throw new NotFoundException('Document not found');
    if (doc.ownerUserId !== userId) {
      // Check explicit share grant
      const grant = await this.prisma.vehicleAccessGrant.findFirst({
        where: {
          vehicleId: doc.vehicleId,
          providerAccountId: userId,
          allowDocuments: true,
          revokedAt: null,
          OR: [{ expiresAt: null }, { expiresAt: { gt: new Date() } }],
        },
      });
      if (!grant || !doc.isShareable) {
        throw new ForbiddenException('Document access denied');
      }
    }

    const expiresAt = Math.floor(Date.now() / 1000) + 300; // 5 minutes
    const secret = process.env.JWT_SECRET || 'deal-one-doc-signing-fallback';
    const sig = createHmac('sha256', secret)
      .update(`${doc.id}:${userId}:${expiresAt}`)
      .digest('hex');

    await this.prisma.vehicleDocumentAuditLog.create({
      data: {
        documentId: doc.id,
        actorUserId: userId,
        actorRole: doc.ownerUserId === userId ? 'OWNER' : 'SHARED_PROVIDER',
        action: 'SIGNED_URL_ISSUED',
        metadata: { expiresAt },
      },
    });

    const separator = doc.fileUrl.includes('?') ? '&' : '?';
    return {
      documentId: doc.id,
      signedUrl: `${doc.fileUrl}${separator}exp=${expiresAt}&sig=${sig}`,
      expiresAt: new Date(expiresAt * 1000).toISOString(),
    };
  }

  async toggleDocumentShareable(userId: string, documentId: string, isShareable: boolean) {
    const doc = await this.prisma.vehicleDocument.findUnique({ where: { id: documentId } });
    if (!doc) throw new NotFoundException('Document not found');
    if (doc.ownerUserId !== userId) throw new ForbiddenException('Only owner can change sharing settings');

    const updated = await this.prisma.vehicleDocument.update({
      where: { id: documentId },
      data: { isShareable },
    });

    await this.prisma.vehicleDocumentAuditLog.create({
      data: {
        documentId: doc.id,
        actorUserId: userId,
        actorRole: 'OWNER',
        action: isShareable ? 'SHARED' : 'UNSHARED',
        metadata: { isShareable },
      },
    });

    return updated;
  }

  async getDocumentAuditLogs(userId: string, documentId: string) {
    const doc = await this.prisma.vehicleDocument.findUnique({ where: { id: documentId } });
    if (!doc) throw new NotFoundException('Document not found');
    if (doc.ownerUserId !== userId) throw new ForbiddenException('Only owner can view audit logs');

    const items = await this.prisma.vehicleDocumentAuditLog.findMany({
      where: { documentId },
      orderBy: { createdAt: 'desc' },
      take: 100,
    });
    return { items };
  }
}
