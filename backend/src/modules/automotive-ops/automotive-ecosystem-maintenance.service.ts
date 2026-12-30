import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { randomBytes } from 'crypto';
import {
  MaintenanceInvoiceStatus,
  VehicleHistoryRecordType,
  VehicleWarrantyClaimStatus,
  VehicleWarrantyType,
} from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';

@Injectable()
export class AutomotiveEcosystemMaintenanceService {
  constructor(private readonly prisma: PrismaService) {}

  private genRef(prefix: string): string {
    return `${prefix}-${Date.now().toString(36).toUpperCase()}-${randomBytes(2).toString('hex').toUpperCase()}`;
  }

  // ── Page 10: Maintenance Invoices ─────────────────────────────────────────

  async listInvoices(
    userId: string,
    query: { vehicleId?: string; status?: MaintenanceInvoiceStatus; page?: number; limit?: number },
  ) {
    const page = Math.max(1, Number(query.page) || 1);
    const limit = Math.min(50, Math.max(1, Number(query.limit) || 20));
    const skip = (page - 1) * limit;

    const where = {
      buyerUserId: userId,
      ...(query.vehicleId ? { vehicleId: query.vehicleId } : {}),
      ...(query.status ? { status: query.status } : {}),
    };

    const [items, total] = await Promise.all([
      this.prisma.maintenanceInvoice.findMany({
        where,
        include: { vehicle: { select: { id: true, make: true, model: true, year: true } } },
        orderBy: { createdAt: 'desc' },
        skip,
        take: limit,
      }),
      this.prisma.maintenanceInvoice.count({ where }),
    ]);

    return {
      items: items.map((inv) => this.serializeInvoice(inv)),
      total,
      page,
      limit,
    };
  }

  async getInvoice(userId: string, id: string) {
    const inv = await this.prisma.maintenanceInvoice.findUnique({
      where: { id },
      include: { vehicle: { select: { id: true, make: true, model: true, year: true, plateNumber: true } } },
    });
    if (!inv) throw new NotFoundException('Invoice not found');
    if (inv.buyerUserId !== userId && inv.providerAccountId !== userId) {
      throw new ForbiddenException('Not authorized to view this invoice');
    }
    return this.serializeInvoice(inv);
  }

  async createInvoiceFromWorkOrder(userId: string, workOrderId: string) {
    const wo = await this.prisma.repairWorkOrder.findUnique({
      where: { id: workOrderId },
      include: { quotation: { include: { items: true } } },
    });
    if (!wo) throw new NotFoundException('Work order not found');
    if (wo.buyerUserId !== userId) {
      const hasProviderAccess = await this.prisma.account.findFirst({
        where: {
          id: wo.providerAccountId,
          OR: [{ ownerUserId: userId }, { members: { some: { userId } } }],
        },
        select: { id: true },
      });
      if (!hasProviderAccess) {
        throw new ForbiddenException('Not authorized');
      }
    }

    const existing = await this.prisma.maintenanceInvoice.findFirst({
      where: { workOrderId: wo.id },
    });
    if (existing) return this.serializeInvoice(existing);

    const partsSubtotal = Number(wo.quotation?.partsTotal ?? 0);
    const laborSubtotal = Number(wo.quotation?.laborCost ?? 0);
    const taxAmount = Number(wo.quotation?.taxAmount ?? 0);
    const totalAmount = Number(wo.finalAmount ?? wo.authorizedAmount);
    const feesAmount = Math.max(0, totalAmount - partsSubtotal - laborSubtotal - taxAmount);

    const lineItems = (wo.quotation?.items ?? []).map((it) => ({
      itemType: it.itemType,
      name: it.name,
      partNumber: it.partNumber,
      quantity: Number(it.quantity),
      unitPrice: Number(it.unitPrice),
      lineTotal: Number(it.lineTotal),
    }));

    const inv = await this.prisma.maintenanceInvoice.create({
      data: {
        invoiceNumber: this.genRef('MINV'),
        workOrderId: wo.id,
        quotationId: wo.quotationId,
        vehicleId: wo.vehicleId,
        buyerUserId: wo.buyerUserId,
        providerAccountId: wo.providerAccountId,
        status: MaintenanceInvoiceStatus.ISSUED,
        partsSubtotal,
        laborSubtotal,
        taxAmount,
        feesAmount,
        totalAmount,
        currency: wo.currency || 'EGP',
        lineItems,
        paymentIntentId: wo.transactionPaymentId ?? null,
      },
    });

    return this.serializeInvoice(inv);
  }

  private serializeInvoice(inv: any) {
    return {
      ...inv,
      partsSubtotal: Number(inv.partsSubtotal),
      laborSubtotal: Number(inv.laborSubtotal),
      taxAmount: Number(inv.taxAmount),
      feesAmount: Number(inv.feesAmount),
      totalAmount: Number(inv.totalAmount),
    };
  }

  // ── Page 12: Warranties & Claims + Separated Repair History ───────────────

