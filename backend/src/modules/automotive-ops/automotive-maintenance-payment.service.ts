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
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  MaintenanceInvoiceStatus,
  MaintenancePaymentStatus,
  Prisma,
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

export interface InitiateMaintenancePaymentDto {
  provider?: string;
  idempotencyKey?: string;
  methods?: PaymobPaymentMethod[];
  paymentMethod?: PaymobPaymentMethod;
  billingData?: Partial<PaymobBillingData>;
  notificationUrl?: string;
  redirectionUrl?: string;
}

export interface MaintenanceWebhookPayload {
  eventId?: string;
  providerReference?: string;
  invoiceId?: string;
  status?:
    | 'PENDING'
    | 'SUCCEEDED'
    | 'FAILED'
    | 'EXPIRED'
    | 'CANCELLED'
    | 'REFUNDED';
  amount?: number;
  currency?: string;
  failureReason?: string;
  timestamp?: number | string;
  obj?: Record<string, any>;
}

@Injectable()
export class AutomotiveMaintenancePaymentService {
  private readonly paymobGateway: PaymobGatewayService;

  constructor(
    private readonly prisma: PrismaService,
    private readonly configService: ConfigService,
    @Optional() paymobGateway?: PaymobGatewayService,
  ) {
    this.paymobGateway =
      paymobGateway ??
      new PaymobGatewayService(new PaymobGatewayConfig(configService));
  }

  private isSandboxConfigured(): boolean {
    const apiKey = this.configService.get<string>('PAYMOB_API_KEY') ?? '';
    const hmac = this.configService.get<string>('PAYMOB_HMAC_SECRET') ?? '';
    return (
      apiKey.length > 20 &&
      !apiKey.includes('placeholder') &&
      !apiKey.includes('test') &&
      hmac.length > 10 &&
      !hmac.includes('placeholder') &&
      !hmac.includes('test')
    );
  }

  private getWebhookSecret(): string {
    const envSecret =
      this.configService.get<string>('PAYMOB_HMAC_SECRET') ??
      process.env.PAYMOB_HMAC_SECRET ??
      '';
    const nodeEnv =
      this.configService.get<string>('NODE_ENV') ??
      process.env.NODE_ENV ??
      'development';

    if (nodeEnv === 'production') {
      if (
        !envSecret ||
        envSecret.includes('placeholder') ||
        envSecret.includes('test')
      ) {
        throw new UnauthorizedException(
          'Payment webhook HMAC secret is not configured in production',
        );
      }
      return envSecret;
    }

    return envSecret || 'dev_local_maintenance_webhook_hmac_secret';
  }

  static computeHmac(secret: string, rawPayload: string): string {
    return crypto.createHmac('sha512', secret).update(rawPayload).digest('hex');
  }

  /**
   * Computes Paymob's official 20-field concatenated HMAC-SHA512 signature.
   */
  static computePaymobOfficialHmac(
    secret: string,
    obj: Record<string, any>,
  ): string {
    const concatenated = [
      obj.amount_cents ?? '',
      obj.created_at ?? '',
      obj.currency ?? '',
      obj.error_occured ?? '',
      obj.has_parent_transaction ?? '',
      obj.id ?? '',
      obj.integration_id ?? '',
      obj.is_3d_secure ?? '',
      obj.is_auth ?? '',
      obj.is_capture ?? '',
      obj.is_refunded ?? '',
      obj.is_standalone_payment ?? '',
      obj.is_voided ?? '',
      obj.order?.id ?? '',
      obj.owner ?? '',
      obj.pending ?? '',
      obj.source_data?.pan ?? '',
      obj.source_data?.sub_type ?? '',
      obj.source_data?.type ?? '',
      obj.success ?? '',
    ].join('');

    return crypto
      .createHmac('sha512', secret)
      .update(concatenated)
      .digest('hex');
  }

