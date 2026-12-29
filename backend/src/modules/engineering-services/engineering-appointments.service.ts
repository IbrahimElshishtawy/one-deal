import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { EngineeringAppointmentStatus } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import {
  CancelAppointmentDto,
  CompleteAppointmentDto,
  CreateEngineeringAppointmentDto,
  ListAppointmentsQueryDto,
  RescheduleAppointmentDto,
} from './dto/engineering-appointments.dto';
import { ENGINEERING_SECTION_SLUG } from './engineering-locations.service';

const ACTIVE_SLOT_STATUSES: EngineeringAppointmentStatus[] = [
  EngineeringAppointmentStatus.PENDING_CONFIRMATION,
  EngineeringAppointmentStatus.CONFIRMED,
  EngineeringAppointmentStatus.RESCHEDULED,
];

@Injectable()
export class EngineeringAppointmentsService {
  constructor(private readonly prisma: PrismaService) {}

  async listBuyerAppointments(
    userId: string,
    query: ListAppointmentsQueryDto,
  ) {
    const page = query.page ?? 1;
    const limit = Math.min(query.limit ?? 20, 50);
    const skip = (page - 1) * limit;

    const where = {
      buyerUserId: userId,
      sectionSlug: ENGINEERING_SECTION_SLUG,
      ...(query.status ? { status: query.status } : {}),
    };

    const [items, total] = await Promise.all([
      this.prisma.engineeringAppointment.findMany({
        where,
        orderBy: { scheduledAt: 'desc' },
        skip,
        take: limit,
      }),
      this.prisma.engineeringAppointment.count({ where }),
    ]);

    return {
      sectionSlug: ENGINEERING_SECTION_SLUG,
      items,
      meta: { page, limit, total, hasMore: skip + items.length < total },
    };
  }

