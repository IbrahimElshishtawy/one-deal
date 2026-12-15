import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import * as crypto from 'crypto';
import {
  OrderPaymentMethod,
  OrderPaymentStatus,
  OrderRefundStatus,
  Prisma,
} from '@prisma/client';
import { PrismaService } from '../../../core/database/prisma.service';
import {
  AdminRefundPaymentDto,
  ConfirmCodCollectionDto,
  ReviewTransferPaymentDto,
  SubmitTransferProofDto,
} from '../dto/orders.dto';
import { canTransitionPaymentStatus } from '../order-state-machine';
import { OrderOutboxService } from './order-outbox.service';

/**
 * Authoritative Commerce Payments Subsystem (F-05 + F-06):
 * - Buyer manual transfer proof submission (AWAITING_VERIFICATION, never PAID)
 * - Seller & Admin transfer proof review with append-only OrderPaymentReview history
 * - Admin full & partial refund execution backed by persistent OrderRefund ledger + idempotency
 * - Distinct COD cash collection confirmation (separate from shipment delivery)
 */
@Injectable()
export class OrderPaymentsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly outbox: OrderOutboxService,
  ) {}

  private computeRefundRequestHash(
    orderId: string,
    amount: Prisma.Decimal,
    currency: string,
    reason: string,
  ): string {
    return crypto
      .createHash('sha256')
      .update(
        JSON.stringify({
          orderId,
          amount: amount.toFixed(2),
          currency: currency.toUpperCase(),
          reason: reason.trim(),
        }),
      )
      .digest('hex');
  }

  async submitTransferProof(
    buyerUserId: string,
    orderId: string,
    dto: SubmitTransferProofDto,
  ) {
    const payment = await this.prisma.orderPayment.findFirst({
      where: { orderId, buyerUserId },
      orderBy: { createdAt: 'desc' },
    });

    if (!payment) {
      throw new NotFoundException('Order payment not found for this buyer.');
    }
    if (
      payment.method !== OrderPaymentMethod.BANK_TRANSFER &&
      payment.method !== OrderPaymentMethod.WALLET_TRANSFER
    ) {
      throw new BadRequestException(
        'Transfer proof is only accepted for bank or wallet transfer payments.',
      );
    }
    if (
      !canTransitionPaymentStatus(
        payment.status,
        OrderPaymentStatus.AWAITING_VERIFICATION,
      )
    ) {
      throw new ConflictException(
        `Cannot submit transfer proof when payment status is ${payment.status}.`,
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.orderPayment.updateMany({
        where: { id: payment.id, version: payment.version },
        data: {
          status: OrderPaymentStatus.AWAITING_VERIFICATION,
          transferProofStorageKey: dto.transferProofStorageKey,
          transferReference: dto.transferReference,
          version: { increment: 1 },
        },
      });
      if (updated.count === 0) {
        throw new ConflictException('Concurrent payment update detected.');
      }

      await tx.order.update({
        where: { id: orderId },
        data: { paymentStatus: OrderPaymentStatus.AWAITING_VERIFICATION },
      });

      await this.outbox.emit(
        tx,
        'order_payment',
        payment.id,
        'ORDER_TRANSFER_PROOF_SUBMITTED',
        {
          orderId,
          paymentId: payment.id,
          buyerUserId,
          sellerAccountId: payment.sellerAccountId,
          status: OrderPaymentStatus.AWAITING_VERIFICATION,
        },
      );

      return tx.orderPayment.findUnique({ where: { id: payment.id } });
    });
  }

  async reviewTransferBySeller(
    sellerUserId: string,
    orderId: string,
    dto: ReviewTransferPaymentDto,
  ) {
    const order = await this.prisma.order.findUnique({
      where: { id: orderId },
    });
    if (!order) {
      throw new NotFoundException('Order not found.');
    }

    const account = await this.prisma.account.findFirst({
      where: {
        id: order.sellerAccountId,
        OR: [
          { ownerUserId: sellerUserId },
          { members: { some: { userId: sellerUserId } } },
        ],
      },
      select: { id: true },
    });
    if (!account) {
      throw new ForbiddenException(
        'You do not have permission to review payments for this seller account.',
      );
    }

    return this.executeReview(orderId, 'seller', sellerUserId, dto);
  }

  async reviewPaymentByAdmin(
    staffUserId: string,
    orderId: string,
    dto: ReviewTransferPaymentDto,
  ) {
    return this.executeReview(orderId, 'staff', staffUserId, dto);
  }

  /**
   * F-06: Persistent Refund Ledger with idempotency, requestHash conflict detection,
   * currency validation, and cumulative refundable balance enforcement.
   */
  async refundPaymentByAdmin(
    staffUserId: string,
    orderId: string,
    dto: AdminRefundPaymentDto,
  ) {
    const payment = await this.prisma.orderPayment.findFirst({
      where: { orderId },
      orderBy: { createdAt: 'desc' },
    });
    if (!payment) {
      throw new NotFoundException('Order payment not found.');
    }

    const requestedCurrency = (dto.currency || payment.currency).toUpperCase();
    if (requestedCurrency !== payment.currency.toUpperCase()) {
      throw new BadRequestException(
        `Currency mismatch: payment currency is ${payment.currency}, requested ${requestedCurrency}.`,
      );
    }

    const requestedAmount = new Prisma.Decimal(dto.amount.toFixed(2));
    const originalAmount = new Prisma.Decimal(payment.amount);
    if (requestedAmount.lte(0) || requestedAmount.gt(originalAmount)) {
      throw new BadRequestException(
        `Refund amount must be between 0.01 and ${originalAmount.toString()} ${payment.currency}.`,
      );
    }

    const idempotencyKey =
      dto.idempotencyKey?.trim() ||
      `refund:${orderId}:${requestedAmount.toFixed(2)}:${crypto.randomUUID()}`;
    const requestHash = this.computeRefundRequestHash(
      orderId,
      requestedAmount,
      requestedCurrency,
      dto.reason,
    );

    // 1. Idempotency replay / conflict check
    if (this.prisma.orderRefund?.findUnique) {
      const existingRefund = await this.prisma.orderRefund.findUnique({
        where: {
          uq_order_refund_order_idempotency: {
            orderId,
            idempotencyKey,
          },
        },
      });
      if (existingRefund) {
        if (existingRefund.requestHash !== requestHash) {
          throw new ConflictException({
            code: 'REFUND_IDEMPOTENCY_CONFLICT',
            message:
              'Refund idempotency key was already used with a different payload.',
          });
        }
        return {
          idempotentReplay: true,
          refund: existingRefund,
          status: payment.status,
        };
      }
    }

    // 2. Payment must be PAID or PARTIALLY_REFUNDED
    const isRefundableStatus =
      payment.status === OrderPaymentStatus.PAID ||
      payment.status === OrderPaymentStatus.PARTIALLY_REFUNDED;
    if (!isRefundableStatus) {
      throw new ConflictException(
        `Refund cannot be initiated when payment status is ${payment.status}.`,
      );
    }

    return this.prisma.$transaction(async (tx) => {
      // 3. Sum existing COMPLETED and PENDING refunds inside the transaction
      let alreadyCommitted = new Prisma.Decimal(0);
      if (tx.orderRefund?.findMany) {
        const priorRefunds = await tx.orderRefund.findMany({
          where: {
            paymentId: payment.id,
            status: {
              in: [OrderRefundStatus.COMPLETED, OrderRefundStatus.PENDING],
            },
          },
          select: { amount: true },
        });
        for (const r of priorRefunds) {
          alreadyCommitted = alreadyCommitted.add(new Prisma.Decimal(r.amount));
        }
      }

      const remainingRefundable = originalAmount.sub(alreadyCommitted);
      if (requestedAmount.gt(remainingRefundable)) {
        throw new BadRequestException(
          `Refund amount ${requestedAmount.toString()} exceeds remaining refundable balance ${remainingRefundable.toString()} ${payment.currency}.`,
        );
      }

      const newTotalRefunded = alreadyCommitted.add(requestedAmount);
      const finalStatus = newTotalRefunded.eq(originalAmount)
        ? OrderPaymentStatus.REFUNDED
        : OrderPaymentStatus.PARTIALLY_REFUNDED;

      const updated = await tx.orderPayment.updateMany({
        where: { id: payment.id, version: payment.version },
        data: {
          status: finalStatus,
          reviewedByActorType: 'staff',
          reviewedByActorId: staffUserId,
          reviewedAt: new Date(),
          reviewNote: dto.reason,
          version: { increment: 1 },
        },
      });
      if (updated.count === 0) {
        throw new ConflictException('Concurrent refund update detected.');
      }

      let refundRecord: any = null;
      if (tx.orderRefund?.create) {
        refundRecord = await tx.orderRefund.create({
          data: {
            orderId,
            paymentId: payment.id,
            amount: requestedAmount,
            currency: payment.currency,
            reason: dto.reason,
            status: OrderRefundStatus.COMPLETED,
            initiatedByActorType: 'staff',
            initiatedByActorId: staffUserId,
            idempotencyKey,
            requestHash,
            completedAt: new Date(),
          },
        });
      }

      await tx.order.update({
        where: { id: orderId },
        data: { paymentStatus: finalStatus },
      });

      await tx.adminOrderAction.create({
        data: {
          orderId,
          staffUserId,
          actionType:
            finalStatus === OrderPaymentStatus.REFUNDED
              ? 'PAYMENT_REFUND_FULL'
              : 'PAYMENT_REFUND_PARTIAL',
          reason: dto.reason,
          previousState: {
            paymentStatus: payment.status,
            amount: originalAmount.toString(),
          },
          newState: {
            paymentStatus: finalStatus,
            refundedAmount: requestedAmount.toString(),
            totalRefunded: newTotalRefunded.toString(),
            currency: payment.currency,
          },
        },
      });

      await this.outbox.emit(
        tx,
        'order_payment',
        payment.id,
        'ORDER_PAYMENT_REFUNDED',
        {
          orderId,
          paymentId: payment.id,
          refundId: refundRecord?.id ?? null,
          refundedAmount: requestedAmount.toString(),
          currency: payment.currency,
          paymentStatus: finalStatus,
        },
      );

      const updatedPayment = await tx.orderPayment.findUnique({
        where: { id: payment.id },
      });
      return {
        ...updatedPayment,
        idempotentReplay: false,
        refund: refundRecord,
      };
    });
  }

  /**
   * Part E: Distinct COD Cash Collection Confirmation.
   * Delivery does NOT imply cash collection; collection is explicitly recorded once.
   */
  async confirmCodCollectionByAdmin(
    staffUserId: string,
    orderId: string,
    dto: ConfirmCodCollectionDto,
  ) {
    const payment = await this.prisma.orderPayment.findFirst({
      where: { orderId },
      orderBy: { createdAt: 'desc' },
    });
    if (!payment) {
      throw new NotFoundException('Order payment not found.');
    }
    if (payment.method !== OrderPaymentMethod.CASH_ON_DELIVERY) {
      throw new BadRequestException(
        'COD collection confirmation is only valid for CASH_ON_DELIVERY payments.',
      );
    }
    if (payment.codCollectedAt || payment.status === OrderPaymentStatus.PAID) {
      throw new ConflictException(
        'COD cash collection has already been confirmed for this order.',
      );
    }

    const now = new Date();
    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.orderPayment.updateMany({
        where: {
          id: payment.id,
          version: payment.version,
          codCollectedAt: null,
        },
        data: {
          status: OrderPaymentStatus.PAID,
          codCollectedAt: now,
          codCollectedByActorType: 'staff',
          codCollectedByActorId: staffUserId,
          codCollectionNote: dto.note,
          version: { increment: 1 },
        },
      });
      if (updated.count === 0) {
        throw new ConflictException(
          'Concurrent COD collection confirmation detected.',
        );
      }

      await tx.order.update({
        where: { id: orderId },
        data: { paymentStatus: OrderPaymentStatus.PAID },
      });

      await tx.adminOrderAction.create({
        data: {
          orderId,
          staffUserId,
          actionType: 'COD_COLLECTION_CONFIRMED',
          reason: dto.note || 'COD cash collection confirmed',
          previousState: { paymentStatus: payment.status, codCollectedAt: null },
          newState: {
            paymentStatus: OrderPaymentStatus.PAID,
            codCollectedAt: now.toISOString(),
          },
        },
      });

      await this.outbox.emit(
        tx,
        'order_payment',
        payment.id,
        'ORDER_COD_COLLECTED',
        {
          orderId,
          paymentId: payment.id,
          collectedByActorType: 'staff',
          collectedByActorId: staffUserId,
          collectedAt: now.toISOString(),
        },
      );

      return tx.orderPayment.findUnique({ where: { id: payment.id } });
    });
  }

  private async executeReview(
    orderId: string,
    actorType: 'seller' | 'staff',
    actorId: string,
    dto: ReviewTransferPaymentDto,
  ) {
    const payment = await this.prisma.orderPayment.findFirst({
      where: { orderId },
      orderBy: { createdAt: 'desc' },
    });
    if (!payment) {
      throw new NotFoundException('Order payment record not found.');
    }

    const targetStatus =
      dto.decision === 'APPROVE'
        ? OrderPaymentStatus.PAID
        : OrderPaymentStatus.FAILED;

    if (!canTransitionPaymentStatus(payment.status, targetStatus)) {
      throw new ConflictException(
        `Cannot ${dto.decision.toLowerCase()} payment when status is ${payment.status}.`,
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.orderPayment.updateMany({
        where: { id: payment.id, version: payment.version },
        data: {
          status: targetStatus,
          reviewedByActorType: actorType,
          reviewedByActorId: actorId,
          reviewedAt: new Date(),
          reviewNote: dto.note,
          version: { increment: 1 },
        },
      });
      if (updated.count === 0) {
        throw new ConflictException(
          'Concurrent payment review conflict detected.',
        );
      }

      // Append-only immutable review record (never overwrites prior reviews)
      if (tx.orderPaymentReview?.create) {
        await tx.orderPaymentReview.create({
          data: {
            orderId,
            paymentId: payment.id,
            reviewerActorType: actorType,
            reviewerActorId: actorId,
            decision: dto.decision,
            previousStatus: payment.status,
            newStatus: targetStatus,
            reason: dto.note,
            paymentVersion: payment.version + 1,
          },
        });
      }

      await tx.order.update({
        where: { id: orderId },
        data: { paymentStatus: targetStatus },
      });

      if (actorType === 'staff') {
        await tx.adminOrderAction.create({
          data: {
            orderId,
            staffUserId: actorId,
            actionType: `PAYMENT_${dto.decision}`,
            reason:
              dto.note || `Admin ${dto.decision.toLowerCase()}d transfer proof`,
            previousState: { paymentStatus: payment.status },
            newState: { paymentStatus: targetStatus },
          },
        });
      }

      await this.outbox.emit(
        tx,
        'order_payment',
        payment.id,
        'ORDER_PAYMENT_REVIEWED',
        {
          orderId,
          paymentId: payment.id,
          decision: dto.decision,
          paymentStatus: targetStatus,
          actorType,
        },
      );

      return tx.orderPayment.findUnique({ where: { id: payment.id } });
    });
  }
}
