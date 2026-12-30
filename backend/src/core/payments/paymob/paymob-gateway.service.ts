import { Inject, Injectable, Logger, Optional } from '@nestjs/common';
import { PaymobGatewayConfig } from './paymob.config';
import {
  PaymobAuthError,
  PaymobGatewayError,
  PaymobIntegrationNotFoundError,
  PaymobNetworkError,
  PaymobTimeoutError,
  PaymobValidationError,
} from './paymob.errors';
import { PaymobHmacVerifier } from './paymob-hmac.verifier';
import {
  CreatePaymobIntentionInput,
  CreatePaymobIntentionResult,
  PAYMOB_HTTP_TRANSPORT,
  PaymobDomainPrefix,
  PaymobHttpResponse,
  PaymobHttpTransport,
  PaymobOfficialWebhookObj,
} from './paymob.types';

class FetchPaymobHttpTransport implements PaymobHttpTransport {
  async post(
    url: string,
    headers: Record<string, string>,
    body: Record<string, unknown>,
    timeoutMs: number,
  ): Promise<PaymobHttpResponse> {
    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), timeoutMs);
    try {
      const res = await fetch(url, {
        method: 'POST',
        headers,
        body: JSON.stringify(body),
        signal: controller.signal,
      });
      const parsed = (await res.json().catch(() => ({}))) as Record<
        string,
        any
      >;
      return { status: res.status, ok: res.ok, body: parsed };
    } catch (err: any) {
      if (err?.name === 'AbortError') {
        throw new PaymobTimeoutError(timeoutMs);
      }
      throw new PaymobNetworkError();
    } finally {
      clearTimeout(timer);
    }
  }
}

@Injectable()
export class PaymobGatewayService {
  private readonly logger = new Logger(PaymobGatewayService.name);
  private readonly transport: PaymobHttpTransport;
  private readonly idempotencyCache = new Map<
    string,
    { expiresAt: number; result: CreatePaymobIntentionResult }
  >();
  private readonly inFlightIntentions = new Map<
    string,
    Promise<CreatePaymobIntentionResult>
  >();

  constructor(
    private readonly config: PaymobGatewayConfig,
    @Optional()
    @Inject(PAYMOB_HTTP_TRANSPORT)
    transport?: PaymobHttpTransport,
  ) {
    this.transport = transport ?? new FetchPaymobHttpTransport();
  }

  async createIntention(
    input: CreatePaymobIntentionInput,
  ): Promise<CreatePaymobIntentionResult> {
    const idempotencyKey = input.idempotencyKey?.trim();
    if (!idempotencyKey || idempotencyKey.length < 4) {
      throw new PaymobValidationError('Valid idempotencyKey is required');
    }

    if (!Number.isFinite(input.amountEgp) || input.amountEgp <= 0) {
      throw new PaymobValidationError('Payment amount must be greater than zero');
    }

    const currency = (input.currency ?? 'EGP').trim().toUpperCase();
    if (currency !== 'EGP') {
      throw new PaymobValidationError('Only EGP currency is supported');
    }

    const specialRef = input.specialReference?.trim();
    if (!specialRef || !specialRef.startsWith(`${input.domain}-`)) {
      throw new PaymobValidationError(
        `specialReference must start with domain prefix ${input.domain}-`,
      );
    }

    const cached = this.idempotencyCache.get(idempotencyKey);
    if (cached && cached.expiresAt > Date.now()) {
      return { ...cached.result, cachedByIdempotency: true };
    }

    const existingFlight = this.inFlightIntentions.get(idempotencyKey);
    if (existingFlight) {
      const res = await existingFlight;
      return { ...res, cachedByIdempotency: true };
    }

    const promise = this.executeCreateIntention(
      input,
      idempotencyKey,
      specialRef,
      currency,
    );
    this.inFlightIntentions.set(idempotencyKey, promise);
    try {
      const result = await promise;
      this.idempotencyCache.set(idempotencyKey, {
        expiresAt: Date.now() + 15 * 60 * 1000,
        result,
      });
      return result;
    } finally {
      this.inFlightIntentions.delete(idempotencyKey);
    }
  }

