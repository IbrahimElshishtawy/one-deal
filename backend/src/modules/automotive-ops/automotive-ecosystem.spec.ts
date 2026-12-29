import { BadRequestException, ForbiddenException } from '@nestjs/common';
import { AutomotiveActivityService } from './automotive-activity.service';
import { AutomotivePurchaseService } from './automotive-purchase.service';
import { AutomotiveEcosystemMaintenanceService } from './automotive-ecosystem-maintenance.service';
import { AdminAutomotiveEcosystemService } from './admin-automotive-ecosystem.service';

describe('Automotive Ecosystem Phase 1 Services', () => {
  const mockPrisma: any = {
    platformSetting: { findFirst: jest.fn(), update: jest.fn(), create: jest.fn() },
    automotiveComparisonSet: { findUnique: jest.fn(), upsert: jest.fn() },
    listing: { findUnique: jest.fn(), findMany: jest.fn() },
    conversation: { findFirst: jest.fn(), create: jest.fn() },
    carInquiry: { findUnique: jest.fn(), create: jest.fn(), update: jest.fn() },
    buyerRequest: { create: jest.fn() },
    notification: { create: jest.fn() },
    vehicleViewingAppointment: { findUnique: jest.fn(), update: jest.fn() },
    vehicleDocument: { findUnique: jest.fn(), update: jest.fn() },
    vehicleAccessGrant: { findFirst: jest.fn() },
    vehicleDocumentAuditLog: { create: jest.fn() },
    vehicleWarranty: { findUnique: jest.fn() },
    vehicleWarrantyClaim: { create: jest.fn() },
    vehicleInspectionRequest: { findUnique: jest.fn(), update: jest.fn() },
    vehicleInspectionReport: { upsert: jest.fn() },
    auditLog: { create: jest.fn() },
  };

  let activityService: AutomotiveActivityService;
  let purchaseService: AutomotivePurchaseService;
  let maintenanceService: AutomotiveEcosystemMaintenanceService;
  let adminService: AdminAutomotiveEcosystemService;

  beforeEach(() => {
    jest.clearAllMocks();
    activityService = new AutomotiveActivityService(mockPrisma);
    purchaseService = new AutomotivePurchaseService(mockPrisma, activityService);
    maintenanceService = new AutomotiveEcosystemMaintenanceService(mockPrisma);
    adminService = new AdminAutomotiveEcosystemService(mockPrisma, activityService);
  });

  it('enforces maxComparisonCars from backend config', async () => {
    mockPrisma.platformSetting.findFirst.mockResolvedValue({
      key: 'automotive.config',
      value: { maxComparisonCars: 2 },
    });
    mockPrisma.listing.findUnique.mockResolvedValue({ id: 'l3' });
    mockPrisma.automotiveComparisonSet.findUnique.mockResolvedValue({
      userId: 'u1',
      listingIds: ['l1', 'l2'],
    });

    await expect(
      activityService.addOrReplaceComparisonCar('u1', { listingId: 'l3' }),
    ).rejects.toThrow(BadRequestException);
  });

  it('blocks unauthorized user from issuing signed URL for private vehicle document', async () => {
    mockPrisma.vehicleDocument.findUnique.mockResolvedValue({
      id: 'doc1',
      vehicleId: 'veh1',
      ownerUserId: 'owner1',
      isShareable: false,
      fileUrl: 'https://storage.local/private/doc1.pdf',
    });
    mockPrisma.vehicleAccessGrant.findFirst.mockResolvedValue(null);

    await expect(purchaseService.issueSignedDocumentUrl('intruder', 'doc1')).rejects.toThrow(
      ForbiddenException,
    );
  });

  it('issues signed URL and writes audit log for document owner', async () => {
    mockPrisma.vehicleDocument.findUnique.mockResolvedValue({
      id: 'doc1',
      vehicleId: 'veh1',
      ownerUserId: 'owner1',
      isShareable: false,
      fileUrl: 'https://storage.local/private/doc1.pdf',
    });
    mockPrisma.vehicleDocumentAuditLog.create.mockResolvedValue({ id: 'log1' });

    const res = await purchaseService.issueSignedDocumentUrl('owner1', 'doc1');
    expect(res.signedUrl).toContain('sig=');
    expect(mockPrisma.vehicleDocumentAuditLog.create).toHaveBeenCalledWith(
      expect.objectContaining({
        data: expect.objectContaining({
          documentId: 'doc1',
          actorUserId: 'owner1',
          action: 'SIGNED_URL_ISSUED',
        }),
      }),
    );
  });

  it('is idempotent when converting a CarInquiry to BuyerRequest', async () => {
    mockPrisma.carInquiry.findUnique.mockResolvedValue({
      id: 'inq1',
      buyerUserId: 'u1',
      sellerUserId: 's1',
      listingId: 'l1',
      buyerRequestId: 'br-existing',
      status: 'CONVERTED',
    });

    const res = await purchaseService.convertInquiryToTransaction('u1', 'inq1');
    expect(res.alreadyConverted).toBe(true);
    expect(res.buyerRequestId).toBe('br-existing');
    expect(mockPrisma.buyerRequest.create).not.toHaveBeenCalled();
  });

  it('rejects warranty claim on an expired warranty', async () => {
    mockPrisma.vehicleWarranty.findUnique.mockResolvedValue({
      id: 'w1',
      vehicleId: 'v1',
      ownerUserId: 'u1',
      expiresAt: new Date(Date.now() - 86400 * 1000),
    });

    await expect(
      maintenanceService.createWarrantyClaim('u1', {
        warrantyId: 'w1',
        issueSummary: 'Alternator failed',
        issueDescription: 'Stopped charging',
      }),
    ).rejects.toThrow(BadRequestException);
  });

  it('requires auditReason when admin submits or overrides an inspection report', async () => {
    await expect(
      adminService.submitInspectionReport('admin1', 'req1', {
        issuerCenterName: 'ProCheck',
        auditReason: '   ',
      }),
    ).rejects.toThrow(BadRequestException);
  });
});
