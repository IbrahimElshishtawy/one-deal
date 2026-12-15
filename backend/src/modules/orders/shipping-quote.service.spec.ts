import { BadRequestException } from '@nestjs/common';
import { ShippingOwner, ShippingPricingStrategy } from '@prisma/client';
import { ShippingQuoteService } from './shipping-quote.service';

describe('ShippingQuoteService (Phase 7)', () => {
  const service = new ShippingQuoteService();

  it('calculates FIXED shipping quote and creates snapshot', () => {
    const quote = service.calculateQuote({
      shippingOwner: ShippingOwner.SELLER,
      pricingStrategy: ShippingPricingStrategy.FIXED,
      governorate: 'Cairo',
      baseFixedFee: 60,
    });
    expect(quote.quotedAmount.toString()).toBe('60');
    expect(quote.quoteSnapshot.pricingStrategy).toBe('FIXED');
  });

  it('calculates ZONE shipping quote for supported governorate and rejects unknown zone', () => {
    const quote = service.calculateQuote({
      shippingOwner: ShippingOwner.PLATFORM,
      pricingStrategy: ShippingPricingStrategy.ZONE,
      governorate: 'Alexandria',
    });
    expect(quote.quotedAmount.toString()).toBe('70');

    expect(() =>
      service.calculateQuote({
        shippingOwner: ShippingOwner.PLATFORM,
        pricingStrategy: ShippingPricingStrategy.ZONE,
        governorate: 'Mars',
      }),
    ).toThrow(BadRequestException);
  });

  it('calculates WEIGHT shipping quote and rejects non-positive weight', () => {
    const quote = service.calculateQuote({
      shippingOwner: ShippingOwner.SELLER,
      pricingStrategy: ShippingPricingStrategy.WEIGHT,
      governorate: 'Cairo',
      weightKg: 2.5,
    });
    expect(quote.quotedAmount.toString()).toBe('85'); // 40 + 3 * 15

    expect(() =>
      service.calculateQuote({
        shippingOwner: ShippingOwner.SELLER,
        pricingStrategy: ShippingPricingStrategy.WEIGHT,
        governorate: 'Cairo',
        weightKg: 0,
      }),
    ).toThrow(BadRequestException);
  });

  it('never fabricates a PROVIDER quote when carrier lookup is missing', () => {
    expect(() =>
      service.calculateQuote({
        shippingOwner: ShippingOwner.PLATFORM,
        pricingStrategy: ShippingPricingStrategy.PROVIDER,
        governorate: 'Cairo',
        providerQuotedAmount: null,
      }),
    ).toThrow(BadRequestException);
  });
});
