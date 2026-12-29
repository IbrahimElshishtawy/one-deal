import { randomUUID } from 'crypto';
import { BadRequestException, ForbiddenException } from '@nestjs/common';
import { VehicleDocumentType, VehicleWarrantyClaimStatus, VehicleWarrantyType } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { AutomotiveActivityService } from './automotive-activity.service';
import { AutomotivePurchaseService } from './automotive-purchase.service';
import { AutomotiveEcosystemMaintenanceService } from './automotive-ecosystem-maintenance.service';
import { AdminAutomotiveEcosystemService } from './admin-automotive-ecosystem.service';

describe('Automotive Ecosystem — Real PostgreSQL Integration & Security E2E', () => {
  let prisma: PrismaService;
  let activityService: AutomotiveActivityService;
  let purchaseService: AutomotivePurchaseService;
  let maintenanceService: AutomotiveEcosystemMaintenanceService;
  let adminService: AdminAutomotiveEcosystemService;

  const ownerId = randomUUID();
  const intruderId = randomUUID();
  const adminId = randomUUID();
  let vehicleId: string;
  let documentId: string;
  let inspectionRequestId: string;
  let warrantyId: string;
  let claimId: string;

  beforeAll(async () => {
    prisma = new PrismaService();
    await prisma.$connect();
    activityService = new AutomotiveActivityService(prisma);
    purchaseService = new AutomotivePurchaseService(prisma, activityService);
    maintenanceService = new AutomotiveEcosystemMaintenanceService(prisma);
    adminService = new AdminAutomotiveEcosystemService(prisma, activityService);
  });

  afterAll(async () => {
    // Clean up all isolated test records cleanly
    if (claimId) {
      await prisma.vehicleWarrantyClaim.deleteMany({ where: { id: claimId } });
    }
    if (warrantyId) {
      await prisma.vehicleWarranty.deleteMany({ where: { id: warrantyId } });
    }
    if (inspectionRequestId) {
      await prisma.vehicleInspectionRequest.deleteMany({ where: { id: inspectionRequestId } });
    }
    if (documentId) {
      await prisma.vehicleDocument.deleteMany({ where: { id: documentId } });
    }
    if (vehicleId) {
      await prisma.garageVehicle.deleteMany({ where: { id: vehicleId } });
    }
    await prisma.automotiveSearchHistory.deleteMany({ where: { userId: ownerId } });
    await prisma.automotiveComparisonSet.deleteMany({ where: { userId: ownerId } });
    await prisma.$disconnect();
  });

  it('E2E 1: Search history record -> list -> clear on real PostgreSQL', async () => {
    const rec = await activityService.recordSearchHistory(ownerId, {
      queryText: 'Toyota Corolla 2023',
      filtersJson: { make: 'Toyota', yearMin: 2022 },
      resultCount: 5,
    });
    expect(rec.id).toBeDefined();

    const list = await activityService.listSearchHistory(ownerId);
    expect(list.items.some((i) => i.id === rec.id)).toBe(true);

    const cleared = await activityService.clearSearchHistory(ownerId);
    expect(cleared.clearedCount).toBeGreaterThanOrEqual(1);
  });

  it('E2E 2: My Garage vehicle -> Private Document -> Signed URL + IDOR rejection + AuditLog', async () => {
    const vehicle = await prisma.garageVehicle.create({
      data: {
        ownerUserId: ownerId,
        make: 'BMW',
        model: '320i',
        year: 2024,
        plateNumber: 'TEST-999',
        vin: 'WBA320ITEST123456',
      },
    });
    vehicleId = vehicle.id;

    const doc = await prisma.vehicleDocument.create({
      data: {
        vehicleId: vehicle.id,
        ownerUserId: ownerId,
        documentType: VehicleDocumentType.LICENSE,
        title: 'Car License 2026',
        fileUrl: 'https://storage.local/private/license-test.pdf',
        isShareable: false,
      },
    });
    documentId = doc.id;

    // Security / IDOR: intruder must be blocked
    await expect(
      purchaseService.issueSignedDocumentUrl(intruderId, doc.id),
    ).rejects.toThrow(ForbiddenException);

    // Owner succeeds & audit log is persisted in PostgreSQL
    const signed = await purchaseService.issueSignedDocumentUrl(ownerId, doc.id);
    expect(signed.signedUrl).toContain('sig=');

    const logs = await purchaseService.getDocumentAuditLogs(ownerId, doc.id);
    expect(logs.items.length).toBeGreaterThanOrEqual(1);
    expect(logs.items[0].action).toBe('SIGNED_URL_ISSUED');
  });

  it('E2E 3: Vehicle Inspection Request -> Admin Audited Report Submission -> Locked Report', async () => {
    const req = await purchaseService.createInspectionRequest(ownerId, {
      vehicleId,
      centerName: 'ProCheck Cairo',
      inspectionType: 'COMPREHENSIVE',
      notes: 'Pre-sale full check',
    });
    inspectionRequestId = req.id;

    // Admin cannot submit without auditReason
    await expect(
      adminService.submitInspectionReport(adminId, req.id, {
        issuerCenterName: 'ProCheck Cairo',
        overallScore: 92,
        auditReason: '',
      }),
    ).rejects.toThrow(BadRequestException);

    // Admin submits with valid auditReason
    const report = await adminService.submitInspectionReport(adminId, req.id, {
      issuerCenterName: 'ProCheck Cairo',
      overallScore: 92,
      overallSummary: 'Excellent engine and transmission',
      estimatedRepairCost: 1500,
      auditReason: 'Verified center report upload',
    });
    expect(report.isLocked).toBe(true);

    const fetched = await purchaseService.getInspection(ownerId, req.id);
    expect(fetched.status).toBe('COMPLETED');
    expect(fetched.report?.overallScore).toBe(92);
  });

  it('E2E 4: Warranty -> Warranty Claim -> Admin Review -> Persisted Decision', async () => {
    const now = new Date();
    const nextYear = new Date(now.getTime() + 365 * 86400 * 1000);

    const warranty = await maintenanceService.createWarranty(ownerId, {
      vehicleId,
      warrantyType: VehicleWarrantyType.ORIGINAL_VEHICLE,
      providerName: 'BMW Egypt',
      title: 'Factory 3-Year Warranty',
      startsAt: now.toISOString(),
      expiresAt: nextYear.toISOString(),
      coverageScope: 'Engine, Transmission, Electrical',
    });
    warrantyId = warranty.id;

    const claim = await maintenanceService.createWarrantyClaim(ownerId, {
      warrantyId: warranty.id,
      issueSummary: 'AC Compressor noise',
      issueDescription: 'Intermittent knocking sound from AC compressor',
      claimedAmount: 12000,
    });
    claimId = claim.id;
    expect(claim.status).toBe(VehicleWarrantyClaimStatus.SUBMITTED);

    const reviewed = await adminService.reviewWarrantyClaim(adminId, claim.id, {
      status: VehicleWarrantyClaimStatus.APPROVED,
      approvedAmount: 11500,
      reviewerNotes: 'Covered under factory warranty terms',
    });
    expect(reviewed.status).toBe(VehicleWarrantyClaimStatus.APPROVED);
    expect(reviewed.reviewedByAdminId).toBe(adminId);
  });
});
