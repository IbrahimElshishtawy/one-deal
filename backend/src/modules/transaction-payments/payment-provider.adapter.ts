import { Injectable } from '@nestjs/common';
import { randomUUID } from 'crypto';

export interface CreateProviderIntentInput {
  amount: string;
  currency: string;
  transactionId: string;
  idempotencyKey: string;
}

export interface CreateProviderIntentResult {
  provider: string;
  providerIntentId: string;
  requiresAction: boolean;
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
