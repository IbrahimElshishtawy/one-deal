import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  EngineeringChangeOrderStatus,
  EngineeringMemberStatus,
} from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import {
  CreateBudgetItemDto,
  CreateChangeOrderDto,
  DecideChangeOrderDto,
} from './dto/engineering-budget-library.dto';
import { ENGINEERING_SECTION_SLUG } from './engineering-locations.service';

@Injectable()
export class EngineeringBudgetService {
  constructor(private readonly prisma: PrismaService) {}

  private async assertProjectAccess(
    projectId: string,
    userId: string,
    requireOwner = false,
  ) {
    const project = await this.prisma.engineeringProject.findFirst({
      where: {
        id: projectId,
        sectionSlug: ENGINEERING_SECTION_SLUG,
        deletedAt: null,
      },
      include: {
        members: {
          where: { userId, status: EngineeringMemberStatus.ACCEPTED },
          take: 1,
        },
        transactions: { select: { transactionId: true } },
      },
    });

    if (!project) {
      throw new NotFoundException('Engineering project not found');
    }

    const isOwner = project.ownerUserId === userId;
    const isAcceptedMember = project.members.length > 0;

    if (requireOwner && !isOwner) {
      throw new ForbiddenException(
        'Only the project owner can perform this financial action',
      );
    }

    if (!isOwner && !isAcceptedMember) {
      throw new ForbiddenException(
        'You do not have access to this engineering project budget',
      );
    }

    return { project, isOwner };
  }

  /**
   * Computes real-time financial summary strictly separating:
   * - originalEstimatedBudget (from EngineeringProject)
   * - quotedItemsTotal (from EngineeringProjectBudgetItem)
   * - agreedContractsTotal (from existing TransactionAgreement)
   * - paidAmount & pendingPaymentAmount (from existing TransactionPaymentIntent)
   * - approvedAdditionalCosts (from approved EngineeringProjectChangeOrder)
   */
  async getBudgetSummary(userId: string, projectId: string) {
    const { project } = await this.assertProjectAccess(projectId, userId, false);
    const linkedTxIds = project.transactions.map((t) => t.transactionId);

    const [budgetItems, changeOrders, agreements, paymentIntents] =
      await Promise.all([
        this.prisma.engineeringProjectBudgetItem.findMany({
          where: { projectId },
          orderBy: { createdAt: 'desc' },
        }),
        this.prisma.engineeringProjectChangeOrder.findMany({
          where: { projectId },
          orderBy: { createdAt: 'desc' },
        }),
        linkedTxIds.length > 0
          ? this.prisma.transactionAgreement.findMany({
              where: { transactionId: { in: linkedTxIds } },
              select: { totalAmount: true, status: true },
            })
          : Promise.resolve([]),
        linkedTxIds.length > 0
          ? this.prisma.transactionPaymentIntent.findMany({
              where: { transactionId: { in: linkedTxIds } },
              select: { amount: true, status: true },
            })
          : Promise.resolve([]),
      ]);

    const originalEstimatedBudget = project.estimatedBudget
      ? Number(project.estimatedBudget)
      : 0;
    const quotedItemsTotal = budgetItems.reduce(
      (sum, item) => sum + Number(item.quotedAmount),
      0,
    );
    const agreedContractsTotal = agreements.reduce(
      (sum, a: any) => sum + Number(a.totalAmount),
      0,
    );
    const paidAmount = paymentIntents
      .filter((p: any) => p.status === 'SUCCEEDED')
      .reduce((sum, p: any) => sum + Number(p.amount), 0);
    const pendingPaymentAmount = paymentIntents
      .filter((p: any) => p.status === 'CREATED' || p.status === 'PROCESSING')
      .reduce((sum, p: any) => sum + Number(p.amount), 0);
    const approvedAdditionalCosts = changeOrders
      .filter((c) => c.status === EngineeringChangeOrderStatus.APPROVED)
      .reduce((sum, c) => sum + Number(c.amount), 0);

    const totalApprovedCommitment =
      agreedContractsTotal + approvedAdditionalCosts;
    const remainingBalance = Math.max(0, totalApprovedCommitment - paidAmount);

    return {
      projectId,
      currency: project.currency,
      originalEstimatedBudget,
      quotedItemsTotal,
      agreedContractsTotal,
      approvedAdditionalCosts,
      totalApprovedCommitment,
      paidAmount,
      pendingPaymentAmount,
      remainingBalance,
      items: budgetItems.map((i) => ({
        ...i,
        quotedAmount: Number(i.quotedAmount),
      })),
      changeOrders: changeOrders.map((c) => ({
        ...c,
        amount: Number(c.amount),
      })),
    };
  }