  private async executeCreateIntention(
    input: CreatePaymobIntentionInput,
    idempotencyKey: string,
    specialReference: string,
    currency: string,
  ): Promise<CreatePaymobIntentionResult> {
    const baseUrl = this.config.baseUrl;
    const secretKey = this.config.secretKey;
    const publicKey = this.config.publicKey;
    const integrationIds = this.config.getIntegrationIds(input.methods);
    const amountCents = Math.round(input.amountEgp * 100);

    const payload: Record<string, unknown> = {
      amount: amountCents,
      currency,
      payment_methods: integrationIds,
      special_reference: specialReference,
      billing_data: {
        first_name: input.billingData.firstName || 'DealOne',
        last_name: input.billingData.lastName || 'User',
        phone_number: input.billingData.phoneNumber,
        email: input.billingData.email || 'noreply@dealone.eg',
        city: input.billingData.city || 'Cairo',
        country: input.billingData.country || 'EG',
        street: input.billingData.street || 'NA',
      },
      ...(input.notificationUrl ? { notification_url: input.notificationUrl } : {}),
      ...(input.redirectionUrl ? { redirection_url: input.redirectionUrl } : {}),
      ...(input.extras ? { extras: input.extras } : {}),
    };

    const res = await this.transport.post(
      `${baseUrl}/v1/intention/`,
      {
        'Content-Type': 'application/json',
        Authorization: `Token ${secretKey}`,
        'Idempotency-Key': idempotencyKey,
      },
      payload,
      this.config.timeoutMs,
    );

    if (!res.ok) {
      this.logger.warn(
        `Paymob intention failed (status=${res.status}, ref=${specialReference})`,
      );
      if (res.status === 401 || res.status === 403) {
        throw new PaymobAuthError();
      }
      if (res.status === 404) {
        throw new PaymobIntegrationNotFoundError();
      }
      throw new PaymobGatewayError(
        'PAYMOB_INTENTION_FAILED',
        `Paymob intention failed with HTTP ${res.status}`,
        502,
      );
    }

    const clientSecret = String(res.body?.client_secret ?? '').trim();
    const intentionId = String(res.body?.id ?? specialReference).trim();
    if (!clientSecret) {
      throw new PaymobGatewayError(
        'PAYMOB_INVALID_RESPONSE',
        'Paymob intention response did not include client_secret',
        502,
      );
    }

    const checkoutUrl = `${baseUrl}/unifiedcheckout/?publicKey=${encodeURIComponent(
      publicKey,
    )}&clientSecret=${encodeURIComponent(clientSecret)}`;

    return {
      intentionId,
      clientSecret,
      checkoutUrl,
      specialReference,
      amountCents,
      currency,
      integrationIds,
      cachedByIdempotency: false,
    };
  }

  verifyWebhookSignature(
    obj: PaymobOfficialWebhookObj,
    incomingHmac?: string,
  ): void {
    const hmacSecret = this.config.hmacSecret;
    PaymobHmacVerifier.verify(hmacSecret, obj, incomingHmac);
  }

  validatePaymentAmount(
    expectedAmountEgp: number,
    webhookAmountCents?: number | string,
  ): void {
    const cents = Number(webhookAmountCents);
    if (!Number.isFinite(cents) || cents <= 0) {
      throw new PaymobValidationError('Invalid webhook amount_cents');
    }
    const expectedCents = Math.round(expectedAmountEgp * 100);
    if (Math.abs(expectedCents - cents) > 1) {
      throw new PaymobValidationError(
        `Amount mismatch: expected ${expectedCents} cents, got ${cents}`,
      );
    }
  }

  validatePaymentCurrency(
    expectedCurrency: string,
    webhookCurrency?: string,
  ): void {
    const expected = expectedCurrency.trim().toUpperCase();
    const actual = (webhookCurrency ?? '').trim().toUpperCase();
    if (!actual || actual !== expected) {
      throw new PaymobValidationError(
        `Currency mismatch: expected ${expected}, got ${actual || 'EMPTY'}`,
      );
    }
  }

  validatePaymentReference(
    expectedDomain: PaymobDomainPrefix,
    expectedReference: string,
    webhookReference?: string,
  ): void {
    const actual = (webhookReference ?? '').trim();
    if (!actual.startsWith(`${expectedDomain}-`)) {
      throw new PaymobValidationError(
        `Cross-domain reference rejected: expected prefix ${expectedDomain}-`,
      );
    }
    if (actual !== expectedReference.trim()) {
      throw new PaymobValidationError('Payment reference mismatch');
    }
  }
}
