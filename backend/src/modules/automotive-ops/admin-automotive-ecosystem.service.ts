import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import {
  VehicleInspectionStatus,
  VehicleWarrantyClaimStatus,
} from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { AutomotiveActivityService } from './automotive-activity.service';

export const AUTOMOTIVE_RBAC_PERMISSIONS = [
  'automotive.vehicles.read',
  'automotive.vehicles.manage',
  'automotive.inspections.read',
  'automotive.inspections.review',
  'automotive.appointments.manage',
  'automotive.maintenance.read',
  'automotive.estimates.manage',
  'automotive.repairs.approve',
  'automotive.warranties.manage',
  'automotive.claims.review',
  'automotive.documents.access',
  'automotive.reports.read',
  'automotive.settings.manage',
] as const;

@Injectable()
export class AdminAutomotiveEcosystemService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly activityService: AutomotiveActivityService,
  ) {}

  private async logAdminAction(
    adminId: string,
    action: string,
    entityType: string,
    entityId: string,
    reason?: string,
    metadata?: Record<string, any>,
  ) {
    const isUuid =
      /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(entityId);
    await this.prisma.auditLog.create({
      data: {
        actorId: adminId,
        actorType: 'staff',
        action,
        targetEntity: entityType,
        targetId: isUuid ? entityId : null,
        diffPayload: {
          entityId,
          reason: reason ?? null,
          ...(metadata ?? {}),
        },
      },
    });
  }

  async getOverview() {
    const [
      vehiclesCount,
      inquiriesCount,
      inspectionsCount,
      appointmentsCount,
      maintenanceRequestsCount,
      invoicesCount,
      warrantiesCount,
      openClaimsCount,
    ] = await Promise.all([
      this.prisma.garageVehicle.count({ where: { isArchived: false } }),
      this.prisma.carInquiry.count(),
      this.prisma.vehicleInspectionRequest.count(),
      this.prisma.vehicleViewingAppointment.count(),
      this.prisma.maintenanceRequest.count(),
      this.prisma.maintenanceInvoice.count(),
      this.prisma.vehicleWarranty.count({ where: { isActive: true } }),
      this.prisma.vehicleWarrantyClaim.count({
        where: { status: { in: [VehicleWarrantyClaimStatus.SUBMITTED, VehicleWarrantyClaimStatus.UNDER_REVIEW] } },
      }),
    ]);

    return {
      vehiclesCount,
      inquiriesCount,
      inspectionsCount,
      appointmentsCount,
      maintenanceRequestsCount,
      invoicesCount,
      warrantiesCount,
      openClaimsCount,
    };
  }

  async listVehicles(page = 1, limit = 20) {
    const take = Math.min(50, Math.max(1, limit));
    const skip = (Math.max(1, page) - 1) * take;
    const [items, total] = await Promise.all([
      this.prisma.garageVehicle.findMany({
        orderBy: { createdAt: 'desc' },
        skip,
        take,
      }),
      this.prisma.garageVehicle.count(),
    ]);
    return { items, total, page, limit: take };
  }

  async listInquiries(page = 1, limit = 20) {
    const take = Math.min(50, Math.max(1, limit));
    const skip = (Math.max(1, page) - 1) * take;
    const [items, total] = await Promise.all([
      this.prisma.carInquiry.findMany({ orderBy: { createdAt: 'desc' }, skip, take }),
      this.prisma.carInquiry.count(),
    ]);
    return {
      items: items.map((i) => ({ ...i, offeredPrice: i.offeredPrice ? Number(i.offeredPrice) : null })),
      total,
      page,
      limit: take,
    };
  }

  async listInspections(page = 1, limit = 20) {
    const take = Math.min(50, Math.max(1, limit));
    const skip = (Math.max(1, page) - 1) * take;
    const [items, total] = await Promise.all([
      this.prisma.vehicleInspectionRequest.findMany({
        include: { report: true },
        orderBy: { createdAt: 'desc' },
        skip,
        take,
      }),
      this.prisma.vehicleInspectionRequest.count(),
    ]);
    return { items, total, page, limit: take };
  }

  async submitInspectionReport(
    adminId: string,
    requestId: string,
    dto: {
      issuerCenterName: string;
      inspectorName?: string;
      overallScore?: number;
      overallSummary?: string;
      engineCondition?: Record<string, any>;
      transmissionCondition?: Record<string, any>;
      bodyCondition?: Record<string, any>;
      suspensionBrakes?: Record<string, any>;
      paintAccidents?: Record<string, any>;
      defects?: any[];
      recommendations?: string;
      estimatedRepairCost?: number;
      photoUrls?: string[];
      pdfUrl?: string;
      auditReason: string;
    },
  ) {
    if (!dto.auditReason?.trim()) {
      throw new BadRequestException('Audit reason is required for administrative inspection report actions');
    }
    const req = await this.prisma.vehicleInspectionRequest.findUnique({
      where: { id: requestId },
      include: { report: true },
    });
    if (!req) throw new NotFoundException('Inspection request not found');

    const report = await this.prisma.vehicleInspectionReport.upsert({
      where: { inspectionRequestId: requestId },
      create: {
        inspectionRequestId: requestId,
        issuerCenterName: dto.issuerCenterName,
        inspectorName: dto.inspectorName ?? null,
        overallScore: dto.overallScore ?? null,
        overallSummary: dto.overallSummary ?? null,
        engineCondition: dto.engineCondition ?? {},
        transmissionCondition: dto.transmissionCondition ?? {},
        bodyCondition: dto.bodyCondition ?? {},
        suspensionBrakes: dto.suspensionBrakes ?? {},
        paintAccidents: dto.paintAccidents ?? {},
        defects: dto.defects ?? [],
        recommendations: dto.recommendations ?? null,
        estimatedRepairCost: dto.estimatedRepairCost ?? null,
        photoUrls: dto.photoUrls ?? [],
        pdfUrl: dto.pdfUrl ?? null,
        isLocked: true,
      },
      update: {
        issuerCenterName: dto.issuerCenterName,
        inspectorName: dto.inspectorName ?? null,
        overallScore: dto.overallScore ?? null,
        overallSummary: dto.overallSummary ?? null,
        engineCondition: dto.engineCondition ?? {},
        transmissionCondition: dto.transmissionCondition ?? {},
        bodyCondition: dto.bodyCondition ?? {},
        suspensionBrakes: dto.suspensionBrakes ?? {},
        paintAccidents: dto.paintAccidents ?? {},
        defects: dto.defects ?? [],
        recommendations: dto.recommendations ?? null,
        estimatedRepairCost: dto.estimatedRepairCost ?? null,
        photoUrls: dto.photoUrls ?? [],
        pdfUrl: dto.pdfUrl ?? null,
      },
    });

    await this.prisma.vehicleInspectionRequest.update({
      where: { id: requestId },
      data: { status: VehicleInspectionStatus.COMPLETED },
    });

    await this.logAdminAction(
      adminId,
      req.report ? 'INSPECTION_REPORT_ADMIN_OVERRIDE' : 'INSPECTION_REPORT_ISSUED',
      'VehicleInspectionReport',
      report.id,
      dto.auditReason,
      { requestId },
    );

    try {
      await this.prisma.notification.create({
        data: {
          userId: req.requesterUserId,
          type: 'INSPECTION_REPORT_READY',
          category: 'TRANSACTIONAL',
          priority: 'HIGH',
          sectionSlug: 'cars',
          title: 'تقرير فحص السيارة جاهز',
          body: `تم إصدار تقرير الفحص للطلب ${req.reference} من ${dto.issuerCenterName}.`,
          actionUrl: '/cars/inspections',
          idempotencyKey: `insp_report_${report.id}`,
          payload: { inspectionRequestId: requestId, reportId: report.id },
        },
      });
    } catch (err: any) {
      if (err?.code !== 'P2002' && err?.code !== 'P2003') throw err;
    }

    return report;
  }

  async listAppointments(page = 1, limit = 20) {
    const take = Math.min(50, Math.max(1, limit));
    const skip = (Math.max(1, page) - 1) * take;
    const [items, total] = await Promise.all([
      this.prisma.vehicleViewingAppointment.findMany({ orderBy: { scheduledAt: 'desc' }, skip, take }),
      this.prisma.vehicleViewingAppointment.count(),
    ]);
    return { items, total, page, limit: take };
  }

  async listMaintenanceRequests(page = 1, limit = 20) {
    const take = Math.min(50, Math.max(1, limit));
    const skip = (Math.max(1, page) - 1) * take;
    const [items, total] = await Promise.all([
      this.prisma.maintenanceRequest.findMany({
        include: { vehicle: { select: { id: true, make: true, model: true, year: true } } },
        orderBy: { createdAt: 'desc' },
        skip,
        take,
      }),
      this.prisma.maintenanceRequest.count(),
    ]);
    return { items, total, page, limit: take };
  }

  async listInvoices(page = 1, limit = 20) {
    const take = Math.min(50, Math.max(1, limit));
    const skip = (Math.max(1, page) - 1) * take;
    const [items, total] = await Promise.all([
      this.prisma.maintenanceInvoice.findMany({ orderBy: { createdAt: 'desc' }, skip, take }),
      this.prisma.maintenanceInvoice.count(),
    ]);
    return {
      items: items.map((i) => ({ ...i, totalAmount: Number(i.totalAmount) })),
      total,
      page,
      limit: take,
    };
  }

  async listWarranties(page = 1, limit = 20) {
    const take = Math.min(50, Math.max(1, limit));
    const skip = (Math.max(1, page) - 1) * take;
    const [items, total] = await Promise.all([
      this.prisma.vehicleWarranty.findMany({
        include: { vehicle: { select: { id: true, make: true, model: true, year: true } } },
        orderBy: { createdAt: 'desc' },
        skip,
        take,
      }),
      this.prisma.vehicleWarranty.count(),
    ]);
    return { items, total, page, limit: take };
  }

  async listWarrantyClaims(page = 1, limit = 20) {
    const take = Math.min(50, Math.max(1, limit));
    const skip = (Math.max(1, page) - 1) * take;
    const [items, total] = await Promise.all([
      this.prisma.vehicleWarrantyClaim.findMany({
        include: { warranty: { select: { id: true, title: true, providerName: true } } },
        orderBy: { createdAt: 'desc' },
        skip,
        take,
      }),
      this.prisma.vehicleWarrantyClaim.count(),
    ]);
    return {
      items: items.map((c) => ({
        ...c,
        claimedAmount: c.claimedAmount ? Number(c.claimedAmount) : null,
        approvedAmount: c.approvedAmount ? Number(c.approvedAmount) : null,
      })),
      total,
      page,
      limit: take,
    };
  }

  async reviewWarrantyClaim(
    adminId: string,
    claimId: string,
    dto: { status: VehicleWarrantyClaimStatus; approvedAmount?: number; reviewerNotes: string },
  ) {
    if (!dto.reviewerNotes?.trim()) {
      throw new BadRequestException('Reviewer notes are required for audit trail');
    }
    const claim = await this.prisma.vehicleWarrantyClaim.findUnique({ where: { id: claimId } });
    if (!claim) throw new NotFoundException('Warranty claim not found');

    const updated = await this.prisma.vehicleWarrantyClaim.update({
      where: { id: claimId },
      data: {
        status: dto.status,
        approvedAmount: dto.approvedAmount ?? claim.approvedAmount,
        reviewerNotes: dto.reviewerNotes.trim(),
        reviewedByAdminId: adminId,
        reviewedAt: new Date(),
      },
    });

    await this.logAdminAction(
      adminId,
      'WARRANTY_CLAIM_REVIEWED',
      'VehicleWarrantyClaim',
      claimId,
      dto.reviewerNotes,
      { status: dto.status, approvedAmount: dto.approvedAmount ?? null },
    );

    return updated;
  }

  async getConfig() {
    return this.activityService.getAutomotiveConfig();
  }

  async updateConfig(adminId: string, configPatch: Record<string, any>, reason?: string) {
    const current = await this.activityService.getAutomotiveConfig();
    const merged = { ...current, ...configPatch };

    const existing = await this.prisma.platformSetting.findFirst({
      where: { key: 'automotive.config' },
    });
    if (existing) {
      await this.prisma.platformSetting.update({
        where: { key: 'automotive.config' },
        data: { value: merged as any },
      });
    } else {
      await this.prisma.platformSetting.create({
        data: {
          key: 'automotive.config',
          value: merged as any,
          description: 'Automotive & Maintenance Ecosystem configuration',
        } as any,
      });
    }

    await this.logAdminAction(
      adminId,
      'AUTOMOTIVE_CONFIG_UPDATED',
      'PlatformSetting',
      'automotive.config',
      reason ?? 'Updated automotive configuration',
      { keys: Object.keys(configPatch) },
    );

    return merged;
  }

  getRbacCatalog() {
    return { permissions: AUTOMOTIVE_RBAC_PERMISSIONS };
  }

  async getCarsAnalytics() {
    const carsCats = await this.prisma.category.findMany({
      where: {
        OR: [
          { slug: { contains: 'car' } },
          { slug: { contains: 'auto' } },
        ],
      },
      select: { id: true },
    });
    const catIds = carsCats.map((c) => c.id);

    const [
      totalCarListings,
      activeCarListings,
      viewsAgg,
      totalInquiries,
      convertedInquiries,
      totalViewingAppointments,
      completedViewings,
      topSellerGroups,
    ] = await Promise.all([
      catIds.length
        ? this.prisma.listing.count({
            where: { categoryId: { in: catIds }, deletedAt: null },
          })
        : Promise.resolve(0),
      catIds.length
        ? this.prisma.listing.count({
            where: {
              categoryId: { in: catIds },
              moderationStatus: 'approved',
              publicationStatus: 'published',
              deletedAt: null,
            },
          })
        : Promise.resolve(0),
      catIds.length
        ? this.prisma.listing.aggregate({
            where: { categoryId: { in: catIds }, deletedAt: null },
            _sum: { viewsCount: true },
          })
        : Promise.resolve({ _sum: { viewsCount: 0 } }),
      this.prisma.carInquiry.count(),
      this.prisma.carInquiry.count({ where: { status: 'CONVERTED' } }),
      this.prisma.vehicleViewingAppointment.count(),
      this.prisma.vehicleViewingAppointment.count({
        where: { status: 'COMPLETED' },
      }),
      catIds.length
        ? this.prisma.listing.groupBy({
            by: ['accountId'],
            where: {
              categoryId: { in: catIds },
              moderationStatus: 'approved',
              publicationStatus: 'published',
              deletedAt: null,
            },
            _count: { _all: true },
            orderBy: { accountId: 'asc' },
            take: 10,
          })
        : Promise.resolve([]),
    ]);

    const accountIds = topSellerGroups.map((g) => g.accountId);
    const accounts = accountIds.length
      ? await this.prisma.account.findMany({
          where: { id: { in: accountIds } },
          select: { id: true, displayName: true },
        })
      : [];
    const nameById = new Map(accounts.map((a) => [a.id, a.displayName]));

    const conversionRatePercent =
      totalInquiries > 0
        ? Number(((convertedInquiries / totalInquiries) * 100).toFixed(2))
        : 0;

    return {
      totalCarListings,
      activeCarListings,
      totalViews: viewsAgg._sum.viewsCount ?? 0,
      totalInquiries,
      convertedInquiries,
      conversionRatePercent,
      totalViewingAppointments,
      completedViewings,
      topSellers: topSellerGroups.map((g) => ({
        accountId: g.accountId,
        displayName: nameById.get(g.accountId) ?? 'Seller',
        activeListings: g._count._all,
      })),
    };
  }
}
