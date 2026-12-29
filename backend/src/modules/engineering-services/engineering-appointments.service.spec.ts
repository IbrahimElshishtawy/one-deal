import {
  BadRequestException,
  ConflictException,
  NotFoundException,
} from '@nestjs/common';
import {
  EngineeringAppointmentStatus,
  EngineeringAppointmentType,
} from '@prisma/client';
import { EngineeringAppointmentsService } from './engineering-appointments.service';

describe('EngineeringAppointmentsService (Phase 6 — Double Booking & Auth)', () => {
  const userA = '11111111-1111-4111-8111-111111111111';
  const userB = '22222222-2222-4222-8222-222222222222';
  const providerId = '33333333-3333-4333-8333-333333333333';
  const apptId = '44444444-4444-4444-8444-444444444444';

  let prisma: any;
  let service: EngineeringAppointmentsService;

  beforeEach(() => {
    prisma = {
      engineeringAppointment: {
        findMany: jest.fn(),
        count: jest.fn(),
        findFirst: jest.fn(),
        create: jest.fn(),
        update: jest.fn(),
      },
      auditLog: { create: jest.fn() },
      $transaction: jest.fn((cb: (tx: any) => Promise<any>) => cb(prisma)),
    };
    service = new EngineeringAppointmentsService(prisma);
  });

  it('rejects past appointment dates', async () => {
    await expect(
      service.createAppointment(userA, {
        providerAccountId: providerId,
        appointmentType: EngineeringAppointmentType.SITE_INSPECTION,
        address: 'التجمع الخامس',
        scheduledAt: '2020-01-01T10:00:00.000Z',
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('blocks double booking when provider slot is already taken (409 Conflict)', async () => {
    prisma.engineeringAppointment.findFirst.mockResolvedValue({
      id: 'existing-slot',
      status: EngineeringAppointmentStatus.CONFIRMED,
    });

    await expect(
      service.createAppointment(userA, {
        providerAccountId: providerId,
        appointmentType: EngineeringAppointmentType.SITE_INSPECTION,
        address: 'التجمع الخامس',
        scheduledAt: '2028-05-10T10:00:00.000Z',
      }),
    ).rejects.toThrow(ConflictException);
    expect(prisma.engineeringAppointment.create).not.toHaveBeenCalled();
  });

  it('blocks User B from cancelling or rescheduling User A appointment (IDOR)', async () => {
    prisma.engineeringAppointment.findFirst.mockResolvedValue(null);

    await expect(
      service.cancelAppointment(userB, apptId, { reason: 'No longer needed' }),
    ).rejects.toThrow(NotFoundException);

    await expect(
      service.rescheduleAppointment(userB, apptId, {
        scheduledAt: '2028-05-12T10:00:00.000Z',
      }),
    ).rejects.toThrow(NotFoundException);
  });

  it('marks appointment completed with linked inspection reportFileId and logs audit', async () => {
    const reportFileId = '55555555-5555-4555-8555-555555555555';
    prisma.engineeringAppointment.findFirst.mockResolvedValue({
      id: apptId,
      buyerUserId: userA,
      status: EngineeringAppointmentStatus.CONFIRMED,
      reportFileId: null,
    });
    prisma.engineeringAppointment.update.mockResolvedValue({
      id: apptId,
      status: EngineeringAppointmentStatus.COMPLETED,
      reportFileId,
    });

    const res = await service.completeAppointment(userA, apptId, {
      reportFileId,
    });
    expect(res.status).toBe(EngineeringAppointmentStatus.COMPLETED);
    expect(res.reportFileId).toBe(reportFileId);
    expect(prisma.auditLog.create).toHaveBeenCalled();
  });
});
