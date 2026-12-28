import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
} from '@nestjs/common';
import {
  MaintenanceQuotationStage,
  MaintenanceQuotationStatus,
  RepairWorkOrderStatus,
  VehicleHistoryRecordType,
  VehicleRecordTrustStatus,
} from '@prisma/client';
import { AutomotiveGarageService } from './automotive-garage.service';
import { AutomotiveMaintenanceService } from './automotive-maintenance.service';
import {
  AUTOMOTIVE_ACTIVITY_SLUGS,
  AutomotiveWorkspaceService,
} from './automotive-workspace.service';

describe('Automotive Production Security & Workflow Suite', () => {
  const mockPrisma: any = {
    garageVehicle: {
      findUnique: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      count: jest.fn(),
      findMany: jest.fn(),
    },
    vehicleAccessGrant: {
      findUnique: jest.fn(),
    },
    vehicleHistoryRecord: {
      findUnique: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
    },
    vehicleHistoryAuditLog: {
      create: jest.fn(),
    },
    maintenanceRequest: {
      findUnique: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
    },
    maintenanceQuotation: {
      findUnique: jest.fn(),
      count: jest.fn(),
      create: jest.fn(),
      update: jest.fn(),
      updateMany: jest.fn(),
    },
    repairWorkOrder: {
      findUnique: jest.fn(),
      count: jest.fn(),
      update: jest.fn(),
    },
    sectionMembership: {
      findMany: jest.fn(),
    },
    $transaction: jest.fn((cb: any) => cb(mockPrisma)),
  };

  let garageService: AutomotiveGarageService;
  let workspaceService: AutomotiveWorkspaceService;
  let maintenanceService: AutomotiveMaintenanceService;

  beforeEach(() => {
    jest.clearAllMocks();
    garageService = new AutomotiveGarageService(mockPrisma);
    workspaceService = new AutomotiveWorkspaceService(mockPrisma);
    maintenanceService = new AutomotiveMaintenanceService(
      mockPrisma,
      garageService,
      workspaceService,
    );
  });

  it('prevents IDOR / ownership bypass when reading another user vehicle', async () => {
    mockPrisma.garageVehicle.findUnique.mockResolvedValue({
      id: 'veh-1',
      ownerUserId: 'owner-A',
    });

    await expect(
      garageService.getOwnedVehicle('attacker-B', 'veh-1'),
    ).rejects.toThrow(ForbiddenException);
  });

  it('blocks provider access to private vehicle documents without explicit grant', async () => {
    mockPrisma.vehicleAccessGrant.findUnique.mockResolvedValue(null);

    await expect(
      garageService.getVehicleForProvider('provider-acc-1', 'veh-1'),
    ).rejects.toThrow(ForbiddenException);
  });

  it('strips VIN and plateNumber for provider when grant does not allow them', async () => {
    mockPrisma.vehicleAccessGrant.findUnique.mockResolvedValue({
      vehicleId: 'veh-1',
      providerAccountId: 'provider-acc-1',
      allowDocuments: false,
      allowHistory: true,
      allowVin: false,
      revokedAt: null,
      expiresAt: null,
    });
    mockPrisma.garageVehicle.findUnique.mockResolvedValue({
      id: 'veh-1',
      make: 'Toyota',
      model: 'Corolla',
      year: 2023,
      vin: 'JTDBR32E820055555',
      plateNumber: 'ABC-1234',
    });

    const result = await garageService.getVehicleForProvider('provider-acc-1', 'veh-1');
    expect(result.vin).toBeNull();
    expect(result.plateNumber).toBeNull();
  });

  it('prevents regular owner from self-verifying Vehicle History records', async () => {
    mockPrisma.garageVehicle.findUnique.mockResolvedValue({
      id: 'veh-1',
      ownerUserId: 'owner-A',
      odometerKm: 50000,
    });

    await expect(
      garageService.addOwnerHistoryRecord('owner-A', 'veh-1', {
        recordType: VehicleHistoryRecordType.PERIODIC_MAINTENANCE,
        occurredAt: new Date().toISOString(),
        title: 'Oil change',
        trustStatus: VehicleRecordTrustStatus.VERIFIED,
      }),
    ).rejects.toThrow(ForbiddenException);
  });

  it('blocks retroactive modification of an APPROVED quotation', async () => {
    mockPrisma.maintenanceQuotation.findUnique.mockResolvedValue({
      id: 'quot-1',
      status: MaintenanceQuotationStatus.ACCEPTED,
      stage: MaintenanceQuotationStage.APPROVED_QUOTATION,
      request: { buyerUserId: 'buyer-1' },
      items: [],
    });

    await expect(
      maintenanceService.counterOfferQuotation('buyer-1', 'BUYER', 'quot-1', {
        notes: 'Change price after approval',
        proposedTotal: 100,
      }),
    ).rejects.toThrow(ConflictException);
  });

  it('blocks provider from starting repair work without buyer work authorization', async () => {
    mockPrisma.sectionMembership.findMany.mockResolvedValue([
      {
        id: 'mem-1',
        accountId: 'prov-1',
        verificationLevel: 'BUSINESS_VERIFIED',
        activityType: {
          slug: AUTOMOTIVE_ACTIVITY_SLUGS.MAINTENANCE_CENTER,
          nameAr: 'مركز صيانة',
          nameEn: 'Maintenance Center',
          activityPermissions: [],
        },
        account: { id: 'prov-1', displayName: 'AutoFix', accountType: 'BUSINESS' },
      },
    ]);
    mockPrisma.repairWorkOrder.findUnique.mockResolvedValue({
      id: 'wo-1',
      providerAccountId: 'prov-1',
      status: RepairWorkOrderStatus.AWAITING_APPROVAL,
    });

    await expect(
      maintenanceService.startRepairWork('provider-user-1', 'wo-1'),
    ).rejects.toThrow(ForbiddenException);
  });

  it('rejects negative unit prices in quotation calculation (price tampering protection)', async () => {
    mockPrisma.sectionMembership.findMany.mockResolvedValue([
      {
        id: 'mem-1',
        accountId: 'prov-1',
        verificationLevel: 'BUSINESS_VERIFIED',
        activityType: {
          slug: AUTOMOTIVE_ACTIVITY_SLUGS.MAINTENANCE_CENTER,
          nameAr: 'مركز صيانة',
          nameEn: 'Maintenance Center',
          activityPermissions: [],
        },
        account: { id: 'prov-1', displayName: 'AutoFix', accountType: 'BUSINESS' },
      },
    ]);
    mockPrisma.maintenanceRequest.findUnique.mockResolvedValue({
      id: 'req-1',
      status: 'OPEN',
    });

    await expect(
      maintenanceService.submitQuotation('provider-user-1', 'req-1', {
        providerAccountId: 'prov-1',
        workDescription: 'Brake pads replacement',
        validUntil: new Date(Date.now() + 86400000).toISOString(),
        items: [{ name: 'Brake Pads', quantity: 1, unitPrice: -500 }],
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('dynamically builds unified Seller Drawer based on active business activities', async () => {
    mockPrisma.garageVehicle.count.mockResolvedValue(2);
    mockPrisma.maintenanceQuotation.count.mockResolvedValue(1);
    mockPrisma.repairWorkOrder.count.mockResolvedValue(0);
    mockPrisma.sectionMembership.findMany.mockResolvedValue([
      {
        id: 'm1',
        accountId: 'acc-1',
        verificationLevel: 'BUSINESS_VERIFIED',
        activityType: {
          slug: AUTOMOTIVE_ACTIVITY_SLUGS.CAR_SHOWROOM,
          nameAr: 'معرض سيارات',
          nameEn: 'Car Showroom',
          activityPermissions: [],
        },
        account: { id: 'acc-1', displayName: 'Elite Motors', accountType: 'BUSINESS' },
      },
      {
        id: 'm2',
        accountId: 'acc-2',
        verificationLevel: 'BUSINESS_VERIFIED',
        activityType: {
          slug: AUTOMOTIVE_ACTIVITY_SLUGS.MAINTENANCE_CENTER,
          nameAr: 'مركز صيانة',
          nameEn: 'Maintenance Center',
          activityPermissions: [],
        },
        account: { id: 'acc-2', displayName: 'Elite Service', accountType: 'BUSINESS' },
      },
    ]);

    const config = await workspaceService.getWorkspaceDrawerConfig('user-dual');
    expect(config.isSeller).toBe(true);
    expect(config.hasCarActivity).toBe(true);
    expect(config.hasMaintenanceActivity).toBe(true);
    expect(config.buyerDrawer).toHaveLength(4);
    expect(config.sellerDrawer.map((g) => g.id)).toEqual([
      'seller_business',
      'seller_cars',
      'seller_maintenance',
      'seller_finance',
      'seller_settings',
    ]);
  });
});
