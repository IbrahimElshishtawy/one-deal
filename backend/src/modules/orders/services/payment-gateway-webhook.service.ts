import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
  Optional,
  ServiceUnavailableException,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';
import {
  OrderPaymentMethod,
  OrderPaymentStatus,
  Prisma,
} from '@prisma/client';
import { PrismaService } from '../../../core/database/prisma.service';
import { PaymobGatewayConfig } from '../../../core/payments/paymob/paymob.config';
import {
  PaymobConfigError,
  PaymobSignatureError,
  PaymobValidationError,
} from '../../../core/payments/paymob/paymob.errors';
import { PaymobGatewayService } from '../../../core/payments/paymob/paymob-gateway.service';
import { PaymobOfficialWebhookObj } from '../../../core/payments/paymob/paymob.types';
import { canTransitionPaymentStatus } from '../order-state-machine';
import { OrderOutboxService } from './order-outbox.service';

export interface PaymentWebhookPayload {
  providerName: string;
  providerEventId: string;
  providerReference: string;
  paymentSessionId: string;
  outcome: 'SUCCEEDED' | 'FAILED' | 'EXPIRED';
  amount: string;
  currency: string;
}

/**
 * Provider-Neutral Online Payment Gateway Webhook Boundary.
 * Ready for Paymob / Fawry / Kashier / Geidea adapter wiring once live keys are configured.
 * Enforces:
 * - Timing-safe HMAC-SHA256 signature verification (never trusts unsigned webhooks)
 * - Unique providerEventId replay deduplication
 * - Authoritative server-side amount & currency verification
 * - Optimistic locking + transactional OutboxEvent emission
 */