  async listWarranties(userId: string, vehicleId?: string) {
    const items = await this.prisma.vehicleWarranty.findMany({
      where: {
        ownerUserId: userId,
        ...(vehicleId ? { vehicleId } : {}),
      },
      include: {
        vehicle: { select: { id: true, make: true, model: true, year: true } },
        claims: { orderBy: { createdAt: 'desc' } },
      },
      orderBy: { expiresAt: 'asc' },
    });

    const now = Date.now();
    const soon = now + 30 * 86400 * 1000;
    return {
      items: items.map((w) => {
        const exp = w.expiresAt.getTime();
        const expiryAlert = exp < now ? 'EXPIRED' : exp <= soon ? 'EXPIRING_SOON' : 'ACTIVE';
        return {
          ...w,
          expiryAlert,
          claims: w.claims.map((c) => ({
            ...c,
            claimedAmount: c.claimedAmount ? Number(c.claimedAmount) : null,
            approvedAmount: c.approvedAmount ? Number(c.approvedAmount) : null,
          })),
        };
      }),
    };
  }

  async createWarranty(
    userId: string,
    dto: {
      vehicleId: string;
      warrantyType: VehicleWarrantyType;
      providerName: string;
      providerAccountId?: string;
      title: string;
      startsAt: string;
      expiresAt: string;
      coverageScope: string;
      exclusions?: string;
      claimConditions?: string;
      documentUrls?: string[];
    },
  ) {
    const veh = await this.prisma.garageVehicle.findFirst({
      where: { id: dto.vehicleId, ownerUserId: userId },
    });
    if (!veh) throw new ForbiddenException('Vehicle not found or not owned by user');

    const starts = new Date(dto.startsAt);
    const expires = new Date(dto.expiresAt);
    if (isNaN(starts.getTime()) || isNaN(expires.getTime()) || expires <= starts) {
      throw new BadRequestException('Invalid warranty start/expiry dates');
    }

    return this.prisma.vehicleWarranty.create({
      data: {
        vehicleId: dto.vehicleId,
        ownerUserId: userId,
        warrantyType: dto.warrantyType,
        providerName: dto.providerName.trim(),
        providerAccountId: dto.providerAccountId ?? null,
        title: dto.title.trim(),
        startsAt: starts,
        expiresAt: expires,
        coverageScope: dto.coverageScope.trim(),
        exclusions: dto.exclusions?.trim() || null,
        claimConditions: dto.claimConditions?.trim() || null,
        documentUrls: dto.documentUrls ?? [],
      },
    });
  }

  async listWarrantyClaims(userId: string, status?: VehicleWarrantyClaimStatus) {
    const items = await this.prisma.vehicleWarrantyClaim.findMany({
      where: {
        ownerUserId: userId,
        ...(status ? { status } : {}),
      },
      include: {
        warranty: { select: { id: true, title: true, warrantyType: true, providerName: true } },
      },
      orderBy: { createdAt: 'desc' },
    });

    return {
      items: items.map((c) => ({
        ...c,
        claimedAmount: c.claimedAmount ? Number(c.claimedAmount) : null,
        approvedAmount: c.approvedAmount ? Number(c.approvedAmount) : null,
      })),
    };
  }

  async createWarrantyClaim(
    userId: string,
    dto: {
      warrantyId: string;
      issueSummary: string;
      issueDescription: string;
      claimedAmount?: number;
      attachmentUrls?: string[];
    },
  ) {
    const warranty = await this.prisma.vehicleWarranty.findUnique({
      where: { id: dto.warrantyId },
    });
    if (!warranty) throw new NotFoundException('Warranty not found');
    if (warranty.ownerUserId !== userId) throw new ForbiddenException('Not authorized');
    if (warranty.expiresAt.getTime() < Date.now()) {
      throw new BadRequestException('Cannot submit claim on an expired warranty');
    }

    const claim = await this.prisma.vehicleWarrantyClaim.create({
      data: {
        claimNumber: this.genRef('WCLM'),
        warrantyId: warranty.id,
        vehicleId: warranty.vehicleId,
        ownerUserId: userId,
        status: VehicleWarrantyClaimStatus.SUBMITTED,
        issueSummary: dto.issueSummary.trim(),
        issueDescription: dto.issueDescription.trim(),
        claimedAmount: dto.claimedAmount ?? null,
        attachmentUrls: dto.attachmentUrls ?? [],
      },
    });

    return {
      ...claim,
      claimedAmount: claim.claimedAmount ? Number(claim.claimedAmount) : null,
      approvedAmount: claim.approvedAmount ? Number(claim.approvedAmount) : null,
    };
  }

  async listRepairHistory(userId: string, vehicleId?: string) {
    const repairTypes: VehicleHistoryRecordType[] = [
      VehicleHistoryRecordType.REPAIR,
      VehicleHistoryRecordType.FAULT_REPORT,
      VehicleHistoryRecordType.WARRANTY_CLAIM,
      VehicleHistoryRecordType.PARTS_REPLACEMENT,
    ];

    const records = await this.prisma.vehicleHistoryRecord.findMany({
      where: {
        ownerUserId: userId,
        recordType: { in: repairTypes },
        ...(vehicleId ? { vehicleId } : {}),
      },
      include: {
        vehicle: { select: { id: true, make: true, model: true, year: true } },
      },
      orderBy: { occurredAt: 'desc' },
      take: 100,
    });

    return {
      items: records.map((r) => ({
        ...r,
        costAmount: r.costAmount ? Number(r.costAmount) : null,
        isWarrantyCovered: r.recordType === VehicleHistoryRecordType.WARRANTY_CLAIM,
      })),
    };
  }
}