  private normalizeMethods(
    dto: InitiateMaintenancePaymentDto,
  ): PaymobPaymentMethod[] {
    const rawList =
      Array.isArray(dto.methods) && dto.methods.length > 0
        ? dto.methods
        : dto.paymentMethod
          ? [dto.paymentMethod]
          : (['CARD'] as PaymobPaymentMethod[]);

    const normalized: PaymobPaymentMethod[] = [];
    for (const m of rawList) {
      const upper = String(m).trim().toUpperCase();
      if (upper !== 'CARD' && upper !== 'WALLET') {
        throw new BadRequestException(`Unsupported Paymob payment method: ${m}`);
      }
      if (!normalized.includes(upper)) {
        normalized.push(upper);
      }
    }
    return normalized;
  }

  private buildExistingAttemptResponse(
    existing: any,
    buyerUserId: string,
    invoiceId: string,
    fallbackMethods: PaymobPaymentMethod[],
  ) {
    if (existing.buyerUserId !== buyerUserId) {
      throw new ForbiddenException('Idempotency key belongs to another user');
    }
    if (existing.invoiceId !== invoiceId) {
      throw new ConflictException(
        'Idempotency key belongs to a different invoice',
      );
    }

    const raw =
      existing.rawWebhookPayload &&
      typeof existing.rawWebhookPayload === 'object'
        ? (existing.rawWebhookPayload as Record<string, any>)
        : {};
    const meta =
      raw.gatewayMeta && typeof raw.gatewayMeta === 'object'
        ? (raw.gatewayMeta as Record<string, any>)
        : {};

    return {
      attempt: { ...existing, amount: Number(existing.amount) },
      checkoutUrl:
        typeof meta.checkoutUrl === 'string' ? meta.checkoutUrl : null,
      intentionId:
        typeof meta.intentionId === 'string' ? meta.intentionId : null,
      paymentMethods: Array.isArray(meta.methods)
        ? meta.methods
        : fallbackMethods,
      duplicate: true,
      sandboxConfigured: this.isSandboxConfigured(),
    };
  }