  async createBudgetItem(
    userId: string,
    projectId: string,
    dto: CreateBudgetItemDto,
  ) {
    await this.assertProjectAccess(projectId, userId, true);

    const created = await this.prisma.engineeringProjectBudgetItem.create({
      data: {
        projectId,
        milestoneId: dto.milestoneId ?? null,
        category: dto.category,
        title: dto.title.trim(),
        quotedAmount: dto.quotedAmount,
        notes: dto.notes?.trim() || null,
      },
    });
    return { ...created, quotedAmount: Number(created.quotedAmount) };
  }

  async createChangeOrder(
    userId: string,
    projectId: string,
    dto: CreateChangeOrderDto,
  ) {
    await this.assertProjectAccess(projectId, userId, false);

    return this.prisma.$transaction(async (tx) => {
      const order = await tx.engineeringProjectChangeOrder.create({
        data: {
          projectId,
          transactionId: dto.transactionId ?? null,
          milestoneId: dto.milestoneId ?? null,
          type: dto.type,
          title: dto.title.trim(),
          reason: dto.reason.trim(),
          amount: dto.amount,
          requestedByUserId: userId,
          status: EngineeringChangeOrderStatus.PENDING_APPROVAL,
        },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'user',
          actorId: userId,
          action: 'ENGINEERING_CHANGE_ORDER_REQUESTED',
          targetEntity: 'engineering_project_change_orders',
          targetId: order.id,
          transactionId: dto.transactionId ?? null,
          newStatus: EngineeringChangeOrderStatus.PENDING_APPROVAL,
          diffPayload: { projectId, amount: dto.amount, type: dto.type },
        },
      });

      return { ...order, amount: Number(order.amount) };
    });
  }

  async decideChangeOrder(
    userId: string,
    projectId: string,
    changeOrderId: string,
    dto: DecideChangeOrderDto,
  ) {
    await this.assertProjectAccess(projectId, userId, true);

    if (dto.decision === 'REJECT' && (!dto.reason || !dto.reason.trim())) {
      throw new BadRequestException(
        'A reason is required when rejecting a change order',
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const existing = await tx.engineeringProjectChangeOrder.findFirst({
        where: { id: changeOrderId, projectId },
      });

      if (!existing) {
        throw new NotFoundException('Change order not found');
      }

      if (existing.status !== EngineeringChangeOrderStatus.PENDING_APPROVAL) {
        throw new BadRequestException(
          'Change order has already been decided and cannot be modified',
        );
      }

      if (
        dto.expectedVersion !== undefined &&
        existing.version !== dto.expectedVersion
      ) {
        throw new ConflictException(
          'Change order was updated concurrently; please refresh and retry',
        );
      }

      const nextStatus =
        dto.decision === 'APPROVE'
          ? EngineeringChangeOrderStatus.APPROVED
          : EngineeringChangeOrderStatus.REJECTED;

      const updated = await tx.engineeringProjectChangeOrder.update({
        where: { id: changeOrderId },
        data: {
          status: nextStatus,
          decidedByUserId: userId,
          decisionReason: dto.reason?.trim() || null,
          decidedAt: new Date(),
          version: { increment: 1 },
        },
      });

      await tx.auditLog.create({
        data: {
          actorType: 'user',
          actorId: userId,
          action:
            dto.decision === 'APPROVE'
              ? 'ENGINEERING_CHANGE_ORDER_APPROVED'
              : 'ENGINEERING_CHANGE_ORDER_REJECTED',
          targetEntity: 'engineering_project_change_orders',
          targetId: changeOrderId,
          transactionId: existing.transactionId ?? null,
          oldStatus: existing.status,
          newStatus: nextStatus,
          diffPayload: {
            projectId,
            amount: Number(existing.amount),
            reason: dto.reason?.trim() || null,
          },
        },
      });

      return { ...updated, amount: Number(updated.amount) };
    });
  }
}
