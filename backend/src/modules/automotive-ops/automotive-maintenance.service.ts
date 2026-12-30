import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  MaintenanceQuotationStage,
  MaintenanceQuotationStatus,
  MaintenanceRequestStatus,
  MaintenanceWorkflowStage,
  Prisma,
  RepairChangeOrderStatus,
  RepairWorkOrderStatus,
  VehicleHistoryRecordType,
  VehicleRecordTrustStatus,
} from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import { AutomotiveGarageService } from './automotive-garage.service';
import {
  AUTOMOTIVE_ACTIVITY_SLUGS,
  AutomotiveWorkspaceService,
} from './automotive-workspace.service';

export interface CreateMaintenanceRequestDto {
  vehicleId: string;
  problemType: string;
  specialty: string;
  description: string;
  attachmentUrls?: string[];
  latitude?: number;
  longitude?: number;
  locationAddress?: string;
  preferredDate?: string;
  targetProviderIds?: string[];
  idempotencyKey?: string;
}

export interface QuotationItemInput {
  itemType?: 'PART' | 'LABOR' | 'FEE';
  name: string;
  partNumber?: string;
  quantity: number;
  unitPrice: number;
  warranty?: string;
  notes?: string;
}

export interface SubmitQuotationDto {
  providerAccountId: string;
  branchId?: string;
  stage?: MaintenanceQuotationStage;
  preliminaryDiagnosis?: string;
  workDescription: string;
  laborCost?: number;
  taxAmount?: number;
  currency?: string;
  estimatedDurationHrs?: number;
  validUntil: string;
  termsAndExclusions?: string;
  warrantyTerms?: string;
  items: QuotationItemInput[];
}

export interface CounterOfferDto {
  proposedTotal?: number;
  notes: string;
  items?: QuotationItemInput[];
  laborCost?: number;
  taxAmount?: number;
}

export interface RequestChangeOrderDto {
  description: string;
  additionalParts?: Array<Record<string, unknown>>;
  additionalAmount: number;
}

const MAINTENANCE_PROVIDER_ACTIVITIES = [
  AUTOMOTIVE_ACTIVITY_SLUGS.MAINTENANCE_CENTER,
  AUTOMOTIVE_ACTIVITY_SLUGS.MOBILE_MAINTENANCE,
  AUTOMOTIVE_ACTIVITY_SLUGS.INSPECTION_CENTER,
  AUTOMOTIVE_ACTIVITY_SLUGS.SPARE_PARTS_PROVIDER,
];

