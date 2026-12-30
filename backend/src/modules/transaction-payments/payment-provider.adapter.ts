import { Injectable } from '@nestjs/common';
import { randomUUID } from 'crypto';
import { PaymobGatewayService } from '../../core/payments/paymob/paymob-gateway.service';
import {
  PaymobBillingData,
  PaymobPaymentMethod,
} from '../../core/payments/paymob/paymob.types';

export interface CreateProviderIntentInput {
  amount: string;
  currency: string;
  transactionId: string;
  idempotencyKey: string;
  specialReference?: string;
  methods?: PaymobPaymentMethod[];
  billingData?: PaymobBillingData;
  notificationUrl?: string;
  redirectionUrl?: string;
}

export interface CreateProviderIntentResult {
  provider: string;
  providerIntentId: string;
  requiresAction: boolean;
  intentionId?: string;
  checkoutUrl?: string;
  paymentMethods?: PaymobPaymentMethod[];
}

export interface PaymentProviderAdapter {
  readonly providerName: string;
  createIntent(
    input: CreateProviderIntentInput,
  ): Promise<CreateProviderIntentResult>;
}

/**
 * Safe Mock/Test Payment Provider Adapter.
 * Real live payment processing requires wiring an approved provider (Paymob/Fawry/Kashier)
 * with verified credentials and webhook secrets.
 */
@Injectable()
export class MockPaymentProviderAdapter implements PaymentProviderAdapter {
  readonly providerName = 'mock';

  async createIntent(
    input: CreateProviderIntentInput,
  ): Promise<CreateProviderIntentResult> {
    return {
      provider: this.providerName,
      providerIntentId: `mock_pi_${randomUUID().replace(/-/g, '').slice(0, 20)}`,
      requiresAction: true,
    };
  }
}

@Injectable()
export class PaymobPaymentProviderAdapter implements PaymentProviderAdapter {
  readonly providerName = 'paymob';

  constructor(private readonly paymobGateway: PaymobGatewayService) {}

  async createIntent(
    input: CreateProviderIntentInput,
  ): Promise<CreateProviderIntentResult> {
    const specialReference =
      input.specialReference?.trim() ||
      `TX-${input.transactionId.slice(0, 8).toUpperCase()}-${Date.now()}`;
    const methods: PaymobPaymentMethod[] =
      input.methods && input.methods.length > 0 ? input.methods : ['CARD'];
    const billingData: PaymobBillingData = input.billingData ?? {
      firstName: 'DealOne',
      lastName: 'Customer',
      phoneNumber: '+201000000000',
      email: 'noreply@dealone.eg',
      city: 'Cairo',
      country: 'EG',
      street: 'NA',
    };

    const result = await this.paymobGateway.createIntention({
      domain: 'TX',
      specialReference,
      idempotencyKey: input.idempotencyKey,
      amountEgp: Number(input.amount),
      currency: input.currency,
      methods,
      billingData,
      notificationUrl: input.notificationUrl,
      redirectionUrl: input.redirectionUrl,
      extras: { transactionId: input.transactionId },
    });

    return {
      provider: this.providerName,
      providerIntentId: specialReference,
      intentionId: result.intentionId,
      checkoutUrl: result.checkoutUrl,
      requiresAction: true,
      paymentMethods: methods,
    };
  }
}
