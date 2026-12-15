import { BadRequestException, Injectable } from '@nestjs/common';
import {
  Prisma,
  ShippingOwner,
  ShippingPricingStrategy,
} from '@prisma/client';

export interface ShippingQuoteInput {
  shippingOwner: ShippingOwner;
  pricingStrategy: ShippingPricingStrategy;
  governorate: string;
  weightKg?: number;
  baseFixedFee?: number;
  providerQuotedAmount?: number | null;
  currency?: string;
}

export interface ShippingQuoteResult {
  shippingOwner: ShippingOwner;
  pricingStrategy: ShippingPricingStrategy;
  quotedAmount: Prisma.Decimal;
  currency: string;
  expiresAt: Date;
  quoteSnapshot: Record<string, unknown>;
}

const ZONE_BASE_RATES_EGP: Record<string, number> = {
  cairo: 50,
  giza: 55,
  alexandria: 70,
  delta: 75,
  upper_egypt: 95,
};

@Injectable()
export class ShippingQuoteService {
  /**
   * Authoritative server-side shipping quote calculation.
   * Matches: system desigen/mermaid-diagram (7).png
   * Never invents a carrier quote when PROVIDER lookup fails.
   */
  calculateQuote(input: ShippingQuoteInput): ShippingQuoteResult {
    const currency = (input.currency || 'EGP').toUpperCase();
    const governorateKey = input.governorate.trim().toLowerCase();
    let amount: Prisma.Decimal;

    switch (input.pricingStrategy) {
      case ShippingPricingStrategy.FIXED: {
        const fixed = input.baseFixedFee ?? 50;
        if (fixed < 0) {
          throw new BadRequestException('Fixed shipping fee cannot be negative.');
        }
        amount = new Prisma.Decimal(fixed.toFixed(2));
        break;
      }

      case ShippingPricingStrategy.ZONE: {
        const rate = ZONE_BASE_RATES_EGP[governorateKey];
        if (rate === undefined) {
          throw new BadRequestException(
            `Unsupported shipping zone for governorate "${input.governorate}".`,
          );
        }
        amount = new Prisma.Decimal(rate.toFixed(2));
        break;
      }

      case ShippingPricingStrategy.WEIGHT: {
        const weight = input.weightKg ?? 0;
        if (weight <= 0) {
          throw new BadRequestException(
            'Weight in kg must be greater than zero for WEIGHT shipping strategy.',
          );
        }
        const computed = 40 + Math.ceil(weight) * 15;
        amount = new Prisma.Decimal(computed.toFixed(2));
        break;
      }

      case ShippingPricingStrategy.PROVIDER: {
        if (
          input.providerQuotedAmount === null ||
          input.providerQuotedAmount === undefined ||
          input.providerQuotedAmount < 0
        ) {
          throw new BadRequestException(
            'Carrier provider quote is unavailable. Refusing to fabricate a shipping quote.',
          );
        }
        amount = new Prisma.Decimal(input.providerQuotedAmount.toFixed(2));
        break;
      }

      default:
        throw new BadRequestException('Unsupported shipping pricing strategy.');
    }

    const expiresAt = new Date(Date.now() + 15 * 60 * 1000);
    return {
      shippingOwner: input.shippingOwner,
      pricingStrategy: input.pricingStrategy,
      quotedAmount: amount,
      currency,
      expiresAt,
      quoteSnapshot: {
        shippingOwner: input.shippingOwner,
        pricingStrategy: input.pricingStrategy,
        governorate: input.governorate,
        weightKg: input.weightKg ?? null,
        quotedAmount: amount.toString(),
        currency,
        expiresAt: expiresAt.toISOString(),
      },
    };
  }
}