@Injectable()
export class AutomotiveMaintenanceService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly garageService: AutomotiveGarageService,
    private readonly workspaceService: AutomotiveWorkspaceService,
  ) {}

  private generateRef(prefix: string): string {
    const rand = Math.random().toString(36).slice(2, 8).toUpperCase();
    return `${prefix}-${Date.now().toString().slice(-6)}-${rand}`;
  }

  private computeTotals(
    items: QuotationItemInput[],
    laborCostInput = 0,
    taxAmountInput = 0,
  ) {
    if (!items || items.length === 0) {
      throw new BadRequestException('At least one quotation line item is required');
    }
    if (laborCostInput < 0 || taxAmountInput < 0) {
      throw new BadRequestException('Labor cost and tax amount cannot be negative');
    }

    let partsTotal = 0;
    const normalizedItems = items.map((item) => {
      if (!item.name?.trim()) {
        throw new BadRequestException('Quotation item name is required');
      }
      if (item.quantity <= 0 || item.unitPrice < 0) {
        throw new BadRequestException('Invalid item quantity or unit price');
      }
      const lineTotal = Number((item.quantity * item.unitPrice).toFixed(2));
      partsTotal += lineTotal;
      return {
        itemType: item.itemType ?? 'PART',
        name: item.name.trim(),
        partNumber: item.partNumber?.trim() ?? null,
        quantity: new Prisma.Decimal(item.quantity),
        unitPrice: new Prisma.Decimal(item.unitPrice),
        lineTotal: new Prisma.Decimal(lineTotal),
        warranty: item.warranty?.trim() ?? null,
        notes: item.notes?.trim() ?? null,
      };
    });

    const totalAmount = Number((partsTotal + laborCostInput + taxAmountInput).toFixed(2));
    return {
      normalizedItems,
      partsTotal: new Prisma.Decimal(Number(partsTotal.toFixed(2))),
      laborCost: new Prisma.Decimal(Number(laborCostInput.toFixed(2))),
      taxAmount: new Prisma.Decimal(Number(taxAmountInput.toFixed(2))),
      totalAmount: new Prisma.Decimal(totalAmount),
    };
  }

  // ---------------------------------------------------------------------------
  // BUYER WORKFLOW — MAINTENANCE REQUESTS
  // ---------------------------------------------------------------------------

  async createMaintenanceRequest(buyerUserId: string, dto: CreateMaintenanceRequestDto) {
    if (dto.idempotencyKey) {
      const existing = await this.prisma.maintenanceRequest.findUnique({
        where: { idempotencyKey: dto.idempotencyKey },
      });
      if (existing) {
        if (existing.buyerUserId !== buyerUserId) {
          throw new ForbiddenException('Idempotency key belongs to another user');
        }
        return existing;
      }
    }

    await this.garageService.assertOwnership(buyerUserId, dto.vehicleId);
    if (!dto.problemType?.trim() || !dto.specialty?.trim() || !dto.description?.trim()) {
      throw new BadRequestException('problemType, specialty, and description are required');
    }

    return this.prisma.maintenanceRequest.create({
      data: {
        reference: this.generateRef('MREQ'),
        idempotencyKey: dto.idempotencyKey ?? null,
        buyerUserId,
        vehicleId: dto.vehicleId,
        problemType: dto.problemType.trim(),
        specialty: dto.specialty.trim(),
        description: dto.description.trim(),
        attachmentUrls: (dto.attachmentUrls ?? []) as Prisma.InputJsonValue,
        latitude: dto.latitude ?? null,
        longitude: dto.longitude ?? null,
        locationAddress: dto.locationAddress?.trim() ?? null,
        preferredDate: dto.preferredDate ? new Date(dto.preferredDate) : null,
        targetProviderIds: (dto.targetProviderIds ?? []) as Prisma.InputJsonValue,
      },
      include: {
        vehicle: {
          select: { id: true, make: true, model: true, year: true, odometerKm: true },
        },
      },
    });
  }

  async listBuyerRequests(buyerUserId: string) {
    return this.prisma.maintenanceRequest.findMany({
      where: { buyerUserId },
      orderBy: { createdAt: 'desc' },
      include: {
        vehicle: {
          select: { id: true, make: true, model: true, year: true, plateNumber: true },
        },
        quotations: {
          orderBy: { createdAt: 'desc' },
          include: { items: true },
        },
      },
    });
  }

  async getBuyerRequestDetail(buyerUserId: string, requestId: string) {
    const req = await this.prisma.maintenanceRequest.findUnique({
      where: { id: requestId },
      include: {
        vehicle: true,
        quotations: {
          orderBy: { createdAt: 'desc' },
          include: {
            items: true,
            revisions: { orderBy: { version: 'desc' } },
          },
        },
        workOrders: {
          include: { changeOrders: { orderBy: { createdAt: 'desc' } } },
        },
      },
    });
    if (!req) {
      throw new NotFoundException('Maintenance request not found');
    }
    if (req.buyerUserId !== buyerUserId) {
      throw new ForbiddenException('You do not own this maintenance request');
    }
    return req;
  }

  // ---------------------------------------------------------------------------
  // PROVIDER WORKFLOW — INCOMING REQUESTS & QUOTATIONS
  // ---------------------------------------------------------------------------

  async listProviderIncomingRequests(providerUserId: string) {
    const ctx = await this.workspaceService.assertUserHasActivity(
      providerUserId,
      MAINTENANCE_PROVIDER_ACTIVITIES,
    );
    const providerAccountIds = ctx.activeActivities
      .map((a) => a.accountId)
      .filter((id): id is string => Boolean(id));

    return this.prisma.maintenanceRequest.findMany({
      where: {
        status: { in: [MaintenanceRequestStatus.OPEN, MaintenanceRequestStatus.QUOTED, MaintenanceRequestStatus.NEGOTIATING] },
      },
      orderBy: { createdAt: 'desc' },
      take: 50,
      include: {
        vehicle: {
          select: {
            id: true,
            make: true,
            model: true,
            year: true,
            fuelType: true,
            transmission: true,
            odometerKm: true,
            // VIN & plateNumber intentionally excluded without explicit VehicleAccessGrant
          },
        },
        quotations: {
          where: { providerAccountId: { in: providerAccountIds } },
          include: { items: true },
        },
      },
    });
  }

  async submitQuotation(
    providerUserId: string,
    requestId: string,
    dto: SubmitQuotationDto,
  ) {
    const ctx = await this.workspaceService.assertUserHasActivity(
      providerUserId,
      MAINTENANCE_PROVIDER_ACTIVITIES,
    );
    const ownsProviderAccount = ctx.activeActivities.some(
      (a) => a.accountId === dto.providerAccountId,
    );
    if (!ownsProviderAccount) {
      throw new ForbiddenException('You are not authorized for this provider account');
    }

    const request = await this.prisma.maintenanceRequest.findUnique({ where: { id: requestId } });
    if (!request) {
      throw new NotFoundException('Maintenance request not found');
    }
    if (
      request.status === MaintenanceRequestStatus.APPROVED ||
      request.status === MaintenanceRequestStatus.COMPLETED ||
      request.status === MaintenanceRequestStatus.CANCELLED
    ) {
      throw new ConflictException('Cannot submit quotation for a closed maintenance request');
    }

    const stage = dto.stage ?? MaintenanceQuotationStage.PRELIMINARY_ESTIMATE;
    if (stage === MaintenanceQuotationStage.APPROVED_QUOTATION) {
      throw new ForbiddenException('Providers cannot self-approve a quotation');
    }

    const totals = this.computeTotals(dto.items, dto.laborCost ?? 0, dto.taxAmount ?? 0);

    return this.prisma.$transaction(async (tx) => {
      const quotation = await tx.maintenanceQuotation.create({
        data: {
          quotationNumber: this.generateRef('MQUOT'),
          requestId,
          providerAccountId: dto.providerAccountId,
          branchId: dto.branchId ?? null,
          submittedByUserId: providerUserId,
          stage,
          status: MaintenanceQuotationStatus.SENT,
          version: 1,
          preliminaryDiagnosis: dto.preliminaryDiagnosis?.trim() ?? null,
          workDescription: dto.workDescription.trim(),
          partsTotal: totals.partsTotal,
          laborCost: totals.laborCost,
          taxAmount: totals.taxAmount,
          totalAmount: totals.totalAmount,
          currency: dto.currency ?? 'EGP',
          estimatedDurationHrs: dto.estimatedDurationHrs ?? null,
          validUntil: new Date(dto.validUntil),
          termsAndExclusions: dto.termsAndExclusions?.trim() ?? null,
          warrantyTerms: dto.warrantyTerms?.trim() ?? null,
          items: { create: totals.normalizedItems },
          revisions: {
            create: {
              version: 1,
              actorUserId: providerUserId,
              actorRole: 'PROVIDER',
              action: 'CREATED',
              proposedTotal: totals.totalAmount,
              notes: dto.preliminaryDiagnosis?.trim() ?? dto.workDescription.trim(),
              snapshot: {
                stage,
                totalAmount: totals.totalAmount.toString(),
                itemsCount: totals.normalizedItems.length,
              } as Prisma.InputJsonValue,
            },
          },
        },
        include: { items: true, revisions: true },
      });

      if (request.status === MaintenanceRequestStatus.OPEN) {
        await tx.maintenanceRequest.update({
          where: { id: requestId },
          data: { status: MaintenanceRequestStatus.QUOTED },
        });
      }

      return quotation;
    });
  }

  async counterOfferQuotation(
    actorUserId: string,
    actorRole: 'BUYER' | 'PROVIDER',
    quotationId: string,
    dto: CounterOfferDto,
  ) {
    const quotation = await this.prisma.maintenanceQuotation.findUnique({
      where: { id: quotationId },
      include: { request: true, items: true },
    });
    if (!quotation) {
      throw new NotFoundException('Quotation not found');
    }

    // Hard security rule: NEVER allow modifying an approved quotation retroactively
    if (
      quotation.status === MaintenanceQuotationStatus.ACCEPTED ||
      quotation.stage === MaintenanceQuotationStage.APPROVED_QUOTATION
    ) {
      throw new ConflictException('Approved quotations are immutable and cannot be modified');
    }

    if (actorRole === 'BUYER') {
      if (quotation.request.buyerUserId !== actorUserId) {
        throw new ForbiddenException('You do not own this maintenance request');
      }
    } else {
      const ctx = await this.workspaceService.assertUserHasActivity(
        actorUserId,
        MAINTENANCE_PROVIDER_ACTIVITIES,
      );
      if (!ctx.activeActivities.some((a) => a.accountId === quotation.providerAccountId)) {
        throw new ForbiddenException('You are not authorized for this provider quotation');
      }
    }

    const nextVersion = quotation.version + 1;

    return this.prisma.$transaction(async (tx) => {
      let updatedData: Prisma.MaintenanceQuotationUpdateInput = {
        version: nextVersion,
        status: MaintenanceQuotationStatus.COUNTER_OFFERED,
      };

      if (actorRole === 'PROVIDER' && dto.items && dto.items.length > 0) {
        const totals = this.computeTotals(
          dto.items,
          dto.laborCost ?? Number(quotation.laborCost),
          dto.taxAmount ?? Number(quotation.taxAmount),
        );
        await tx.maintenanceQuotationItem.deleteMany({ where: { quotationId } });
        updatedData = {
          ...updatedData,
          partsTotal: totals.partsTotal,
          laborCost: totals.laborCost,
          taxAmount: totals.taxAmount,
          totalAmount: totals.totalAmount,
          items: { create: totals.normalizedItems },
        };
      }

      const updated = await tx.maintenanceQuotation.update({
        where: { id: quotationId },
        data: {
          ...updatedData,
          revisions: {
            create: {
              version: nextVersion,
              actorUserId,
              actorRole,
              action: 'COUNTER_OFFER',
              proposedTotal:
                dto.proposedTotal !== undefined
                  ? new Prisma.Decimal(dto.proposedTotal)
                  : updatedData.totalAmount
                    ? (updatedData.totalAmount as Prisma.Decimal)
                    : quotation.totalAmount,
              notes: dto.notes,
              snapshot: {
                previousTotal: quotation.totalAmount.toString(),
                proposedTotal: dto.proposedTotal ?? quotation.totalAmount.toString(),
              } as Prisma.InputJsonValue,
            },
          },
        },
        include: { items: true, revisions: { orderBy: { version: 'desc' } } },
      });

      await tx.maintenanceRequest.update({
        where: { id: quotation.requestId },
        data: { status: MaintenanceRequestStatus.NEGOTIATING },
      });

      return updated;
    });
  }

  async acceptQuotation(buyerUserId: string, quotationId: string) {
    const quotation = await this.prisma.maintenanceQuotation.findUnique({
      where: { id: quotationId },
      include: { request: true, items: true },
    });
    if (!quotation) {
      throw new NotFoundException('Quotation not found');
    }
    if (quotation.request.buyerUserId !== buyerUserId) {
      throw new ForbiddenException('You do not own this maintenance request');
    }
    if (quotation.status === MaintenanceQuotationStatus.ACCEPTED) {
      throw new ConflictException('Quotation is already accepted');
    }
    if (quotation.validUntil < new Date()) {
      throw new BadRequestException('Quotation has expired');
    }

    const approvedAt = new Date();
    const approvedSnapshot = {
      quotationNumber: quotation.quotationNumber,
      version: quotation.version,
      workDescription: quotation.workDescription,
      partsTotal: quotation.partsTotal.toString(),
      laborCost: quotation.laborCost.toString(),
      taxAmount: quotation.taxAmount.toString(),
      totalAmount: quotation.totalAmount.toString(),
      currency: quotation.currency,
      warrantyTerms: quotation.warrantyTerms,
      items: quotation.items.map((i) => ({
        name: i.name,
        partNumber: i.partNumber,
        quantity: i.quantity.toString(),
        unitPrice: i.unitPrice.toString(),
        lineTotal: i.lineTotal.toString(),
      })),
    };

    return this.prisma.$transaction(async (tx) => {
      // Atomic guard: only one quotation can ever be approved for a request
      const reqClaim = await tx.maintenanceRequest.updateMany({
        where: {
          id: quotation.requestId,
          approvedQuotationId: null,
        },
        data: {
          status: MaintenanceRequestStatus.APPROVED,
          workflowStage: MaintenanceWorkflowStage.APPROVED,
          approvedQuotationId: quotationId,
        },
      });
      if (reqClaim.count === 0) {
        throw new ConflictException(
          'Another quotation has already been approved for this request',
        );
      }

      const accepted = await tx.maintenanceQuotation.update({
        where: { id: quotationId },
        data: {
          stage: MaintenanceQuotationStage.APPROVED_QUOTATION,
          status: MaintenanceQuotationStatus.ACCEPTED,
          approvedByUserId: buyerUserId,
          approvedAt,
          approvedSnapshot: approvedSnapshot as Prisma.InputJsonValue,
          revisions: {
            create: {
              version: quotation.version + 1,
              actorUserId: buyerUserId,
              actorRole: 'BUYER',
              action: 'ACCEPTED',
              proposedTotal: quotation.totalAmount,
              notes: 'Buyer accepted quotation',
              snapshot: approvedSnapshot as Prisma.InputJsonValue,
            },
          },
        },
      });

      // Supersede other competing quotations
      await tx.maintenanceQuotation.updateMany({
        where: {
          requestId: quotation.requestId,
          id: { not: quotationId },
          status: { in: [MaintenanceQuotationStatus.SENT, MaintenanceQuotationStatus.COUNTER_OFFERED] },
        },
        data: { status: MaintenanceQuotationStatus.SUPERSEDED },
      });

      const workOrder = await tx.repairWorkOrder.create({
        data: {
          workOrderNumber: this.generateRef('RWO'),
          requestId: quotation.requestId,
          quotationId,
          vehicleId: quotation.request.vehicleId,
          buyerUserId,
          providerAccountId: quotation.providerAccountId,
          branchId: quotation.branchId,
          status: RepairWorkOrderStatus.SCHEDULED,
          authorizedAmount: quotation.totalAmount,
          currency: quotation.currency,
          approvedByUserId: buyerUserId,
          approvedAt,
          approvedQuoteSnapshot: approvedSnapshot as Prisma.InputJsonValue,
        },
      });

      return { quotation: accepted, workOrder };
    });
  }

  async rejectQuotation(buyerUserId: string, quotationId: string, reason?: string) {
    const quotation = await this.prisma.maintenanceQuotation.findUnique({
      where: { id: quotationId },
      include: { request: true },
    });
    if (!quotation) {
      throw new NotFoundException('Quotation not found');
    }
    if (quotation.request.buyerUserId !== buyerUserId) {
      throw new ForbiddenException('You do not own this maintenance request');
    }
    if (quotation.status === MaintenanceQuotationStatus.ACCEPTED) {
      throw new ConflictException('Cannot reject an already accepted quotation');
    }

    return this.prisma.maintenanceQuotation.update({
      where: { id: quotationId },
      data: {
        status: MaintenanceQuotationStatus.REJECTED,
        rejectedReason: reason?.trim() ?? null,
        revisions: {
          create: {
            version: quotation.version + 1,
            actorUserId: buyerUserId,
            actorRole: 'BUYER',
            action: 'REJECTED',
            notes: reason?.trim() ?? 'Rejected by buyer',
          },
        },
      },
    });
  }

  // ---------------------------------------------------------------------------
  // REPAIR APPROVAL & WORK AUTHORIZATION WORKFLOW
  // ---------------------------------------------------------------------------

  async listBuyerWorkOrders(buyerUserId: string) {
    return this.prisma.repairWorkOrder.findMany({
      where: { buyerUserId },
      orderBy: { createdAt: 'desc' },
      include: {
        vehicle: { select: { id: true, make: true, model: true, year: true } },
        changeOrders: { orderBy: { createdAt: 'desc' } },
      },
    });
  }

  async listProviderWorkOrders(providerUserId: string) {
    const ctx = await this.workspaceService.assertUserHasActivity(
      providerUserId,
      MAINTENANCE_PROVIDER_ACTIVITIES,
    );
    const accountIds = ctx.activeActivities
      .map((a) => a.accountId)
      .filter((id): id is string => Boolean(id));

    return this.prisma.repairWorkOrder.findMany({
      where: { providerAccountId: { in: accountIds } },
      orderBy: { createdAt: 'desc' },
      include: {
        vehicle: { select: { id: true, make: true, model: true, year: true, odometerKm: true } },
        changeOrders: { orderBy: { createdAt: 'desc' } },
      },
    });
  }

  async submitDiagnostics(
    providerUserId: string,
    workOrderId: string,
    diagnosticReport: string,
    diagnosticAttachments: string[] = [],
  ) {
    const order = await this.assertProviderWorkOrderAccess(providerUserId, workOrderId);
    if (!diagnosticReport?.trim()) {
      throw new BadRequestException('Diagnostic report is required');
    }

    return this.prisma.repairWorkOrder.update({
      where: { id: order.id },
      data: {
        status: RepairWorkOrderStatus.AWAITING_APPROVAL,
        diagnosticReport: diagnosticReport.trim(),
        diagnosticAttachments: diagnosticAttachments as Prisma.InputJsonValue,
      },
    });
  }

  async approveWorkAuthorization(buyerUserId: string, workOrderId: string) {
    const order = await this.prisma.repairWorkOrder.findUnique({ where: { id: workOrderId } });
    if (!order) {
      throw new NotFoundException('Work order not found');
    }
    if (order.buyerUserId !== buyerUserId) {
      throw new ForbiddenException('You do not own this work order');
    }
    if (
      order.status !== RepairWorkOrderStatus.AWAITING_APPROVAL &&
      order.status !== RepairWorkOrderStatus.SCHEDULED
    ) {
      throw new ConflictException(`Work order cannot be approved from status ${order.status}`);
    }

    return this.prisma.repairWorkOrder.update({
      where: { id: workOrderId },
      data: {
        status: RepairWorkOrderStatus.APPROVED_FOR_WORK,
        approvedByUserId: buyerUserId,
        approvedAt: new Date(),
      },
    });
  }

  async startRepairWork(providerUserId: string, workOrderId: string) {
    const order = await this.assertProviderWorkOrderAccess(providerUserId, workOrderId);
    // Mandatory customer work authorization guard
    if (order.status !== RepairWorkOrderStatus.APPROVED_FOR_WORK) {
      throw new ForbiddenException(
        'Cannot start repair work without explicit buyer work authorization',
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.repairWorkOrder.update({
        where: { id: workOrderId },
        data: { status: RepairWorkOrderStatus.IN_PROGRESS },
      });
      await tx.maintenanceRequest.update({
        where: { id: order.requestId },
        data: { status: MaintenanceRequestStatus.IN_PROGRESS },
      });
      return updated;
    });
  }

  async requestChangeOrder(
    providerUserId: string,
    workOrderId: string,
    dto: RequestChangeOrderDto,
  ) {
    const order = await this.assertProviderWorkOrderAccess(providerUserId, workOrderId);
    if (order.status !== RepairWorkOrderStatus.IN_PROGRESS) {
      throw new ConflictException('Change orders can only be requested while work is in progress');
    }
    if (!dto.description?.trim() || dto.additionalAmount <= 0) {
      throw new BadRequestException('Valid description and positive additionalAmount are required');
    }

    return this.prisma.$transaction(async (tx) => {
      const changeOrder = await tx.repairChangeOrder.create({
        data: {
          workOrderId,
          requestedByUserId: providerUserId,
          description: dto.description.trim(),
          additionalParts: (dto.additionalParts ?? []) as Prisma.InputJsonValue,
          additionalAmount: new Prisma.Decimal(dto.additionalAmount),
          currency: order.currency,
        },
      });

      await tx.repairWorkOrder.update({
        where: { id: workOrderId },
        data: { status: RepairWorkOrderStatus.CHANGE_ORDER_PENDING },
      });

      return changeOrder;
    });
  }

  async decideChangeOrder(
    buyerUserId: string,
    workOrderId: string,
    changeOrderId: string,
    approve: boolean,
    decisionNotes?: string,
  ) {
    const order = await this.prisma.repairWorkOrder.findUnique({ where: { id: workOrderId } });
    if (!order) {
      throw new NotFoundException('Work order not found');
    }
    if (order.buyerUserId !== buyerUserId) {
      throw new ForbiddenException('You do not own this work order');
    }

    const changeOrder = await this.prisma.repairChangeOrder.findUnique({
      where: { id: changeOrderId },
    });
    if (!changeOrder || changeOrder.workOrderId !== workOrderId) {
      throw new NotFoundException('Change order not found');
    }
    if (changeOrder.status !== RepairChangeOrderStatus.PENDING_APPROVAL) {
      throw new ConflictException('Change order has already been decided');
    }

    return this.prisma.$transaction(async (tx) => {
      const updatedChange = await tx.repairChangeOrder.update({
        where: { id: changeOrderId },
        data: {
          status: approve ? RepairChangeOrderStatus.APPROVED : RepairChangeOrderStatus.REJECTED,
          decidedByUserId: buyerUserId,
          decidedAt: new Date(),
          decisionNotes: decisionNotes?.trim() ?? null,
        },
      });

      const newAuthorizedAmount = approve
        ? new Prisma.Decimal(Number(order.authorizedAmount) + Number(changeOrder.additionalAmount))
        : order.authorizedAmount;

      await tx.repairWorkOrder.update({
        where: { id: workOrderId },
        data: {
          status: RepairWorkOrderStatus.IN_PROGRESS,
          authorizedAmount: newAuthorizedAmount,
        },
      });

      return updatedChange;
    });
  }

  async completeWorkOrder(
    providerUserId: string,
    workOrderId: string,
    payload: {
      partsUsed?: Array<Record<string, unknown>>;
      odometerAtServiceKm?: number;
      invoiceReference?: string;
    },
  ) {
    const order = await this.assertProviderWorkOrderAccess(providerUserId, workOrderId);
    if (order.status !== RepairWorkOrderStatus.IN_PROGRESS) {
      throw new ConflictException('Work order must be IN_PROGRESS before completion');
    }

    return this.prisma.repairWorkOrder.update({
      where: { id: workOrderId },
      data: {
        status: RepairWorkOrderStatus.COMPLETED,
        partsUsed: (payload.partsUsed ?? []) as Prisma.InputJsonValue,
        odometerAtServiceKm: payload.odometerAtServiceKm ?? null,
        invoiceReference: payload.invoiceReference?.trim() ?? this.generateRef('INV'),
        finalAmount: order.authorizedAmount,
      },
    });
  }

  /**
   * Buyer confirms vehicle delivery:
   * Marks work order DELIVERED, closes maintenance request, and automatically logs
   * a PROVIDER_RECORDED entry into Vehicle History with an immutable audit trail.
   */
  async confirmDelivery(buyerUserId: string, workOrderId: string) {
    const order = await this.prisma.repairWorkOrder.findUnique({
      where: { id: workOrderId },
      include: { quotation: true, vehicle: true },
    });
    if (!order) {
      throw new NotFoundException('Work order not found');
    }
    if (order.buyerUserId !== buyerUserId) {
      throw new ForbiddenException('You do not own this work order');
    }
    if (order.status !== RepairWorkOrderStatus.COMPLETED) {
      throw new ConflictException('Work order must be COMPLETED before confirming delivery');
    }

    return this.prisma.$transaction(async (tx) => {
      const historyRecord = await tx.vehicleHistoryRecord.create({
        data: {
          vehicleId: order.vehicleId,
          ownerUserId: buyerUserId,
          recordType: VehicleHistoryRecordType.REPAIR,
          occurredAt: new Date(),
          odometerKm: order.odometerAtServiceKm ?? order.vehicle.odometerKm,
          providerAccountId: order.providerAccountId,
          workOrderId: order.id,
          title: `إتمام أمر عمل صيانة #${order.workOrderNumber}`,
          description: order.quotation.workDescription,
          partsUsed: order.partsUsed as Prisma.InputJsonValue,
          costAmount: order.finalAmount ?? order.authorizedAmount,
          currency: order.currency,
          dataSource: 'DEAL_ONE_WORK_ORDER',
          trustStatus: VehicleRecordTrustStatus.PROVIDER_RECORDED,
          createdByUserId: buyerUserId,
        },
      });

      await tx.vehicleHistoryAuditLog.create({
        data: {
          historyRecordId: historyRecord.id,
          actorUserId: buyerUserId,
          actorRole: 'SYSTEM_WORK_ORDER',
          action: 'CREATED',
          newData: {
            workOrderNumber: order.workOrderNumber,
            finalAmount: (order.finalAmount ?? order.authorizedAmount).toString(),
            trustStatus: VehicleRecordTrustStatus.PROVIDER_RECORDED,
          } as Prisma.InputJsonValue,
        },
      });

      if (order.odometerAtServiceKm && order.odometerAtServiceKm > order.vehicle.odometerKm) {
        await tx.garageVehicle.update({
          where: { id: order.vehicleId },
          data: { odometerKm: order.odometerAtServiceKm },
        });
      }

      const delivered = await tx.repairWorkOrder.update({
        where: { id: workOrderId },
        data: {
          status: RepairWorkOrderStatus.DELIVERED,
          deliveredAt: new Date(),
          deliveryConfirmedById: buyerUserId,
          historyRecordId: historyRecord.id,
        },
      });

      await tx.maintenanceRequest.update({
        where: { id: order.requestId },
        data: { status: MaintenanceRequestStatus.COMPLETED },
      });

      return { workOrder: delivered, historyRecord };
    });
  }

  private async assertProviderWorkOrderAccess(providerUserId: string, workOrderId: string) {
    const ctx = await this.workspaceService.assertUserHasActivity(
      providerUserId,
      MAINTENANCE_PROVIDER_ACTIVITIES,
    );
    const order = await this.prisma.repairWorkOrder.findUnique({ where: { id: workOrderId } });
    if (!order) {
      throw new NotFoundException('Work order not found');
    }
    if (!ctx.activeActivities.some((a) => a.accountId === order.providerAccountId)) {
      throw new ForbiddenException('You are not authorized to manage this work order');
    }
    return order;
  }
}
