import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import {
  OrderPaymentMethod,
  OrderPaymentStatus,
  Prisma,
} from '@prisma/client';
import { PrismaService } from '../../../core/database/prisma.service';
import {
  AdminRefundPaymentDto,
  ReviewTransferPaymentDto,
  SubmitTransferProofDto,
} from '../dto/orders.dto';
import { canTransitionPaymentStatus } from '../order-state-machine';
import { OrderOutboxService } from './order-outbox.service';

/**
 * Dedicated Commerce Payments Subsystem:
 * - Buyer manual transfer proof submission (AWAITING_VERIFICATION, never PAID)
 * - Seller & Admin transfer proof review (optimistic lock + BOLA protection)
 * - Admin full & partial refund execution (amount bounds + immutable audit)
 */
@Injectable()
export class OrderPaymentsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly outbox: OrderOutboxService,
  ) {}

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
    if (
      !canTransitionPaymentStatus(
        payment.status,
        OrderPaymentStatus.REFUND_PENDING,
      )
    ) {
      throw new ConflictException(
        `Refund cannot be initiated when payment status is ${payment.status}.`,
      );
    }

    const requestedAmount = new Prisma.Decimal(dto.amount.toFixed(2));
    const originalAmount = new Prisma.Decimal(payment.amount);
    if (requestedAmount.lte(0) || requestedAmount.gt(originalAmount)) {
      throw new BadRequestException(
        `Refund amount must be between 0.01 and ${originalAmount.toString()} ${payment.currency}.`,
      );
    }

    const finalStatus = requestedAmount.eq(originalAmount)
      ? OrderPaymentStatus.REFUNDED
      : OrderPaymentStatus.PARTIALLY_REFUNDED;

    return this.prisma.$transaction(async (tx) => {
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
          refundedAmount: requestedAmount.toString(),
          currency: payment.currency,
          paymentStatus: finalStatus,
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
