import {
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import { CarInquiryStatus, VehicleAppointmentStatus } from '@prisma/client';
import { AutomotivePurchaseService } from './automotive-purchase.service';
import { AutomotiveActivityService } from './automotive-activity.service';

describe('Cars Marketplace Functional Audit', () => {
  it('rejects overlapping viewing appointments within ±30 minutes', async () => {
    const future = new Date(Date.now() + 24 * 60 * 60 * 1000).toISOString();
    const prisma: any = {
      listing: {
        findUnique: jest.fn(async () => ({
          id: 'car-1',
          accountId: 'seller-acc-1',
          title: 'Toyota Corolla 2023',
        })),
      },
      vehicleViewingAppointment: {
        findFirst: jest.fn(async () => ({ id: 'existing-appt' })),
      },
      $transaction: jest.fn(async (cb: any) => cb(prisma)),
    };
    const svc = new AutomotivePurchaseService(prisma, {} as any);

    await expect(
      svc.createAppointment('buyer-1', {
        listingId: 'car-1',
        scheduledAt: future,
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('authorizes seller account owner/member on appointment reschedule and blocks outsiders', async () => {
    const future = new Date(Date.now() + 48 * 60 * 60 * 1000).toISOString();
    const prisma: any = {
      vehicleViewingAppointment: {
        findUnique: jest.fn(async () => ({
          id: 'appt-1',
          listingId: 'car-1',
          buyerUserId: 'buyer-1',
          sellerUserId: 'seller-acc-1',
          status: VehicleAppointmentStatus.UPCOMING,
          rescheduleCount: 0,
        })),
        findFirst: jest.fn(async () => null),
        update: jest.fn(async ({ data }: any) => ({ id: 'appt-1', ...data })),
      },
      account: {
        findFirst: jest.fn(async ({ where }: any) => {
          const uid = where.OR[0].ownerUserId;
          return uid === 'seller-owner' ? { id: 'seller-acc-1' } : null;
        }),
      },
      $transaction: jest.fn(async (cb: any) => cb(prisma)),
    };
    const activityMock: any = {
      getAutomotiveConfig: jest.fn(async () => ({
        maxReschedulesPerAppointment: 2,
      })),
    };
    const svc = new AutomotivePurchaseService(prisma, activityMock);

    await expect(
      svc.rescheduleAppointment('stranger', 'appt-1', future),
    ).rejects.toThrow(ForbiddenException);

    const res = await svc.rescheduleAppointment(
      'seller-owner',
      'appt-1',
      future,
    );
    expect(res.id).toBe('appt-1');
  });

  it('converts car inquiry atomically into BuyerRequest and CommerceTransaction', async () => {
    const prisma: any = {
      carInquiry: {
        findUnique: jest.fn(async () => ({
          id: 'inq-1',
          listingId: 'car-1',
          buyerUserId: 'buyer-1',
          sellerUserId: 'seller-acc-1',
          subject: 'سؤال عن السعر',
          question: 'هل السعر قابل للتفاوض؟',
          offeredPrice: 850000,
          currency: 'EGP',
          status: CarInquiryStatus.NEW,
          buyerRequestId: null,
        })),
        update: jest.fn(async () => ({})),
      },
      listing: {
        findUnique: jest.fn(async () => ({
          id: 'car-1',
          accountId: 'seller-acc-1',
          price: 900000,
        })),
      },
      buyerRequest: {
        create: jest.fn(async () => ({ id: 'br-1' })),
      },
      commerceTransaction: {
        create: jest.fn(async () => ({ id: 'tx-1' })),
      },
      $transaction: jest.fn(async (cb: any) => cb(prisma)),
    };
    const svc = new AutomotivePurchaseService(prisma, {} as any);

    const result = await svc.convertInquiryToTransaction('buyer-1', 'inq-1');
    expect(result.alreadyConverted).toBe(false);
    expect(result.buyerRequestId).toBe('br-1');
    expect((result as any).transactionId).toBe('tx-1');
    expect(prisma.commerceTransaction.create).toHaveBeenCalledTimes(1);
  });

  it('computes real spec differences in getComparison', async () => {
    const prisma: any = {
      platformSetting: { findFirst: jest.fn(async () => null) },
      automotiveComparisonSet: {
        findUnique: jest.fn(async () => ({
          userId: 'buyer-1',
          listingIds: ['car-1', 'car-2'],
        })),
      },
      listing: {
        findMany: jest.fn(async () => [
          {
            id: 'car-1',
            title: 'Toyota Corolla 2023',
            price: 950000,
            currency: 'EGP',
            accountId: 'acc-1',
            media: [],
            attributes: { make: 'Toyota', year: 2023, transmission: 'Automatic' },
          },
          {
            id: 'car-2',
            title: 'Hyundai Elantra 2022',
            price: 820000,
            currency: 'EGP',
            accountId: 'acc-2',
            media: [],
            attributes: { make: 'Hyundai', year: 2022, transmission: 'Automatic' },
          },
        ]),
      },
    };
    const svc = new AutomotiveActivityService(prisma);
    const cmp = await svc.getComparison('buyer-1');
    expect(cmp.items.length).toBe(2);
    expect(cmp.differences).toContain('price');
    expect(cmp.differences).toContain('make');
    expect(cmp.differences).toContain('year');
    expect(cmp.differences).not.toContain('transmission');
  });
});
