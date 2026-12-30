import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import { MaintenanceWorkflowStage } from '@prisma/client';
import { AutomotiveMaintenanceCenterService } from './automotive-maintenance-center.service';

describe('AutomotiveMaintenanceCenterService', () => {
  const createMockPrisma = () => {
    const logs: any[] = [];
    let currentStage: MaintenanceWorkflowStage = MaintenanceWorkflowStage.SUBMITTED;
    let availableStock = 3;

    const prisma: any = {
      account: {
        findFirst: jest.fn(async ({ where }: any) => {
          const id = where.id;
          if (id === 'acc-1') return { id: 'acc-1' };
          return null;
        }),
      },
      maintenanceTechnician: {
        findFirst: jest.fn(async () => null),
      },
      notification: {
        create: jest.fn(async ({ data }: any) => data),
      },
      platformSetting: {
        findFirst: jest.fn(async () => null),
        create: jest.fn(async ({ data }: any) => data),
        update: jest.fn(async ({ data }: any) => data),
      },
      auditLog: {
        create: jest.fn(async ({ data }: any) => data),
      },
      maintenanceServiceCategory: {
        count: jest.fn(async () => 17),
        findMany: jest.fn(async () => []),
      },
      maintenanceRequest: {
        findUnique: jest.fn(async ({ where }: any) => {
          if (where.id === 'req-1') {
            return {
              id: 'req-1',
              buyerUserId: 'buyer-1',
              vehicleId: 'veh-1',
              workflowStage: currentStage,
              quotations: [],
              workOrders: [],
              workflowLogs: logs,
            };
          }
          return null;
        }),
        update: jest.fn(async ({ data }: any) => {
          currentStage = data.workflowStage;
          return { id: 'req-1', workflowStage: currentStage };
        }),
      },
      maintenanceWorkflowAuditLog: {
        create: jest.fn(async ({ data }: any) => {
          logs.push(data);
          return data;
        }),
      },
      repairWorkOrder: {
        findUnique: jest.fn(async () => ({
          id: 'wo-1',
          workOrderNumber: 'WO-1001',
          providerAccountId: 'acc-1',
        })),
      },
      sparePartItem: {
        updateMany: jest.fn(async ({ where, data }: any) => {
          const minQty = where.quantityAvailable?.gte ?? 0;
          if (availableStock >= minQty) {
            availableStock -= data.quantityAvailable.decrement;
            return { count: 1 };
          }
          return { count: 0 };
        }),
        findUniqueOrThrow: jest.fn(async () => ({
          id: 'part-1',
          quantityAvailable: availableStock,
          salePrice: 250,
        })),
      },
      workOrderPartAllocation: {
        create: jest.fn(async ({ data }: any) => ({ id: 'alloc-1', ...data })),
      },
      sparePartStockMovement: {
        create: jest.fn(async ({ data }: any) => data),
      },
      maintenanceInvoice: { findMany: jest.fn(async () => []) },
      vehicleWarranty: { findMany: jest.fn(async () => []) },
      $transaction: jest.fn(async (cb: any) => cb(prisma)),
      _getStock: () => availableStock,
      _getLogs: () => logs,
    };
    return prisma;
  };

  it('returns default maintenance hotline 01223070571 and rejects invalid phone updates', async () => {
    const prisma = createMockPrisma();
    const service = new AutomotiveMaintenanceCenterService(prisma, {} as any);

    const settings = await service.getMaintenanceSettings();
    expect(settings.maintenanceHotline).toBe('01223070571');

    await expect(
      service.updateMaintenanceSettings('admin-1', {
        maintenanceHotline: 'invalid-phone',
      }),
    ).rejects.toThrow(BadRequestException);

    const updated = await service.updateMaintenanceSettings('admin-1', {
      maintenanceHotline: '01223070571',
    });
    expect(updated.maintenanceHotline).toBe('01223070571');
  });

  it('enforces 21-state workflow transitions, role permissions, and writes audit log', async () => {
    const prisma = createMockPrisma();
    const service = new AutomotiveMaintenanceCenterService(prisma, {} as any);

    // Invalid jump: SUBMITTED -> COMPLETED directly
    await expect(
      service.transitionRequestStage('req-1', 'admin-1', 'ADMIN', {
        toStage: MaintenanceWorkflowStage.COMPLETED,
      }),
    ).rejects.toThrow(BadRequestException);

    // Unauthorized role: BUYER cannot mark RECEIVED
    await expect(
      service.transitionRequestStage('req-1', 'buyer-1', 'BUYER', {
        toStage: MaintenanceWorkflowStage.RECEIVED,
      }),
    ).rejects.toThrow(ForbiddenException);

    // Valid transition by PROVIDER: SUBMITTED -> RECEIVED
    const res = await service.transitionRequestStage('req-1', 'prov-1', 'PROVIDER', {
      toStage: MaintenanceWorkflowStage.RECEIVED,
      reason: 'Center received request',
    });
    expect(res.workflowStage).toBe(MaintenanceWorkflowStage.RECEIVED);
    expect(prisma._getLogs().length).toBe(1);
    expect(prisma._getLogs()[0].fromStage).toBe(MaintenanceWorkflowStage.SUBMITTED);
    expect(prisma._getLogs()[0].toStage).toBe(MaintenanceWorkflowStage.RECEIVED);
  });

  it('prevents concurrent spare part double-spend and negative stock', async () => {
    const prisma = createMockPrisma();
    const service = new AutomotiveMaintenanceCenterService(prisma, {} as any);

    // 10 parallel reservations of qty 1 against initial stock of 3
    const attempts = Array.from({ length: 10 }, () =>
      service
        .reservePartForWorkOrder('wo-1', 'tech-1', {
          partId: 'part-1',
          quantity: 1,
        })
        .then(() => 'OK')
        .catch((err) => (err instanceof ConflictException ? 'CONFLICT' : 'ERR')),
    );

    const results = await Promise.all(attempts);
    const okCount = results.filter((r) => r === 'OK').length;
    const conflictCount = results.filter((r) => r === 'CONFLICT').length;

    expect(okCount).toBe(3);
    expect(conflictCount).toBe(7);
    expect(prisma._getStock()).toBe(0);
  });

  it('enforces IDOR ownership check on getRequestTimeline', async () => {
    const prisma = createMockPrisma();
    const service = new AutomotiveMaintenanceCenterService(prisma, {} as any);

    await expect(
      service.getRequestTimeline('req-1', 'other-buyer', false),
    ).rejects.toThrow(ForbiddenException);

    const timeline = await service.getRequestTimeline('req-1', 'buyer-1', false);
    expect(timeline.request.id).toBe('req-1');
  });

  it('rejects unauthorized provider access to center operations', async () => {
    const prisma = createMockPrisma();
    const service = new AutomotiveMaintenanceCenterService(prisma, {} as any);

    await expect(
      service.assertProviderAccountAccess('random-user', 'other-acc'),
    ).rejects.toThrow(ForbiddenException);

    await expect(
      service.assertProviderAccountAccess('owner-user', 'acc-1'),
    ).resolves.toBeUndefined();
  });

  it('enforces center daily booking capacity limit', async () => {
    const prisma = createMockPrisma();
    prisma.platformSetting.findFirst.mockResolvedValueOnce({
      value: { maxDailyBookingsPerCenter: 2 },
    });
    prisma.maintenanceRequest.count = jest.fn(async () => 2);
    const service = new AutomotiveMaintenanceCenterService(prisma, {} as any);

    await expect(
      service.createExtendedMaintenanceRequest('buyer-1', {
        inlineVehicleData: { make: 'Toyota', model: 'Corolla', year: 2022 },
        problemType: 'Brakes',
        specialty: 'brakes-suspension',
        description: 'Squeaking brakes',
        assignedCenterId: 'acc-1',
        preferredDate: '2027-01-10T10:00:00.000Z',
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('creates idempotent notification on workflow stage transition', async () => {
    const prisma = createMockPrisma();
    const service = new AutomotiveMaintenanceCenterService(prisma, {} as any);

    await service.transitionRequestStage('req-1', 'prov-1', 'PROVIDER', {
      toStage: MaintenanceWorkflowStage.RECEIVED,
    });

    expect(prisma.notification.create).toHaveBeenCalledTimes(1);
    expect(prisma.notification.create.mock.calls[0][0].data.idempotencyKey).toBe(
      'maint_wf_req-1_SUBMITTED_RECEIVED',
    );
  });
});
