import {
  BadGatewayException,
  BadRequestException,
  ConflictException,
  ForbiddenException,
  GatewayTimeoutException,
  HttpException,
  Injectable,
  NotFoundException,
  Optional,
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
import { PaymobGatewayConfig } from '../../core/payments/paymob/paymob.config';
import {
  PaymobConfigError,
  PaymobGatewayError,
  PaymobNetworkError,
  PaymobSignatureError,
  PaymobTimeoutError,
  PaymobValidationError,
} from '../../core/payments/paymob/paymob.errors';
import { PaymobGatewayService } from '../../core/payments/paymob/paymob-gateway.service';
import {
  PaymobBillingData,
  PaymobOfficialWebhookObj,
  PaymobPaymentMethod,
} from '../../core/payments/paymob/paymob.types';
import {
  CreatePaymentIntentDto,
  RequestRefundDto,
  TransactionPaymentWebhookPayload,
} from './dto/transaction-payment.dto';
import {
  MockPaymentProviderAdapter,
  PaymobPaymentProviderAdapter,
} from './payment-provider.adapter';

@Injectable()
export class TransactionPaymentsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly configService: ConfigService,
    private readonly providerAdapter: MockPaymentProviderAdapter,
    @Optional() private readonly paymobAdapter?: PaymobPaymentProviderAdapter,
    @Optional() private readonly paymobGateway?: PaymobGatewayService,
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

  private normalizePaymobMethods(
    dto: CreatePaymentIntentDto,
  ): PaymobPaymentMethod[] {
    const raw =
      Array.isArray(dto.methods) && dto.methods.length > 0
        ? dto.methods
        : dto.paymentMethod
          ? [dto.paymentMethod]
          : (['CARD'] as PaymobPaymentMethod[]);
    const normalized: PaymobPaymentMethod[] = [];
    for (const m of raw) {
      const upper = String(m).trim().toUpperCase();
      if (upper !== 'CARD' && upper !== 'WALLET') {
        throw new BadRequestException(`Unsupported Paymob payment method: ${m}`);
      }
      if (!normalized.includes(upper)) normalized.push(upper);
    }
    return normalized;
  }

  private async resolveBuyerBillingData(
    userId: string,
  ): Promise<PaymobBillingData> {
    let user: {
      fullName?: string | null;
      email?: string | null;
      phone?: string | null;
    } | null = null;
    try {
      const prismaAny = this.prisma as any;
      if (prismaAny?.user?.findUnique) {
        user = await prismaAny.user.findUnique({
          where: { id: userId },
          select: { fullName: true, email: true, phone: true },
        });
      }
    } catch {
      user = null;
    }
    const parts = (user?.fullName ?? '').trim().split(/\s+/).filter(Boolean);
    return {
      firstName: parts[0] || 'DealOne',
      lastName: parts.length > 1 ? parts.slice(1).join(' ') : 'Customer',
      phoneNumber: user?.phone?.trim() || '+201000000000',
      email: user?.email?.trim() || 'noreply@dealone.eg',
      city: 'Cairo',
      country: 'EG',
      street: 'NA',
    };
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

    const requestedProvider = dto.provider?.trim().toLowerCase();
    const nodeEnv =
      this.configService.get<string>('NODE_ENV') ??
      process.env.NODE_ENV ??
      'development';
    if (requestedProvider === 'mock' && nodeEnv === 'production') {
      throw new BadRequestException(
        'Mock payment provider is disabled in production',
      );
    }
    if (
      requestedProvider &&
      requestedProvider !== 'paymob' &&
      requestedProvider !== 'mock'
    ) {
      throw new BadRequestException(
        `Unsupported payment provider: ${dto.provider}`,
      );
    }
    const usePaymob =
      requestedProvider === 'paymob' ||
      (!requestedProvider && Boolean(this.paymobAdapter));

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
    if (existing) {
      return usePaymob ? { ...existing, duplicate: true } : existing;
    }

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

    if (!usePaymob) {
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

    if (!this.paymobAdapter) {
      throw new ServiceUnavailableException(
        'Paymob payment adapter is not configured',
      );
    }

    const methods = this.normalizePaymobMethods(dto);
    const specialReference = `TX-${transactionId.slice(0, 8).toUpperCase()}-${Date.now()}-${crypto
      .randomBytes(3)
      .toString('hex')
      .toUpperCase()}`;

    let claimedIntent: any;
    try {
      claimedIntent = await this.prisma.$transaction(async (tx) => {
        const intent = await tx.transactionPaymentIntent.create({
          data: {
            transactionId,
            provider: 'paymob',
            providerIntentId: specialReference,
            paymentMode: dto.paymentMode ?? 'IN_APP',
            amount,
            currency,
            status: PaymentIntentStatus.CREATED,
            idempotencyKey: key,
            expiresAt: new Date(Date.now() + 60 * 60 * 1000),
          },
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
            summary: `Paymob payment intent created for ${amount.toString()} ${currency}`,
            payload: {
              paymentIntentId: intent.id,
              provider: 'paymob',
              specialReference,
              methods,
              amount: amount.toString(),
              currency,
            },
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
              provider: 'paymob',
              amount: amount.toString(),
              currency,
            },
          },
        });

        return intent;
      });
    } catch (err: any) {
      if (err?.code === 'P2002') {
        const raceExisting =
          await this.prisma.transactionPaymentIntent.findUnique({
            where: {
              uq_tx_pay_intent_idempotency: {
                transactionId,
                idempotencyKey: key,
              },
            },
            include: { attempts: true },
          });
        if (raceExisting) {
          return { ...raceExisting, duplicate: true };
        }
      }
      throw err;
    }

    const billingData = await this.resolveBuyerBillingData(userId);

    try {
      const providerResult = await this.paymobAdapter.createIntent({
        amount: amount.toString(),
        currency,
        transactionId,
        idempotencyKey: key,
        specialReference,
        methods,
        billingData,
        notificationUrl: dto.notificationUrl,
        redirectionUrl: dto.redirectionUrl,
      });

      const updated = await this.prisma.transactionPaymentIntent.update({
        where: { id: claimedIntent.id },
        data: {
          status: PaymentIntentStatus.REQUIRES_ACTION,
          version: { increment: 1 },
        },
      });
      const attempt = await this.prisma.transactionPaymentAttempt.create({
        data: {
          paymentIntentId: claimedIntent.id,
          provider: 'paymob',
          providerReference: providerResult.intentionId ?? specialReference,
          status: 'PENDING',
        },
      });

      return {
        ...updated,
        attempts: [attempt],
        checkoutUrl: providerResult.checkoutUrl,
        intentionId: providerResult.intentionId,
        paymentMethods: providerResult.paymentMethods ?? methods,
        duplicate: false,
      };
    } catch (err: any) {
      if (
        err instanceof PaymobTimeoutError ||
        err instanceof PaymobNetworkError
      ) {
        const isTimeout = err instanceof PaymobTimeoutError;
        await this.prisma.transactionPaymentIntent.update({
          where: { id: claimedIntent.id },
          data: {
            status: PaymentIntentStatus.PROCESSING,
            failureReason: isTimeout
              ? 'GATEWAY_TIMEOUT_PENDING_RECONCILIATION'
              : 'GATEWAY_NETWORK_PENDING_RECONCILIATION',
            version: { increment: 1 },
          },
        });
        await this.prisma.transactionPaymentAttempt.create({
          data: {
            paymentIntentId: claimedIntent.id,
            provider: 'paymob',
            providerReference: specialReference,
            status: 'PENDING',
            errorCode: err.code,
          },
        });
        if (isTimeout) {
          throw new GatewayTimeoutException(
            'Payment gateway timed out; status is pending reconciliation',
          );
        }
        throw new BadGatewayException(
          'Unable to reach payment gateway; status is pending reconciliation',
        );
      }

      if (err instanceof PaymobGatewayError) {
        await this.prisma.transactionPaymentIntent.update({
          where: { id: claimedIntent.id },
          data: {
            status: PaymentIntentStatus.FAILED,
            failedAt: new Date(),
            failureReason: err.code,
            version: { increment: 1 },
          },
        });
        await this.prisma.transactionPaymentAttempt.create({
          data: {
            paymentIntentId: claimedIntent.id,
            provider: 'paymob',
            providerReference: specialReference,
            status: 'FAILED',
            errorCode: err.code,
          },
        });
        throw new HttpException(err.message, err.statusCode);
      }

      throw err;
    }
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
    payload: TransactionPaymentWebhookPayload,
    rawPayload: string,
    signatureHex?: string,
  ) {
    const isOfficialPaymob =
      provider.trim().toLowerCase() === 'paymob' &&
      Boolean(
        payload?.obj &&
          typeof payload.obj === 'object' &&
          payload.obj.id !== undefined,
      );

    if (isOfficialPaymob) {
      return this.processPaymobWebhook(
        payload.obj as PaymobOfficialWebhookObj,
        payload,
        signatureHex,
      );
    }

    this.verifyWebhookSignature(rawPayload, signatureHex);

    if (
      !payload.providerEventId ||
      !payload.providerIntentId ||
      !payload.outcome ||
      !payload.amount ||
      !payload.currency
    ) {
      throw new BadRequestException(
        'Webhook requires providerEventId, providerIntentId, outcome, amount, and currency',
      );
    }

    const dto = {
      providerEventId: payload.providerEventId,
      providerIntentId: payload.providerIntentId,
      outcome: payload.outcome,
      amount: payload.amount,
      currency: payload.currency,
      failureReason: payload.failureReason,
    };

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

  private async processPaymobWebhook(
    obj: PaymobOfficialWebhookObj,
    rawEnvelope: TransactionPaymentWebhookPayload,
    signatureHex?: string,
  ) {
    const gateway =
      this.paymobGateway ??
      new PaymobGatewayService(new PaymobGatewayConfig(this.configService));

    try {
      gateway.verifyWebhookSignature(obj, signatureHex);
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
    const providerIntentId = String(
      obj.order?.merchant_order_id ?? obj.order?.id ?? '',
    ).trim();
    const currency = String(obj.currency ?? '').trim();

    if (!providerIntentId.startsWith('TX-')) {
      throw new BadRequestException(
        'Cross-domain reference rejected: expected prefix TX-',
      );
    }

    let mappedStatus:
      | 'PROCESSING'
      | 'SUCCEEDED'
      | 'FAILED'
      | 'CANCELLED'
      | 'REFUNDED';
    if (obj.is_refunded === true) {
      mappedStatus = 'REFUNDED';
    } else if (obj.is_voided === true) {
      mappedStatus = 'CANCELLED';
    } else if (obj.pending === true && obj.success !== true) {
      mappedStatus = 'PROCESSING';
    } else if (obj.success === true && !obj.error_occured) {
      mappedStatus = 'SUCCEEDED';
    } else {
      mappedStatus = 'FAILED';
    }

    const webhookEventKey =
      mappedStatus === 'PROCESSING'
        ? `${providerEventId}:pending`
        : providerEventId;

    const existingEvent = await this.prisma.paymentWebhookEvent.findUnique({
      where: {
        uq_payment_webhook_provider_event: {
          provider: 'paymob',
          providerEventId: webhookEventKey,
        },
      },
    });
    if (existingEvent) {
      return { deduplicated: true, eventId: existingEvent.id };
    }

    const intent = await this.prisma.transactionPaymentIntent.findUnique({
      where: { providerIntentId },
    });
    if (!intent) {
      throw new NotFoundException('Payment intent not found for webhook');
    }

    try {
      gateway.validatePaymentReference(
        'TX',
        intent.providerIntentId ?? providerIntentId,
        providerIntentId,
      );
      gateway.validatePaymentCurrency(intent.currency, currency);
      gateway.validatePaymentAmount(Number(intent.amount), obj.amount_cents);
    } catch (err: any) {
      if (err instanceof PaymobValidationError) {
        throw new BadRequestException(err.message);
      }
      throw err;
    }

    const failureReason =
      (obj as any).data?.message ??
      (mappedStatus === 'CANCELLED'
        ? 'CANCELLED_BY_PROVIDER'
        : mappedStatus === 'FAILED'
          ? 'Provider failed'
          : undefined);

    return this.prisma.$transaction(async (tx) => {
      await tx.paymentWebhookEvent.create({
        data: {
          provider: 'paymob',
          providerEventId: webhookEventKey,
          eventType: `payment.${mappedStatus.toLowerCase()}`,
          paymentIntentId: intent.id,
          payload: rawEnvelope as unknown as Prisma.InputJsonValue,
        },
      });

      if (mappedStatus === 'REFUNDED') {
        await tx.transactionPaymentAttempt.create({
          data: {
            paymentIntentId: intent.id,
            provider: 'paymob',
            providerReference: providerEventId,
            status: 'REFUNDED',
          },
        });
        await tx.transactionEvent.create({
          data: {
            transactionId: intent.transactionId,
            eventType: 'PAYMENT_REFUNDED',
            actorType: 'SYSTEM',
            summary: 'Payment refunded via paymob',
            payload: { paymentIntentId: intent.id, providerEventId },
          },
        });
        await tx.outboxEvent.create({
          data: {
            aggregateType: 'TransactionPaymentIntent',
            aggregateId: intent.id,
            eventType: 'payment.refunded',
            payload: {
              paymentIntentId: intent.id,
              transactionId: intent.transactionId,
              status: 'REFUNDED',
            },
          },
        });
        return {
          deduplicated: false,
          paymentIntentId: intent.id,
          status: 'REFUNDED',
        };
      }

      if (intent.status === PaymentIntentStatus.SUCCEEDED) {
        return {
          deduplicated: false,
          ignoredOutOfOrder: true,
          status: intent.status,
        };
      }

      const nextStatus =
        mappedStatus === 'SUCCEEDED'
          ? PaymentIntentStatus.SUCCEEDED
          : mappedStatus === 'PROCESSING'
            ? PaymentIntentStatus.PROCESSING
            : mappedStatus === 'CANCELLED'
              ? PaymentIntentStatus.CANCELLED
              : PaymentIntentStatus.FAILED;

      const lock = await tx.transactionPaymentIntent.updateMany({
        where: { id: intent.id, version: intent.version },
        data: {
          status: nextStatus,
          ...(nextStatus === PaymentIntentStatus.SUCCEEDED
            ? { succeededAt: new Date() }
            : {}),
          ...(nextStatus === PaymentIntentStatus.FAILED ||
          nextStatus === PaymentIntentStatus.CANCELLED
            ? {
                failedAt: new Date(),
                failureReason: failureReason ?? 'Provider failed',
              }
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
          provider: 'paymob',
          providerReference: providerEventId,
          status: nextStatus,
          errorCode: failureReason ?? null,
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
          summary: `Payment ${nextStatus} via paymob`,
          payload: {
            paymentIntentId: intent.id,
            providerEventId,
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

      return {
        deduplicated: false,
        paymentIntentId: intent.id,
        status: nextStatus,
      };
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