  async createAppointment(
    userId: string,
    dto: CreateEngineeringAppointmentDto,
  ) {
    const scheduledDate = new Date(dto.scheduledAt);
    if (Number.isNaN(scheduledDate.getTime()) || scheduledDate <= new Date()) {
      throw new BadRequestException(
        'Appointment scheduledAt must be a valid future date and time',
      );
    }

    return this.prisma.$transaction(async (tx) => {
      // Check active slot collision (backed by PostgreSQL partial unique index uq_eng_appointments_provider_slot_active)
      const conflict = await tx.engineeringAppointment.findFirst({
        where: {
          providerAccountId: dto.providerAccountId,
          scheduledAt: scheduledDate,
          status: { in: ACTIVE_SLOT_STATUSES },
        },
      });

      if (conflict) {
        throw new ConflictException(
          'This provider slot is already booked; please select another time',
        );
      }

      const created = await tx.engineeringAppointment.create({
        data: {
          buyerUserId: userId,
          providerAccountId: dto.providerAccountId,
          projectId: dto.projectId ?? null,
          transactionId: dto.transactionId ?? null,
          listingId: dto.listingId ?? null,
          savedLocationId: dto.savedLocationId ?? null,
          sectionSlug: ENGINEERING_SECTION_SLUG,
          appointmentType: dto.appointmentType,
          address: dto.address.trim(),
          latitude: dto.latitude ?? null,
          longitude: dto.longitude ?? null,
          scheduledAt: scheduledDate,
          durationMinutes: dto.durationMinutes ?? 60,
          status: EngineeringAppointmentStatus.PENDING_CONFIRMATION,
          notes: dto.notes?.trim() || null,
        },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'user',
          actorId: userId,
          action: 'ENGINEERING_APPOINTMENT_REQUESTED',
          targetEntity: 'engineering_appointments',
          targetId: created.id,
          transactionId: dto.transactionId ?? null,
          newStatus: EngineeringAppointmentStatus.PENDING_CONFIRMATION,
          diffPayload: {
            providerAccountId: dto.providerAccountId,
            scheduledAt: scheduledDate.toISOString(),
          },
        },
      });

      return created;
    });
  }

  async rescheduleAppointment(
    userId: string,
    appointmentId: string,
    dto: RescheduleAppointmentDto,
  ) {
    const newDate = new Date(dto.scheduledAt);
    if (Number.isNaN(newDate.getTime()) || newDate <= new Date()) {
      throw new BadRequestException(
        'New scheduledAt must be a valid future date and time',
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const existing = await tx.engineeringAppointment.findFirst({
        where: {
          id: appointmentId,
          buyerUserId: userId,
          sectionSlug: ENGINEERING_SECTION_SLUG,
        },
      });

      if (!existing) {
        throw new NotFoundException('Engineering appointment not found');
      }

      if (
        existing.status === EngineeringAppointmentStatus.COMPLETED ||
        existing.status === EngineeringAppointmentStatus.CANCELLED
      ) {
        throw new BadRequestException(
          'Completed or cancelled appointments cannot be rescheduled',
        );
      }

      if (
        dto.expectedVersion !== undefined &&
        existing.version !== dto.expectedVersion
      ) {
        throw new ConflictException(
          'Appointment was updated concurrently; please refresh and retry',
        );
      }

      const conflict = await tx.engineeringAppointment.findFirst({
        where: {
          providerAccountId: existing.providerAccountId,
          scheduledAt: newDate,
          status: { in: ACTIVE_SLOT_STATUSES },
          id: { not: appointmentId },
        },
      });

      if (conflict) {
        throw new ConflictException(
          'Requested reschedule slot is already booked',
        );
      }

      const updated = await tx.engineeringAppointment.update({
        where: { id: appointmentId },
        data: {
          scheduledAt: newDate,
          status: EngineeringAppointmentStatus.RESCHEDULE_REQUESTED,
          notes: dto.notes?.trim() ?? existing.notes,
          version: { increment: 1 },
        },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'user',
          actorId: userId,
          action: 'ENGINEERING_APPOINTMENT_RESCHEDULE_REQUESTED',
          targetEntity: 'engineering_appointments',
          targetId: appointmentId,
          oldStatus: existing.status,
          newStatus: EngineeringAppointmentStatus.RESCHEDULE_REQUESTED,
        },
      });

      return updated;
    });
  }

  async cancelAppointment(
    userId: string,
    appointmentId: string,
    dto: CancelAppointmentDto,
  ) {
    return this.prisma.$transaction(async (tx) => {
      const existing = await tx.engineeringAppointment.findFirst({
        where: {
          id: appointmentId,
          buyerUserId: userId,
          sectionSlug: ENGINEERING_SECTION_SLUG,
        },
      });

      if (!existing) {
        throw new NotFoundException('Engineering appointment not found');
      }

      if (existing.status === EngineeringAppointmentStatus.COMPLETED) {
        throw new BadRequestException(
          'Completed appointments cannot be cancelled',
        );
      }

      const updated = await tx.engineeringAppointment.update({
        where: { id: appointmentId },
        data: {
          status: EngineeringAppointmentStatus.CANCELLED,
          cancellationReason: dto.reason.trim(),
          version: { increment: 1 },
        },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'user',
          actorId: userId,
          action: 'ENGINEERING_APPOINTMENT_CANCELLED',
          targetEntity: 'engineering_appointments',
          targetId: appointmentId,
          oldStatus: existing.status,
          newStatus: EngineeringAppointmentStatus.CANCELLED,
          diffPayload: { reason: dto.reason.trim() },
        },
      });

      return updated;
    });
  }

  async completeAppointment(
    userId: string,
    appointmentId: string,
    dto: CompleteAppointmentDto,
  ) {
    return this.prisma.$transaction(async (tx) => {
      const existing = await tx.engineeringAppointment.findFirst({
        where: {
          id: appointmentId,
          buyerUserId: userId,
          sectionSlug: ENGINEERING_SECTION_SLUG,
        },
      });

      if (!existing) {
        throw new NotFoundException('Engineering appointment not found');
      }

      const updated = await tx.engineeringAppointment.update({
        where: { id: appointmentId },
        data: {
          status: EngineeringAppointmentStatus.COMPLETED,
          reportFileId: dto.reportFileId ?? existing.reportFileId,
          version: { increment: 1 },
        },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'user',
          actorId: userId,
          action: 'ENGINEERING_APPOINTMENT_COMPLETED',
          targetEntity: 'engineering_appointments',
          targetId: appointmentId,
          oldStatus: existing.status,
          newStatus: EngineeringAppointmentStatus.COMPLETED,
          diffPayload: { reportFileId: dto.reportFileId ?? null },
        },
      });

      return updated;
    });
  }
}
