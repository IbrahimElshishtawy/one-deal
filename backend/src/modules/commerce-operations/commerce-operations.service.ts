import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Prisma, PurchaseRequestStatus } from '@prisma/client';
import { PrismaService } from '../../core/database/prisma.service';
import {
  AdminCommerceActionDto,
  ListCommerceTransactionsQueryDto,
} from './dto/commerce-operations.dto';

const UUID_REGEX =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

@Injectable()
export class CommerceOperationsService {
  constructor(private readonly prisma: PrismaService) {}

  async getLiveOverview() {
    const [
      totalTransactions,
      activeTransactions,
      completedTransactions,
      cancelledTransactions,
      onHoldTransactions,
      disputedTransactions,
      pendingBookings,
      pendingPurchaseRequests,
    ] = await Promise.all([
      this.prisma.commerceTransaction.count(),
      this.prisma.commerceTransaction.count({
        where: {
          currentStatus: { notIn: ['COMPLETED', 'CANCELLED', 'REJECTED', 'EXPIRED'] },
        },
      }),
      this.prisma.commerceTransaction.count({
        where: { currentStatus: 'COMPLETED' },
      }),
      this.prisma.commerceTransaction.count({
        where: { currentStatus: { in: ['CANCELLED', 'REJECTED'] } },
      }),
      this.prisma.commerceTransaction.count({ where: { isOnHold: true } }),
      this.prisma.commerceTransaction.count({ where: { isDisputed: true } }),
      this.prisma.booking.count({ where: { status: 'PENDING' } }),
      this.prisma.purchaseRequest.count({
        where: { status: PurchaseRequestStatus.PENDING_SELLER },
      }),
    ]);

    const conversionRate =
      totalTransactions > 0
        ? Number(((completedTransactions / totalTransactions) * 100).toFixed(2))
        : 0;

    return {
      totalTransactions,
      activeTransactions,
      completedTransactions,
      cancelledTransactions,
      onHoldTransactions,
      disputedTransactions,
      pendingBookings,
      pendingPurchaseRequests,
      conversionRate,
      generatedAt: new Date().toISOString(),
    };
  }

  async listTransactions(query: ListCommerceTransactionsQueryDto) {
    const page = Math.max(1, query.page ?? 1);
    const limit = Math.min(100, Math.max(1, query.limit ?? 20));
    const where: Prisma.CommerceTransactionWhereInput = {};

    if (query.transactionId) {
      where.id = query.transactionId;
    } else if (query.q?.trim()) {
      const q = query.q.trim();
      if (UUID_REGEX.test(q)) {
        where.OR = [
          { id: q },
          { buyerUserId: q },
          { sellerAccountId: q },
          { listingId: q },
          { orderId: q },
          { bookingId: q },
          { purchaseRequestId: q },
          { workflowSessionId: q },
          { sellerDealId: q },
        ];
      } else {
        where.OR = [
          { currentStatus: { contains: q, mode: 'insensitive' } },
          { transactionType: { contains: q, mode: 'insensitive' } },
        ];
      }
    }

    if (query.buyerUserId) where.buyerUserId = query.buyerUserId;
    if (query.sellerAccountId) where.sellerAccountId = query.sellerAccountId;
    if (query.listingId) where.listingId = query.listingId;
    if (query.transactionType) where.transactionType = query.transactionType;
    if (query.status) where.currentStatus = query.status;

    if (query.from || query.to) {
      where.createdAt = {
        ...(query.from ? { gte: new Date(query.from) } : {}),
        ...(query.to ? { lte: new Date(query.to) } : {}),
      };
    }

    const [items, total] = await Promise.all([
      this.prisma.commerceTransaction.findMany({
        where,
        orderBy: { updatedAt: 'desc' },
        skip: (page - 1) * limit,
        take: limit,
      }),
      this.prisma.commerceTransaction.count({ where }),
    ]);

    return {
      data: items,
      meta: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    };
  }

  async getTransactionDetails(transactionId: string) {
    const tx = await this.prisma.commerceTransaction.findUnique({
      where: { id: transactionId },
    });

    if (!tx) {
      throw new NotFoundException('Commerce transaction not found');
    }

    const auditTrail = await this.prisma.auditLog.findMany({
      where: {
        OR: [
          { transactionId },
          { targetEntity: 'CommerceTransaction', targetId: transactionId },
        ],
      },
      orderBy: { createdAt: 'desc' },
      take: 100,
    });

    return {
      transaction: tx,
      auditTrail,
    };
  }

  async performAdminAction(
    staffId: string,
    transactionId: string,
    dto: AdminCommerceActionDto,
    requestId?: string,
  ) {
    const existing = await this.prisma.commerceTransaction.findUnique({
      where: { id: transactionId },
    });

    if (!existing) {
      throw new NotFoundException('Commerce transaction not found');
    }

    const reason = dto.reason.trim();
    if (reason.length < 5) {
      throw new BadRequestException('A valid operational reason is required');
    }

    const updateData: Prisma.CommerceTransactionUpdateManyMutationInput = {
      version: { increment: 1 },
      assignedAdminId: staffId,
    };

    if (dto.action === 'HOLD') {
      updateData.isOnHold = true;
      updateData.holdReason = reason;
    } else if (dto.action === 'RELEASE_HOLD') {
      updateData.isOnHold = false;
      updateData.holdReason = null;
    } else if (dto.action === 'MARK_DISPUTED') {
      updateData.isDisputed = true;
    } else if (dto.action === 'RESOLVE_DISPUTE') {
      updateData.isDisputed = false;
    }

    const updated = await this.prisma.$transaction(async (tx) => {
      const res = await tx.commerceTransaction.updateMany({
        where: { id: transactionId, version: existing.version },
        data: updateData,
      });

      if (res.count === 0) {
        throw new ConflictException(
          'Transaction was modified concurrently; refresh and retry',
        );
      }

      await tx.auditLog.create({
        data: {
          actorType: 'staff',
          actorId: staffId,
          action: `COMMERCE_TX_${dto.action}`,
          targetEntity: 'CommerceTransaction',
          targetId: transactionId,
          transactionId,
          requestId: requestId ?? null,
          oldStatus: existing.currentStatus,
          newStatus: existing.currentStatus,
          diffPayload: {
            action: dto.action,
            reason,
            previousHold: existing.isOnHold,
            previousDisputed: existing.isDisputed,
          },
        },
      });

      return tx.commerceTransaction.findUniqueOrThrow({
        where: { id: transactionId },
      });
    });

    return updated;
  }
}
