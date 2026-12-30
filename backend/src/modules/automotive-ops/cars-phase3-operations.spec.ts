import { BadRequestException, ForbiddenException } from '@nestjs/common';
import { VehicleAppointmentStatus } from '@prisma/client';
import { AutomotivePurchaseService } from './automotive-purchase.service';

describe('Cars Marketplace Phase 3 — Seller Ops, Appointments & Sale Completion', () => {
  it('scopes Seller Operations Center strictly to owned/member accounts', async () => {
    const prisma: any = {
      account: {
        findMany: jest.fn(async () => [{ id: 'acc-1' }]),
      },
      listing: {
        count: jest.fn(async () => 4),
        aggregate: jest.fn(async () => ({ _sum: { viewsCount: 120 } })),
      },
      carInquiry: { count: jest.fn(async () => 3) },
      vehicleViewingAppointment: { count: jest.fn(async () => 2) },
      commerceTransaction: { count: jest.fn(async () => 1) },
    };

    const svc = new AutomotivePurchaseService(prisma, {} as any);
    const overview = await svc.getSellerOverview('seller-user-1');

    expect(overview.accountIds).toEqual(['acc-1']);
    expect(overview.activeListings).toBe(4);
    expect(overview.totalViews).toBe(120);
    expect(overview.incomingInquiries).toBe(3);
    expect(overview.upcomingAppointments).toBe(2);
    expect(overview.activeTransactions).toBe(1);
  });

  it('allows Seller to accept/reject appointment and blocks Buyer/outsider', async () => {
    const prisma: any = {
      vehicleViewingAppointment: {
        findUnique: jest.fn(async () => ({
          id: 'appt-1',
          reference: 'VIEW-101',
          listingId: 'car-1',
          buyerUserId: 'buyer-1',
          sellerUserId: 'acc-1',
          status: VehicleAppointmentStatus.UPCOMING,
        })),
        update: jest.fn(async ({ data }: any) => ({ id: 'appt-1', ...data })),
      },
      account: {
        findFirst: jest.fn(async ({ where }: any) => {
          const uid = where.OR[0].ownerUserId;
          return uid === 'seller-1' ? { id: 'acc-1' } : null;
        }),
      },
      notification: { create: jest.fn(async ({ data }: any) => data) },
    };

    const svc = new AutomotivePurchaseService(prisma, {} as any);

    await expect(svc.acceptAppointment('buyer-1', 'appt-1')).rejects.toThrow(
      ForbiddenException,
    );

    const accepted = await svc.acceptAppointment('seller-1', 'appt-1');
    expect(accepted.postViewingNotes).toBe('ACCEPTED_BY_SELLER');
    expect(prisma.notification.create).toHaveBeenCalledTimes(1);

    const rejected = await svc.rejectAppointment(
      'seller-1',
      'appt-1',
      'Car sold',
    );
    expect(rejected.status).toBe(VehicleAppointmentStatus.CANCELLED);
    expect(prisma.notification.create).toHaveBeenCalledTimes(2);
  });

  it('blocks premature sale completion and transfers vehicle to Garage only when CONFIRMED', async () => {
    let txStatus = 'REQUESTED';
    const prisma: any = {
      commerceTransaction: {
        findUnique: jest.fn(async () => ({
          id: 'tx-1',
          buyerUserId: 'buyer-1',
          sellerAccountId: 'acc-1',
          listingId: 'car-1',
          currentStatus: txStatus,
        })),
        updateMany: jest.fn(async ({ where, data }: any) => {
          if (where.currentStatus === txStatus) {
            txStatus = data.currentStatus;
            return { count: 1 };
          }
          return { count: 0 };
        }),
      },
      account: { findFirst: jest.fn(async () => null) },
      listing: {
        findUnique: jest.fn(async () => ({
          id: 'car-1',
          title: 'Toyota Corolla 2023',
          attributes: { make: 'Toyota', model: 'Corolla', year: 2023 },
        })),
        update: jest.fn(async () => ({})),
      },
      garageVehicle: {
        create: jest.fn(async () => ({ id: 'gar-1' })),
      },
      auditLog: { create: jest.fn(async () => ({})) },
      notification: { create: jest.fn(async () => ({})) },
      $transaction: jest.fn(async (cb: any) => cb(prisma)),
    };

    const svc = new AutomotivePurchaseService(prisma, {} as any);

    // Premature completion from REQUESTED -> 400 BadRequest
    await expect(
      svc.completeCarSaleAndTransferToGarage('buyer-1', 'tx-1'),
    ).rejects.toThrow(BadRequestException);

    // Advance to CONFIRMED -> completes & transfers to My Garage
    txStatus = 'CONFIRMED';
    const done = await svc.completeCarSaleAndTransferToGarage('buyer-1', 'tx-1');
    expect(done.alreadyCompleted).toBe(false);
    expect((done as any).garageVehicleId).toBe('gar-1');
    expect(prisma.listing.update).toHaveBeenCalledTimes(1);
    expect(prisma.garageVehicle.create).toHaveBeenCalledTimes(1);
    expect(prisma.auditLog.create).toHaveBeenCalledTimes(1);
    expect(prisma.notification.create).toHaveBeenCalledTimes(1);

    // Idempotent retry -> alreadyCompleted: true
    const retry = await svc.completeCarSaleAndTransferToGarage('buyer-1', 'tx-1');
    expect(retry.alreadyCompleted).toBe(true);
    expect(prisma.garageVehicle.create).toHaveBeenCalledTimes(1);
  });
});
