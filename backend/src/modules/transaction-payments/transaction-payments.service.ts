import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  NotFoundException,
  ServiceUnavailableException,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  PaymentIntentStatus,
  Prisma,
  TransactionRefundStatus,
  UnifiedTransactionStatus,
} from '@prisma/client';
import * as crypto from 'crypto';
import { PrismaService } from '../../core/database/prisma.service';
import {
  CreatePaymentIntentDto,
  RequestRefundDto,
  TransactionPaymentWebhookDto,
} from './dto/transaction-payment.dto';
import { MockPaymentProviderAdapter } from './payment-provider.adapter';

@Injectable()
export class TransactionPaymentsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly configService: ConfigService,
    private readonly providerAdapter: MockPaymentProviderAdapter,
  ) {}

  private async verifyParticipant(userId: string, transactionId: string) {
    const tx = await this.prisma.commerceTransaction.findUnique({
      where: { id: transactionId },
      include: { agreement: true },
    });
    if (!tx) throw new NotFoundException('Transaction not found');

    if (tx.buyerUserId === userId) {
      return { transaction: tx, role: 'BUYER' as const };
    }
    const member = await this.prisma.accountMember.findFirst({
      where: { userId, accountId: tx.sellerAccountId },
      select: { id: true },
    });
    if (member) {
      return { transaction: tx, role: 'SELLER' as const };
    }
    throw new ForbiddenException(
      'You are not an authorized participant in this transaction',
    );
  }

  async createPaymentIntent(
    userId: string,
    transactionId: string,
    dto: CreatePaymentIntentDto,
    idempotencyKey?: string,
  ) {
    if (!idempotencyKey || idempotencyKey.trim().length < 4) {
      throw new BadRequestException('Idempotency-Key header is required');
    }
    const key = idempotencyKey.trim();

    const { transaction, role } = await this.verifyParticipant(
      userId,
      transactionId,
    );
    if (role !== 'BUYER') {
      throw new ForbiddenException('Only the buyer can initiate payment');
    }

    const existing = await this.prisma.transactionPaymentIntent.findUnique({
      where: {
        uq_tx_pay_intent_idempotency: { transactionId, idempotencyKey: key },
      },
      include: { attempts: true },
    });
    if (existing) return existing;

    // Authoritative server-side Decimal amount from Agreement or Accepted Offer (NEVER trust client)
    let amount: Prisma.Decimal | null = transaction.agreement?.totalAmount ?? null;
    let currency = transaction.agreement?.currency ?? 'EGP';

    if (!amount && transaction.acceptedOfferId) {
      const offer = await this.prisma.offer.findUnique({
        where: { id: transaction.acceptedOfferId },
        select: { totalAmount: true, currency: true },
      });
      if (offer) {
        amount = offer.totalAmount;
        currency = offer.currency;
      }
    }

    if (!amount || amount.lte(0)) {
      throw new BadRequestException(
        'Cannot create payment intent without a valid agreed transaction amount',
      );
    }

    const providerResult = await this.providerAdapter.createIntent({
      amount: amount.toString(),
      currency,
      transactionId,
      idempotencyKey: key,
    });

    return this.prisma.$transaction(async (tx) => {
      const intent = await tx.transactionPaymentIntent.create({
        data: {
          transactionId,
          provider: dto.provider ?? providerResult.provider,
          providerIntentId: providerResult.providerIntentId,
          paymentMode: dto.paymentMode ?? 'IN_APP',
          amount,
          currency,
          status: providerResult.requiresAction
            ? PaymentIntentStatus.REQUIRES_ACTION
            : PaymentIntentStatus.CREATED,
          idempotencyKey: key,
          expiresAt: new Date(Date.now() + 60 * 60 * 1000),
          attempts: {
            create: {
              provider: providerResult.provider,
              providerReference: providerResult.providerIntentId,
              status: 'INITIATED',
            },
          },
        },
        include: { attempts: true },
      });

      await tx.commerceTransaction.update({
        where: { id: transactionId },
        data: {
          mainStatus: UnifiedTransactionStatus.PAYMENT_PENDING,
          currentStatus: UnifiedTransactionStatus.PAYMENT_PENDING,
          version: { increment: 1 },
        },
      });

      await tx.transactionEvent.create({
        data: {
          transactionId,
          eventType: 'PAYMENT_INTENT_CREATED',
          actorType: 'BUYER',
          actorId: userId,
          toStatus: UnifiedTransactionStatus.PAYMENT_PENDING,
          summary: `Payment intent created for ${amount.toString()} ${currency}`,
          payload: { paymentIntentId: intent.id, amount: amount.toString(), currency },
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'TransactionPaymentIntent',
          aggregateId: intent.id,
          eventType: 'payment.requested',
          payload: {
            paymentIntentId: intent.id,
            transactionId,
            amount: amount.toString(),
            currency,
          },
        },
      });

      return intent;
    });
  }

  async listPayments(userId: string, transactionId: string) {
    await this.verifyParticipant(userId, transactionId);
    return this.prisma.transactionPaymentIntent.findMany({
      where: { transactionId },
      orderBy: { createdAt: 'desc' },
      include: { attempts: true, refunds: true },
    });
  }

  async getPaymentById(
    userId: string,
    transactionId: string,
    paymentId: string,
  ) {
    await this.verifyParticipant(userId, transactionId);
    const payment = await this.prisma.transactionPaymentIntent.findFirst({
      where: { id: paymentId, transactionId },
      include: { attempts: true, refunds: true },
    });
    if (!payment) throw new NotFoundException('Payment intent not found');
    return payment;
  }

  async cancelPaymentIntent(userId: string, paymentId: string) {
    const payment = await this.prisma.transactionPaymentIntent.findUnique({
      where: { id: paymentId },
    });
    if (!payment) throw new NotFoundException('Payment intent not found');

    const { role } = await this.verifyParticipant(userId, payment.transactionId);
    if (role !== 'BUYER') {
      throw new ForbiddenException('Only the buyer can cancel a payment intent');
    }

    if (
      payment.status !== PaymentIntentStatus.CREATED &&
      payment.status !== PaymentIntentStatus.REQUIRES_ACTION
    ) {
      throw new ConflictException(
        `Cannot cancel payment intent in status ${payment.status}`,
      );
    }

    const res = await this.prisma.transactionPaymentIntent.updateMany({
      where: { id: payment.id, version: payment.version },
      data: {
        status: PaymentIntentStatus.CANCELLED,
        version: { increment: 1 },
      },
    });
    if (res.count === 0) {
      throw new ConflictException('Concurrent payment update detected');
    }
    return { id: payment.id, status: PaymentIntentStatus.CANCELLED };
  }

  verifyWebhookSignature(rawPayload: string, signatureHex?: string): void {
    const secret = this.configService.get<string>('PAYMENT_WEBHOOK_SECRET');
    if (!secret || secret.trim().length < 16) {
      throw new ServiceUnavailableException(
        'Payment webhook secret is not configured',
      );
    }
    if (!signatureHex || !/^[a-fA-F0-9]{64}$/.test(signatureHex.trim())) {
      throw new UnauthorizedException('Missing or malformed webhook signature');
    }
    const expected = crypto
      .createHmac('sha256', secret.trim())
      .update(rawPayload)
      .digest('hex');
    const a = Buffer.from(expected, 'hex');
    const b = Buffer.from(signatureHex.trim().toLowerCase(), 'hex');
    if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) {
      throw new UnauthorizedException('Invalid webhook signature');
    }
  }

  async processWebhook(
    provider: string,
    dto: TransactionPaymentWebhookDto,
    rawPayload: string,
    signatureHex?: string,
  ) {
    this.verifyWebhookSignature(rawPayload, signatureHex);

    const existingEvent = await this.prisma.paymentWebhookEvent.findUnique({
      where: {
        uq_payment_webhook_provider_event: {
          provider,
          providerEventId: dto.providerEventId,
        },
      },
    });
    if (existingEvent) {
      return { deduplicated: true, eventId: existingEvent.id };
    }

    const intent = await this.prisma.transactionPaymentIntent.findUnique({
      where: { providerIntentId: dto.providerIntentId },
    });
    if (!intent) {
      throw new NotFoundException('Payment intent not found for webhook');
    }

    // Verify authoritative amount & currency (Decimal comparison)
    const webhookAmount = new Prisma.Decimal(dto.amount);
    if (
      !webhookAmount.equals(intent.amount) ||
      dto.currency.toUpperCase() !== intent.currency.toUpperCase()
    ) {
      throw new BadRequestException(
        'Webhook amount or currency does not match payment intent',
      );
    }

    return this.prisma.$transaction(async (tx) => {
      await tx.paymentWebhookEvent.create({
        data: {
          provider,
          providerEventId: dto.providerEventId,
          eventType: `payment.${dto.outcome.toLowerCase()}`,
          paymentIntentId: intent.id,
          payload: dto as unknown as Prisma.InputJsonValue,
        },
      });

      // Out-of-order protection: never downgrade a SUCCEEDED payment
      if (intent.status === PaymentIntentStatus.SUCCEEDED) {
        return {
          deduplicated: false,
          ignoredOutOfOrder: true,
          status: intent.status,
        };
      }

      const nextStatus = dto.outcome as PaymentIntentStatus;
      const lock = await tx.transactionPaymentIntent.updateMany({
        where: { id: intent.id, version: intent.version },
        data: {
          status: nextStatus,
          ...(nextStatus === PaymentIntentStatus.SUCCEEDED
            ? { succeededAt: new Date() }
            : {}),
          ...(nextStatus === PaymentIntentStatus.FAILED
            ? { failedAt: new Date(), failureReason: dto.failureReason ?? 'Provider failed' }
            : {}),
          version: { increment: 1 },
        },
      });
      if (lock.count === 0) {
        throw new ConflictException('Concurrent webhook update conflict');
      }

      await tx.transactionPaymentAttempt.create({
        data: {
          paymentIntentId: intent.id,
          provider,
          providerReference: dto.providerEventId,
          status: nextStatus,
          errorCode: dto.failureReason ?? null,
        },
      });

      if (nextStatus === PaymentIntentStatus.SUCCEEDED) {
        await tx.commerceTransaction.update({
          where: { id: intent.transactionId },
          data: {
            mainStatus: UnifiedTransactionStatus.IN_PROGRESS,
            currentStatus: UnifiedTransactionStatus.IN_PROGRESS,
            version: { increment: 1 },
          },
        });
      }

      await tx.transactionEvent.create({
        data: {
          transactionId: intent.transactionId,
          eventType: `PAYMENT_${nextStatus}`,
          actorType: 'SYSTEM',
          toStatus:
            nextStatus === PaymentIntentStatus.SUCCEEDED
              ? UnifiedTransactionStatus.IN_PROGRESS
              : undefined,
          summary: `Payment ${nextStatus} via ${provider}`,
          payload: {
            paymentIntentId: intent.id,
            providerEventId: dto.providerEventId,
          },
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'TransactionPaymentIntent',
          aggregateId: intent.id,
          eventType: `payment.${nextStatus.toLowerCase()}`,
          payload: {
            paymentIntentId: intent.id,
            transactionId: intent.transactionId,
            status: nextStatus,
          },
        },
      });

      return { deduplicated: false, paymentIntentId: intent.id, status: nextStatus };
    });
  }

  async requestRefund(
    userId: string,
    paymentId: string,
    dto: RequestRefundDto,
    idempotencyKey?: string,
  ) {
    if (!idempotencyKey || idempotencyKey.trim().length < 4) {
      throw new BadRequestException('Idempotency-Key header is required');
    }
    const key = idempotencyKey.trim();

    const payment = await this.prisma.transactionPaymentIntent.findUnique({
      where: { id: paymentId },
      include: { refunds: true },
    });
    if (!payment) throw new NotFoundException('Payment intent not found');

    await this.verifyParticipant(userId, payment.transactionId);

    if (payment.status !== PaymentIntentStatus.SUCCEEDED) {
      throw new ConflictException(
        'Refunds can only be requested on SUCCEEDED payments',
      );
    }

    const existing = await this.prisma.transactionRefund.findUnique({
      where: {
        uq_tx_refund_idempotency: { paymentIntentId: paymentId, idempotencyKey: key },
      },
    });
    if (existing) return existing;

    const alreadyRefunded = payment.refunds
      .filter(
        (r) =>
          r.status !== TransactionRefundStatus.FAILED &&
          r.status !== TransactionRefundStatus.CANCELLED,
      )
      .reduce((acc, r) => acc.plus(r.amount), new Prisma.Decimal(0));

    const requestedAmount =
      dto.amount !== undefined
        ? new Prisma.Decimal(dto.amount)
        : payment.amount.minus(alreadyRefunded);

    if (requestedAmount.lte(0)) {
      throw new ConflictException('Payment has already been fully refunded');
    }
    if (alreadyRefunded.plus(requestedAmount).gt(payment.amount)) {
      throw new BadRequestException(
        'Requested refund amount exceeds remaining refundable balance',
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const refund = await tx.transactionRefund.create({
        data: {
          paymentIntentId: payment.id,
          amount: requestedAmount,
          currency: payment.currency,
          reason: dto.reason.trim(),
          status: TransactionRefundStatus.REQUESTED,
          idempotencyKey: key,
          requestedById: userId,
        },
      });

      await tx.transactionEvent.create({
        data: {
          transactionId: payment.transactionId,
          eventType: 'REFUND_REQUESTED',
          actorType: 'BUYER',
          actorId: userId,
          summary: `Refund of ${requestedAmount.toString()} ${payment.currency} requested`,
          payload: { refundId: refund.id, amount: requestedAmount.toString() },
        },
      });

      await tx.outboxEvent.create({
        data: {
          aggregateType: 'TransactionRefund',
          aggregateId: refund.id,
          eventType: 'refund.initiated',
          payload: {
            refundId: refund.id,
            paymentIntentId: payment.id,
            transactionId: payment.transactionId,
            amount: requestedAmount.toString(),
          },
        },
      });

      return refund;
    });
  }
}
