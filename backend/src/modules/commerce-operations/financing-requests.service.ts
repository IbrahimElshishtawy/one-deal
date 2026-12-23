import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../../core/database/prisma.service';

export type FinancingContextType =
  | 'PRODUCT'
  | 'PACKAGE'
  | 'SHOPPING_PLAN'
  | 'QUOTATION';

export type FinancingStatus =
  | 'DRAFT'
  | 'SUBMITTED'
  | 'UNDER_REVIEW'
  | 'ADDITIONAL_INFO_REQUIRED'
  | 'OFFER_AVAILABLE'
  | 'APPROVED'
  | 'REJECTED'
  | 'CANCELLED'
  | 'COMPLETED';

export const FINANCING_ALLOWED_TRANSITIONS: Record<
  FinancingStatus,
  FinancingStatus[]
> = {
  DRAFT: ['SUBMITTED', 'CANCELLED'],
  SUBMITTED: ['UNDER_REVIEW', 'CANCELLED'],
  UNDER_REVIEW: ['ADDITIONAL_INFO_REQUIRED', 'OFFER_AVAILABLE', 'REJECTED'],
  ADDITIONAL_INFO_REQUIRED: ['UNDER_REVIEW', 'CANCELLED'],
  OFFER_AVAILABLE: ['APPROVED', 'REJECTED', 'CANCELLED'],
  APPROVED: ['COMPLETED', 'CANCELLED'],
  REJECTED: [],
  CANCELLED: [],
  COMPLETED: [],
};

export interface CreateFinancingRequestDto {
  contextType: FinancingContextType;
  contextId: string;
  businessId?: string;
  requestedAmount: number;
  tenorMonths?: number;
  consentAccepted: boolean;
  submitImmediately?: boolean;
  notes?: string;
}

export interface TransitionFinancingStatusDto {
  newStatus: FinancingStatus;
  reason?: string;
}

@Injectable()
export class FinancingRequestsService {
  constructor(private readonly prisma: PrismaService) {}

  async createRequest(userId: string, dto: CreateFinancingRequestDto) {
    if (
      !['PRODUCT', 'PACKAGE', 'SHOPPING_PLAN', 'QUOTATION'].includes(
        dto.contextType,
      )
    ) {
      throw new BadRequestException('Invalid financing contextType');
    }
    if (!Number.isFinite(dto.requestedAmount) || dto.requestedAmount <= 0) {
      throw new BadRequestException('requestedAmount must be greater than 0');
    }
    const tenor = Math.floor(dto.tenorMonths ?? 12);
    if (tenor < 3 || tenor > 60) {
      throw new BadRequestException('tenorMonths must be between 3 and 60');
    }
    if (dto.submitImmediately && dto.consentAccepted !== true) {
      throw new BadRequestException(
        'Explicit user consent is required before submitting a financing request',
      );
    }

    const initialStatus: FinancingStatus = dto.submitImmediately
      ? 'SUBMITTED'
      : 'DRAFT';
    const now = new Date();

    return this.prisma.$transaction(async (tx) => {
      const created = await tx.financingRequest.create({
        data: {
          userId,
          businessId: dto.businessId ?? null,
          contextType: dto.contextType,
          contextId: dto.contextId,
          requestedAmount: dto.requestedAmount,
          tenorMonths: tenor,
          consentAccepted: dto.consentAccepted === true,
          consentAcceptedAt: dto.consentAccepted === true ? now : null,
          integrationMode: 'INTERNAL_WORKFLOW',
          status: initialStatus,
          notes: dto.notes?.trim() || null,
        },
      });

      await tx.financingStatusHistory.create({
        data: {
          requestId: created.id,
          previousStatus: null,
          newStatus: initialStatus,
          actorType: 'buyer',
          actorId: userId,
          reason: dto.submitImmediately
            ? 'Submitted by buyer with explicit consent'
            : 'Created as draft',
        },
      });

      return created;
    });
  }

  async listMyRequests(userId: string) {
    return this.prisma.financingRequest.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
      include: {
        statusHistory: { orderBy: { createdAt: 'desc' }, take: 5 },
      },
    });
  }

  async getMyRequestById(userId: string, requestId: string) {
    const req = await this.prisma.financingRequest.findUnique({
      where: { id: requestId },
      include: {
        statusHistory: { orderBy: { createdAt: 'desc' } },
      },
    });
    if (!req) throw new NotFoundException('Financing request not found');
    if (req.userId !== userId) {
      throw new ForbiddenException(
        'You do not have access to this financing request',
      );
    }
    return req;
  }

  async cancelMyRequest(userId: string, requestId: string, reason?: string) {
    const req = await this.getMyRequestById(userId, requestId);
    const current = req.status as FinancingStatus;
    if (!FINANCING_ALLOWED_TRANSITIONS[current]?.includes('CANCELLED')) {
      throw new BadRequestException(
        `Cannot cancel financing request from status ${current}`,
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.financingRequest.update({
        where: { id: req.id },
        data: { status: 'CANCELLED' },
      });
      await tx.financingStatusHistory.create({
        data: {
          requestId: req.id,
          previousStatus: current,
          newStatus: 'CANCELLED',
          actorType: 'buyer',
          actorId: userId,
          reason: reason?.trim() || 'Cancelled by buyer',
        },
      });
      return updated;
    });
  }

  /**
   * Finance Admin: List financing requests (strictly separated from store sellers).
   */
  async adminListRequests(status?: string) {
    return this.prisma.financingRequest.findMany({
      where: status ? { status } : {},
      orderBy: { createdAt: 'desc' },
      take: 50,
      include: {
        statusHistory: { orderBy: { createdAt: 'desc' }, take: 3 },
      },
    });
  }

  /**
   * Finance Admin: Transition internal workflow status with strict state machine + AuditLog.
   */
  async adminTransitionStatus(
    staffId: string,
    requestId: string,
    dto: TransitionFinancingStatusDto,
    httpRequestId?: string,
  ) {
    const req = await this.prisma.financingRequest.findUnique({
      where: { id: requestId },
    });
    if (!req) throw new NotFoundException('Financing request not found');

    const current = req.status as FinancingStatus;
    const allowed = FINANCING_ALLOWED_TRANSITIONS[current] ?? [];
    if (!allowed.includes(dto.newStatus)) {
      throw new BadRequestException(
        `Invalid financing status transition: ${current} -> ${dto.newStatus}`,
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.financingRequest.update({
        where: { id: req.id },
        data: { status: dto.newStatus },
      });

      await tx.financingStatusHistory.create({
        data: {
          requestId: req.id,
          previousStatus: current,
          newStatus: dto.newStatus,
          actorType: 'finance_staff',
          actorId: staffId,
          reason: dto.reason?.trim() || null,
        },
      });

      await tx.auditLog.create({
        data: {
          actorId: staffId,
          actorType: 'staff',
          action: 'HOME_LIVING_FINANCING_STATUS_UPDATED',
          targetEntity: 'financing_request',
          targetId: req.id,
          requestId: httpRequestId ?? null,
          oldStatus: current,
          newStatus: dto.newStatus,
          diffPayload: {
            previousStatus: current,
            newStatus: dto.newStatus,
            integrationMode: req.integrationMode,
            reason: dto.reason?.trim() || null,
          },
        },
      });

      return updated;
    });
  }
}