  private async resolveBillingData(
    buyerUserId: string,
    override?: Partial<PaymobBillingData>,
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
          where: { id: buyerUserId },
          select: { fullName: true, email: true, phone: true },
        });
      }
    } catch {
      user = null;
    }

    const nameParts = (user?.fullName ?? '').trim().split(/\s+/).filter(Boolean);
    const firstName =
      override?.firstName?.trim() || nameParts[0] || 'DealOne';
    const lastName =
      override?.lastName?.trim() ||
      (nameParts.length > 1 ? nameParts.slice(1).join(' ') : 'Customer');
    const phoneNumber =
      override?.phoneNumber?.trim() || user?.phone?.trim() || '+201000000000';
    const email =
      override?.email?.trim() || user?.email?.trim() || 'noreply@dealone.eg';

    return {
      firstName,
      lastName,
      phoneNumber,
      email,
      city: override?.city?.trim() || 'Cairo',
      country: override?.country?.trim() || 'EG',
      street: override?.street?.trim() || 'NA',
    };
  }

  async initiateInvoicePayment(
    buyerUserId: string,
    invoiceId: string,
    dto: InitiateMaintenancePaymentDto,
  ) {
    const invoice = await this.prisma.maintenanceInvoice.findUnique({
      where: { id: invoiceId },
    });
    if (!invoice) throw new NotFoundException('Maintenance invoice not found');
    if (invoice.buyerUserId !== buyerUserId) {
      throw new ForbiddenException('You do not own this maintenance invoice');
    }
    if (
      invoice.status === MaintenanceInvoiceStatus.PAID ||
      invoice.status === MaintenanceInvoiceStatus.VOID ||
      invoice.status === MaintenanceInvoiceStatus.REFUNDED
    ) {
      throw new ConflictException(
        `Invoice cannot be paid in status ${invoice.status}`,
      );
    }

    const methods = this.normalizeMethods(dto);
    const idempotencyKey =
      dto.idempotencyKey?.trim() ||
      `mnt_pay_${invoiceId}_${Date.now()}_${crypto.randomBytes(4).toString('hex')}`;

    const existing = await this.prisma.maintenancePaymentAttempt.findUnique({
      where: { idempotencyKey },
    });
    if (existing) {
      return this.buildExistingAttemptResponse(
        existing,
        buyerUserId,
        invoiceId,
        methods,
      );
    }

    const provider = (dto.provider ?? 'PAYMOB').toUpperCase();
    const providerReference = `MNT-PAY-${Date.now()}-${crypto
      .randomBytes(3)
      .toString('hex')
      .toUpperCase()}`;
    const expiresAt = new Date(Date.now() + 60 * 60 * 1000);

    let attempt: any;
    try {
      attempt = await this.prisma.$transaction(async (tx) => {
        const created = await tx.maintenancePaymentAttempt.create({
          data: {
            invoiceId: invoice.id,
            workOrderId: invoice.workOrderId,
            buyerUserId,
            providerAccountId: invoice.providerAccountId,
            provider,
            amount: invoice.totalAmount,
            currency: invoice.currency,
            status: MaintenancePaymentStatus.INITIATED,
            idempotencyKey,
            providerReference,
            expiresAt,
          },
        });

        await tx.maintenanceInvoice.update({
          where: { id: invoice.id },
          data: {
            status: MaintenanceInvoiceStatus.PENDING_PAYMENT,
            paymentIntentId: created.id,
          },
        });

        await tx.auditLog.create({
          data: {
            actorId: buyerUserId,
            actorType: 'user',
            action: 'MAINTENANCE_PAYMENT_INITIATED',
            targetEntity: 'MaintenanceInvoice',
            targetId: invoice.id,
            diffPayload: {
              attemptId: created.id,
              provider,
              providerReference,
              methods,
              amount: Number(invoice.totalAmount),
            } as Prisma.InputJsonValue,
          },
        });

        return created;
      });
    } catch (err: any) {
      if (err?.code === 'P2002') {
        const raceExisting =
          await this.prisma.maintenancePaymentAttempt.findUnique({
            where: { idempotencyKey },
          });
        if (raceExisting) {
          return this.buildExistingAttemptResponse(
            raceExisting,
            buyerUserId,
            invoiceId,
            methods,
          );
        }
      }
      throw err;
    }

    const billingData = await this.resolveBillingData(
      buyerUserId,
      dto.billingData,
    );

    try {
      const intention = await this.paymobGateway.createIntention({
        domain: 'MNT-PAY',
        specialReference: attempt.providerReference,
        idempotencyKey,
        amountEgp: Number(invoice.totalAmount),
        currency: invoice.currency,
        methods,
        billingData,
        notificationUrl: dto.notificationUrl,
        redirectionUrl: dto.redirectionUrl,
        extras: {
          invoiceId: invoice.id,
          workOrderId: invoice.workOrderId,
        },
      });

      const gatewayMeta = {
        intentionId: intention.intentionId,
        checkoutUrl: intention.checkoutUrl,
        integrationIds: intention.integrationIds,
        methods,
      };

      const updated = await this.prisma.maintenancePaymentAttempt.update({
        where: { id: attempt.id },
        data: {
          status: MaintenancePaymentStatus.PENDING,
          rawWebhookPayload: {
            gatewayMeta,
          } as unknown as Prisma.InputJsonValue,
        },
      });

      return {
        attempt: { ...updated, amount: Number(updated.amount) },
        checkoutUrl: intention.checkoutUrl,
        intentionId: intention.intentionId,
        paymentMethods: methods,
        duplicate: false,
        sandboxConfigured: this.isSandboxConfigured(),
      };
    } catch (err: any) {
      if (err instanceof PaymobTimeoutError) {
        await this.prisma.maintenancePaymentAttempt.update({
          where: { id: attempt.id },
          data: {
            status: MaintenancePaymentStatus.PENDING,
            failureReason: 'GATEWAY_TIMEOUT_PENDING_RECONCILIATION',
          },
        });
        throw new GatewayTimeoutException(
          'Payment gateway timed out; status is pending reconciliation',
        );
      }

      if (err instanceof PaymobNetworkError) {
        await this.prisma.maintenancePaymentAttempt.update({
          where: { id: attempt.id },
          data: {
            status: MaintenancePaymentStatus.PENDING,
            failureReason: 'GATEWAY_NETWORK_PENDING_RECONCILIATION',
          },
        });
        throw new BadGatewayException(
          'Unable to reach payment gateway; status is pending reconciliation',
        );
      }

      if (err instanceof PaymobGatewayError) {
        await this.prisma.$transaction(async (tx) => {
          await tx.maintenancePaymentAttempt.update({
            where: { id: attempt.id },
            data: {
              status: MaintenancePaymentStatus.FAILED,
              failureReason: err.code,
            },
          });
          const invRepo = tx.maintenanceInvoice as any;
          if (typeof invRepo.updateMany === 'function') {
            await invRepo.updateMany({
              where: {
                id: invoice.id,
                status: MaintenanceInvoiceStatus.PENDING_PAYMENT,
              },
              data: { status: MaintenanceInvoiceStatus.ISSUED },
            });
          } else {
            await tx.maintenanceInvoice.update({
              where: { id: invoice.id },
              data: { status: MaintenanceInvoiceStatus.ISSUED },
            });
          }
        });
        throw new HttpException(err.message, err.statusCode);
      }

      throw err;
    }
  }

  async listInvoicePayments(userId: string, invoiceId: string) {
    const invoice = await this.prisma.maintenanceInvoice.findUnique({
      where: { id: invoiceId },
    });
    if (!invoice) throw new NotFoundException('Invoice not found');

    if (invoice.buyerUserId !== userId) {
      const member = await this.prisma.account.findFirst({
        where: {
          id: invoice.providerAccountId,
          OR: [{ ownerUserId: userId }, { members: { some: { userId } } }],
        },
        select: { id: true },
      });
      if (!member) throw new ForbiddenException('Access denied');
    }

    const attempts = await this.prisma.maintenancePaymentAttempt.findMany({
      where: { invoiceId },
      orderBy: { createdAt: 'desc' },
    });
    return attempts.map((a) => ({ ...a, amount: Number(a.amount) }));
  }

  async handleMaintenancePaymentWebhook(
    provider: string,
    payload: MaintenanceWebhookPayload,
    incomingHmac?: string,
    webhookTimestampHeader?: string,
  ) {
    if (!incomingHmac?.trim()) {
      throw new UnauthorizedException('Missing webhook signature');
    }
    const isOfficialPaymobObj = Boolean(
      payload?.obj &&
        typeof payload.obj === 'object' &&
        payload.obj.id !== undefined,
    );

    if (isOfficialPaymobObj) {
      try {
        this.paymobGateway.verifyWebhookSignature(
          payload.obj as PaymobOfficialWebhookObj,
          incomingHmac,
        );
      } catch (err: any) {
        if (
          err instanceof PaymobSignatureError ||
          err instanceof PaymobConfigError
        ) {
          throw new UnauthorizedException(err.message);
        }
        throw err;
      }
    } else {
      const secret = this.getWebhookSecret();
      const expectedHmac = AutomotiveMaintenancePaymentService.computeHmac(
        secret,
        JSON.stringify({
          eventId: payload.eventId ?? '',
          providerReference: payload.providerReference ?? '',
          status: payload.status ?? '',
          amount: payload.amount ?? 0,
          timestamp: payload.timestamp ?? '',
        }),
      );

      const incomingBuf = Buffer.from(incomingHmac.trim(), 'utf8');
      const expectedBuf = Buffer.from(expectedHmac, 'utf8');
      if (
        incomingBuf.length !== expectedBuf.length ||
        !crypto.timingSafeEqual(incomingBuf, expectedBuf)
      ) {
        throw new UnauthorizedException('Invalid webhook signature');
      }
    }

    // Replay attack protection: reject timestamps older than 5 minutes
    const rawTs = webhookTimestampHeader ?? payload.timestamp;
    if (rawTs !== undefined && rawTs !== null && String(rawTs).trim() !== '') {
      const tsNum = Number(rawTs);
      const tsMs = tsNum < 1e12 ? tsNum * 1000 : tsNum;
      if (!Number.isFinite(tsMs) || Math.abs(Date.now() - tsMs) > 5 * 60 * 1000) {
        throw new UnauthorizedException('Stale or invalid webhook timestamp');
      }
    }

    let eventId = payload.eventId?.trim();
    let providerReference = payload.providerReference?.trim();
    let resolvedStatus = payload.status;
    let resolvedAmountCents =
      payload.amount !== undefined
        ? Math.round(Number(payload.amount) * 100)
        : undefined;
    let resolvedCurrency = payload.currency;
    let resolvedFailure = payload.failureReason;

    if (isOfficialPaymobObj) {
      const obj = payload.obj!;
      eventId = String(obj.id);
      providerReference = String(
        obj.order?.merchant_order_id ?? obj.order?.id ?? '',
      ).trim();
      resolvedAmountCents =
        obj.amount_cents !== undefined ? Number(obj.amount_cents) : undefined;
      resolvedCurrency = obj.currency ? String(obj.currency) : undefined;
      if (obj.is_refunded === true) {
        resolvedStatus = 'REFUNDED';
      } else if (obj.is_voided === true) {
        resolvedStatus = 'CANCELLED';
      } else if (obj.pending === true && obj.success !== true) {
        resolvedStatus = 'PENDING';
      } else if (obj.success === true && !obj.error_occured) {
        resolvedStatus = 'SUCCEEDED';
      } else {
        resolvedStatus = 'FAILED';
      }
      resolvedFailure =
        obj.data?.message ??
        (resolvedStatus === 'CANCELLED'
          ? 'Payment voided/cancelled'
          : resolvedStatus === 'FAILED'
            ? 'Payment failed'
            : undefined);
    }

    if (!eventId || !providerReference || !resolvedStatus) {
      throw new BadRequestException(
        'Webhook requires eventId, providerReference, and status',
      );
    }

    if (!providerReference.startsWith('MNT-PAY-')) {
      throw new BadRequestException(
        'Cross-domain reference rejected: expected prefix MNT-PAY-',
      );
    }

    return this.prisma.$transaction(async (tx) => {
      // Idempotency check
      const alreadyProcessed = await tx.maintenancePaymentAttempt.findUnique({
        where: { webhookEventId: eventId },
      });
      if (alreadyProcessed) {
        return {
          received: true,
          duplicate: true,
          attemptId: alreadyProcessed.id,
          status: alreadyProcessed.status,
        };
      }

      const attempt = await tx.maintenancePaymentAttempt.findUnique({
        where: { providerReference },
      });
      if (!attempt) {
        throw new NotFoundException('Payment attempt not found');
      }

      if (payload.invoiceId && payload.invoiceId !== attempt.invoiceId) {
        throw new BadRequestException('Webhook invoiceId mismatch');
      }

      try {
        this.paymobGateway.validatePaymentReference(
          'MNT-PAY',
          attempt.providerReference ?? providerReference,
          providerReference,
        );
        if (resolvedCurrency) {
          this.paymobGateway.validatePaymentCurrency(
            attempt.currency,
            resolvedCurrency,
          );
        }
        if (resolvedAmountCents !== undefined) {
          this.paymobGateway.validatePaymentAmount(
            Number(attempt.amount),
            resolvedAmountCents,
          );
        }
      } catch (err: any) {
        if (err instanceof PaymobValidationError) {
          throw new BadRequestException(err.message);
        }
        throw err;
      }

      const existingRaw =
        attempt.rawWebhookPayload &&
        typeof attempt.rawWebhookPayload === 'object'
          ? (attempt.rawWebhookPayload as Record<string, any>)
          : {};
      const mergedRawPayload = {
        ...existingRaw,
        webhook: payload,
      } as unknown as Prisma.InputJsonValue;

      if (resolvedStatus === 'PENDING') {
        if (
          attempt.status === MaintenancePaymentStatus.SUCCEEDED ||
          attempt.status === MaintenancePaymentStatus.REFUNDED
        ) {
          return {
            received: true,
            duplicate: true,
            attemptId: attempt.id,
            status: attempt.status,
          };
        }
        await tx.maintenancePaymentAttempt.update({
          where: { id: attempt.id },
          data: {
            status: MaintenancePaymentStatus.PENDING,
            rawWebhookPayload: mergedRawPayload,
          },
        });
        await tx.auditLog.create({
          data: {
            actorId: attempt.buyerUserId,
            actorType: 'webhook',
            action: 'MAINTENANCE_PAYMENT_WEBHOOK_PENDING',
            targetEntity: 'MaintenancePaymentAttempt',
            targetId: attempt.id,
            diffPayload: {
              provider: provider.toUpperCase(),
              eventId,
              status: MaintenancePaymentStatus.PENDING,
              invoiceId: attempt.invoiceId,
            } as Prisma.InputJsonValue,
          },
        });
        return {
          received: true,
          duplicate: false,
          attemptId: attempt.id,
          status: MaintenancePaymentStatus.PENDING,
        };
      }

      if (
        attempt.status === MaintenancePaymentStatus.SUCCEEDED &&
        resolvedStatus === 'SUCCEEDED'
      ) {
        return {
          received: true,
          duplicate: true,
          attemptId: attempt.id,
          status: attempt.status,
        };
      }

      const now = new Date();
      let nextAttemptStatus: MaintenancePaymentStatus;
      let nextInvoiceStatus: MaintenanceInvoiceStatus;

      switch (resolvedStatus) {
        case 'SUCCEEDED':
          nextAttemptStatus = MaintenancePaymentStatus.SUCCEEDED;
          nextInvoiceStatus = MaintenanceInvoiceStatus.PAID;
          break;
        case 'FAILED':
          nextAttemptStatus = MaintenancePaymentStatus.FAILED;
          nextInvoiceStatus = MaintenanceInvoiceStatus.ISSUED;
          break;
        case 'CANCELLED':
          nextAttemptStatus = MaintenancePaymentStatus.FAILED;
          nextInvoiceStatus = MaintenanceInvoiceStatus.ISSUED;
          resolvedFailure = resolvedFailure ?? 'CANCELLED_BY_PROVIDER';
          break;
        case 'EXPIRED':
          nextAttemptStatus = MaintenancePaymentStatus.EXPIRED;
          nextInvoiceStatus = MaintenanceInvoiceStatus.OVERDUE;
          break;
        case 'REFUNDED':
          nextAttemptStatus = MaintenancePaymentStatus.REFUNDED;
          nextInvoiceStatus = MaintenanceInvoiceStatus.REFUNDED;
          break;
        default:
          throw new BadRequestException('Unsupported webhook status');
      }

      const updatedAttempt = await tx.maintenancePaymentAttempt.update({
        where: { id: attempt.id },
        data: {
          status: nextAttemptStatus,
          webhookEventId: eventId,
          rawWebhookPayload: mergedRawPayload,
          failureReason: resolvedFailure ?? null,
          ...(nextAttemptStatus === MaintenancePaymentStatus.SUCCEEDED
            ? { paidAt: now }
            : {}),
          ...(nextAttemptStatus === MaintenancePaymentStatus.REFUNDED
            ? { refundedAt: now }
            : {}),
        },
      });

      const invRepo = tx.maintenanceInvoice as any;
      if (nextInvoiceStatus === MaintenanceInvoiceStatus.PAID) {
        if (typeof invRepo.updateMany === 'function') {
          await invRepo.updateMany({
            where: {
              id: attempt.invoiceId,
              status: { not: MaintenanceInvoiceStatus.PAID },
            },
            data: {
              status: MaintenanceInvoiceStatus.PAID,
              paidAt: now,
              paymentIntentId: attempt.id,
            },
          });
        } else {
          await tx.maintenanceInvoice.update({
            where: { id: attempt.invoiceId },
            data: {
              status: MaintenanceInvoiceStatus.PAID,
              paidAt: now,
              paymentIntentId: attempt.id,
            },
          });
        }
      } else if (nextInvoiceStatus === MaintenanceInvoiceStatus.REFUNDED) {
        await tx.maintenanceInvoice.update({
          where: { id: attempt.invoiceId },
          data: { status: MaintenanceInvoiceStatus.REFUNDED },
        });
      } else if (typeof invRepo.updateMany === 'function') {
        await invRepo.updateMany({
          where: {
            id: attempt.invoiceId,
            status: {
              notIn: [
                MaintenanceInvoiceStatus.PAID,
                MaintenanceInvoiceStatus.REFUNDED,
              ],
            },
          },
          data: { status: nextInvoiceStatus },
        });
      } else {
        await tx.maintenanceInvoice.update({
          where: { id: attempt.invoiceId },
          data: { status: nextInvoiceStatus },
        });
      }

      if (
        nextAttemptStatus === MaintenancePaymentStatus.SUCCEEDED &&
        attempt.workOrderId
      ) {
        await tx.repairWorkOrder.update({
          where: { id: attempt.workOrderId },
          data: { transactionPaymentId: attempt.id },
        });
      }

      await tx.auditLog.create({
        data: {
          actorId: attempt.buyerUserId,
          actorType: 'webhook',
          action: 'MAINTENANCE_PAYMENT_WEBHOOK_PROCESSED',
          targetEntity: 'MaintenancePaymentAttempt',
          targetId: attempt.id,
          diffPayload: {
            provider: provider.toUpperCase(),
            eventId,
            status: nextAttemptStatus,
            invoiceId: attempt.invoiceId,
          } as Prisma.InputJsonValue,
        },
      });

      return {
        received: true,
        duplicate: false,
        attemptId: updatedAttempt.id,
        status: updatedAttempt.status,
      };
    });
  }

  async listAdminPayments(status?: MaintenancePaymentStatus, page = 1, limit = 20) {
    const take = Math.min(50, Math.max(1, limit));
    const skip = (Math.max(1, page) - 1) * take;
    const where = status ? { status } : undefined;
    const [items, total] = await Promise.all([
      this.prisma.maintenancePaymentAttempt.findMany({
        where,
        include: {
          invoice: {
            select: { id: true, invoiceNumber: true, status: true },
          },
        },
        orderBy: { createdAt: 'desc' },
        skip,
        take,
      }),
      this.prisma.maintenancePaymentAttempt.count({ where }),
    ]);
    return {
      items: items.map((a) => ({ ...a, amount: Number(a.amount) })),
      total,
      page,
      limit: take,
    };
  }

  async reconcileExpiredPayments(adminId: string) {
    const now = new Date();
    const expired = await this.prisma.maintenancePaymentAttempt.findMany({
      where: {
        status: MaintenancePaymentStatus.PENDING,
        expiresAt: { lt: now },
      },
      select: { id: true, invoiceId: true },
    });

    if (expired.length === 0) return { reconciledCount: 0 };

    await this.prisma.$transaction(async (tx) => {
      await tx.maintenancePaymentAttempt.updateMany({
        where: { id: { in: expired.map((e) => e.id) } },
        data: { status: MaintenancePaymentStatus.EXPIRED },
      });
      await tx.maintenanceInvoice.updateMany({
        where: {
          id: { in: expired.map((e) => e.invoiceId) },
          status: MaintenanceInvoiceStatus.PENDING_PAYMENT,
        },
        data: { status: MaintenanceInvoiceStatus.OVERDUE },
      });
      await tx.auditLog.create({
        data: {
          actorId: adminId,
          actorType: 'staff',
          action: 'MAINTENANCE_PAYMENTS_EXPIRED_RECONCILED',
          targetEntity: 'MaintenancePaymentAttempt',
          diffPayload: { count: expired.length } as Prisma.InputJsonValue,
        },
      });
    });

    return { reconciledCount: expired.length };
  }
}