@Injectable()
export class PaymentGatewayWebhookService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly configService: ConfigService,
    private readonly outbox: OrderOutboxService,
    @Optional() private readonly paymobGateway?: PaymobGatewayService,
  ) {}

  verifySignature(rawPayload: string, signatureHex?: string): void {
    const secret = this.configService.get<string>('PAYMENT_WEBHOOK_SECRET');
    if (!secret || secret.trim().length < 16) {
      throw new ServiceUnavailableException(
        'Online payment gateway webhook secret is not configured.',
      );
    }
    if (!signatureHex || !/^[a-fA-F0-9]{64}$/.test(signatureHex.trim())) {
      throw new UnauthorizedException('Missing or malformed webhook signature.');
    }

    const expected = crypto
      .createHmac('sha256', secret.trim())
      .update(rawPayload)
      .digest('hex');

    const a = Buffer.from(expected, 'hex');
    const b = Buffer.from(signatureHex.trim().toLowerCase(), 'hex');
    if (a.length !== b.length || !crypto.timingSafeEqual(a, b)) {
      throw new UnauthorizedException('Invalid webhook signature.');
    }
  }

  async processVerifiedWebhook(
    payload: PaymentWebhookPayload,
    rawPayload: string,
    signatureHex?: string,
  ) {
    this.verifySignature(rawPayload, signatureHex);

    // 1. Replay deduplication by unique providerEventId
    const existingEvent = await this.prisma.orderPayment.findUnique({
      where: { providerEventId: payload.providerEventId },
    });
    if (existingEvent) {
      return {
        deduplicated: true,
        paymentId: existingEvent.id,
        status: existingEvent.status,
      };
    }

    // 2. Locate payment by opaque server-generated paymentSessionId
    const payment = await this.prisma.orderPayment.findUnique({
      where: { paymentSessionId: payload.paymentSessionId },
    });
    if (!payment) {
      throw new NotFoundException('Payment session not found.');
    }
    if (payment.method !== OrderPaymentMethod.ONLINE_GATEWAY) {
      throw new BadRequestException(
        'Webhook received for a non-gateway payment method.',
      );
    }

    // 3. Authoritative amount & currency verification
    const incomingAmount = new Prisma.Decimal(payload.amount);
    const expectedAmount = new Prisma.Decimal(payment.amount);
    if (!incomingAmount.eq(expectedAmount)) {
      throw new BadRequestException(
        `Webhook amount mismatch: expected ${expectedAmount.toString()}, received ${incomingAmount.toString()}.`,
      );
    }
    if (payload.currency.toUpperCase() !== payment.currency.toUpperCase()) {
      throw new BadRequestException(
        `Webhook currency mismatch: expected ${payment.currency}, received ${payload.currency}.`,
      );
    }

    const targetStatus: OrderPaymentStatus =
      payload.outcome === 'SUCCEEDED'
        ? OrderPaymentStatus.PAID
        : payload.outcome === 'EXPIRED'
          ? OrderPaymentStatus.EXPIRED
          : OrderPaymentStatus.FAILED;

    // Allow PENDING -> PROCESSING -> target or PROCESSING -> target
    const validFromPending =
      payment.status === OrderPaymentStatus.PENDING &&
      (targetStatus === OrderPaymentStatus.PAID ||
        targetStatus === OrderPaymentStatus.FAILED ||
        targetStatus === OrderPaymentStatus.EXPIRED);
    if (
      !validFromPending &&
      !canTransitionPaymentStatus(payment.status, targetStatus)
    ) {
      throw new ConflictException(
        `Invalid webhook transition from ${payment.status} to ${targetStatus}.`,
      );
    }

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.orderPayment.updateMany({
        where: { id: payment.id, version: payment.version },
        data: {
          status: targetStatus,
          providerName: payload.providerName,
          providerReference: payload.providerReference,
          providerEventId: payload.providerEventId,
          version: { increment: 1 },
        },
      });
      if (updated.count === 0) {
        throw new ConflictException('Concurrent webhook processing detected.');
      }

      await tx.order.update({
        where: { id: payment.orderId },
        data: { paymentStatus: targetStatus },
      });

      await this.outbox.emit(
        tx,
        'order_payment',
        payment.id,
        'ORDER_PAYMENT_WEBHOOK_PROCESSED',
        {
          orderId: payment.orderId,
          paymentId: payment.id,
          providerName: payload.providerName,
          providerEventId: payload.providerEventId,
          status: targetStatus,
        },
      );

      return {
        deduplicated: false,
        paymentId: payment.id,
        orderId: payment.orderId,
        status: targetStatus,
      };
    });
  }

  async processPaymobWebhook(
    payload: { type?: string; obj?: Record<string, any> },
    incomingHmac?: string,
  ) {
    if (!payload?.obj || typeof payload.obj !== 'object' || payload.obj.id === undefined) {
      throw new BadRequestException('Invalid Paymob webhook payload');
    }

    const obj = payload.obj as PaymobOfficialWebhookObj;
    const gateway =
      this.paymobGateway ??
      new PaymobGatewayService(new PaymobGatewayConfig(this.configService));

    try {
      gateway.verifyWebhookSignature(obj, incomingHmac);
    } catch (err: any) {
      if (
        err instanceof PaymobSignatureError ||
        err instanceof PaymobConfigError
      ) {
        throw new UnauthorizedException(err.message);
      }
      throw err;
    }

    const providerEventId = String(obj.id);
    const rawRef = String(
      obj.order?.merchant_order_id ?? obj.order?.id ?? '',
    ).trim();

    if (!rawRef.startsWith('ORD-')) {
      throw new BadRequestException(
        'Cross-domain reference rejected: expected prefix ORD-',
      );
    }

    const paymentSessionId = rawRef.slice(4);
    const isPending = obj.pending === true && obj.success !== true;

    if (obj.is_refunded === true) {
      return { deduplicated: false, ignoredRefundWebhook: true };
    }

    if (!isPending) {
      const existingEvent = await this.prisma.orderPayment.findUnique({
        where: { providerEventId },
      });
      if (existingEvent) {
        return {
          deduplicated: true,
          paymentId: existingEvent.id,
          status: existingEvent.status,
        };
      }
    }

    const payment = await this.prisma.orderPayment.findUnique({
      where: { paymentSessionId },
    });
    if (!payment) {
      throw new NotFoundException('Payment session not found.');
    }
    if (payment.method !== OrderPaymentMethod.ONLINE_GATEWAY) {
      throw new BadRequestException(
        'Webhook received for a non-gateway payment method.',
      );
    }

    try {
      gateway.validatePaymentReference(
        'ORD',
        `ORD-${payment.paymentSessionId}`,
        rawRef,
      );
      gateway.validatePaymentCurrency(payment.currency, obj.currency);
      gateway.validatePaymentAmount(Number(payment.amount), obj.amount_cents);
    } catch (err: any) {
      if (err instanceof PaymobValidationError) {
        throw new BadRequestException(err.message);
      }
      throw err;
    }

    if (payment.status === OrderPaymentStatus.PAID) {
      return {
        deduplicated: true,
        paymentId: payment.id,
        status: OrderPaymentStatus.PAID,
      };
    }

    const targetStatus: OrderPaymentStatus = isPending
      ? OrderPaymentStatus.PROCESSING
      : obj.is_voided === true
        ? OrderPaymentStatus.FAILED
        : obj.success === true && !obj.error_occured
          ? OrderPaymentStatus.PAID
          : OrderPaymentStatus.FAILED;

    return this.prisma.$transaction(async (tx) => {
      const updated = await tx.orderPayment.updateMany({
        where: { id: payment.id, version: payment.version },
        data: {
          status: targetStatus,
          providerName: 'paymob',
          providerReference: providerEventId,
          ...(isPending ? {} : { providerEventId }),
          version: { increment: 1 },
        },
      });
      if (updated.count === 0) {
        throw new ConflictException('Concurrent webhook processing detected.');
      }

      await tx.order.update({
        where: { id: payment.orderId },
        data: { paymentStatus: targetStatus },
      });

      await this.outbox.emit(
        tx,
        'order_payment',
        payment.id,
        'ORDER_PAYMENT_WEBHOOK_PROCESSED',
        {
          orderId: payment.orderId,
          paymentId: payment.id,
          providerName: 'paymob',
          providerEventId,
          status: targetStatus,
        },
      );

      return {
        deduplicated: false,
        paymentId: payment.id,
        orderId: payment.orderId,
        status: targetStatus,
      };
    });
  }
}
