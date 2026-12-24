import {
  BadRequestException,
  ConflictException,
  UnauthorizedException,
} from '@nestjs/common';
import {
  PaymentIntentStatus,
  Prisma,
  TransactionRefundStatus,
} from '@prisma/client';
import * as crypto from 'crypto';
import { MockPaymentProviderAdapter } from './payment-provider.adapter';
import { TransactionPaymentsService } from './transaction-payments.service';

describe('TransactionPaymentsService (Phase 3.2)', () => {
  let service: TransactionPaymentsService;
  let prisma: any;
  const secret = 'test-webhook-secret-1234567890';

  const sign = (payload: object) =>
    crypto
      .createHmac('sha256', secret)
      .update(JSON.stringify(payload))
      .digest('hex');

  beforeEach(() => {
    prisma = {
      commerceTransaction: { findUnique: jest.fn(), update: jest.fn() },
      accountMember: { findFirst: jest.fn() },
      offer: { findUnique: jest.fn() },
      transactionPaymentIntent: {
        findUnique: jest.fn(),
        findFirst: jest.fn(),
        findMany: jest.fn(),
        create: jest.fn(),
        updateMany: jest.fn(),
      },
      transactionPaymentAttempt: { create: jest.fn() },
      paymentWebhookEvent: { findUnique: jest.fn(), create: jest.fn() },
      transactionRefund: { findUnique: jest.fn(), create: jest.fn() },
      transactionEvent: { create: jest.fn() },
      outboxEvent: { create: jest.fn() },
      $transaction: jest.fn((cb: any) => cb(prisma)),
    };

    const config = { get: jest.fn().mockReturnValue(secret) } as any;
    service = new TransactionPaymentsService(
      prisma,
      config,
      new MockPaymentProviderAdapter(),
    );
  });

  it('returns existing payment intent on duplicate idempotency key', async () => {
    prisma.commerceTransaction.findUnique.mockResolvedValue({
      id: 'tx-1',
      buyerUserId: 'buyer-1',
      sellerAccountId: 'acc-1',
    });
    prisma.transactionPaymentIntent.findUnique.mockResolvedValue({
      id: 'pi-1',
      status: PaymentIntentStatus.REQUIRES_ACTION,
    });

    const res = await service.createPaymentIntent('buyer-1', 'tx-1', {}, 'idem-1');
    expect(res.id).toBe('pi-1');
    expect(prisma.transactionPaymentIntent.create).not.toHaveBeenCalled();
  });

  it('rejects webhook with invalid HMAC signature', async () => {
    const payload = {
      providerEventId: 'ev-1',
      providerIntentId: 'mock_pi_1',
      outcome: 'SUCCEEDED' as const,
      amount: '1000.00',
      currency: 'EGP',
    };

    await expect(
      service.processWebhook('mock', payload, JSON.stringify(payload), '0'.repeat(64)),
    ).rejects.toThrow(UnauthorizedException);
  });

  it('deduplicates repeated webhook delivery by providerEventId', async () => {
    const payload = {
      providerEventId: 'ev-dup',
      providerIntentId: 'mock_pi_1',
      outcome: 'SUCCEEDED' as const,
      amount: '1000.00',
      currency: 'EGP',
    };
    prisma.paymentWebhookEvent.findUnique.mockResolvedValue({ id: 'wh-1' });

    const res = await service.processWebhook(
      'mock',
      payload,
      JSON.stringify(payload),
      sign(payload),
    );
    expect(res.deduplicated).toBe(true);
    expect(prisma.transactionPaymentIntent.updateMany).not.toHaveBeenCalled();
  });

  it('ignores out-of-order FAILED webhook on already SUCCEEDED payment', async () => {
    const payload = {
      providerEventId: 'ev-late',
      providerIntentId: 'mock_pi_1',
      outcome: 'FAILED' as const,
      amount: '1000.00',
      currency: 'EGP',
    };
    prisma.paymentWebhookEvent.findUnique.mockResolvedValue(null);
    prisma.transactionPaymentIntent.findUnique.mockResolvedValue({
      id: 'pi-1',
      transactionId: 'tx-1',
      amount: new Prisma.Decimal('1000.00'),
      currency: 'EGP',
      status: PaymentIntentStatus.SUCCEEDED,
      version: 2,
    });

    const res = await service.processWebhook(
      'mock',
      payload,
      JSON.stringify(payload),
      sign(payload),
    );
    expect((res as any).ignoredOutOfOrder).toBe(true);
    expect(prisma.transactionPaymentIntent.updateMany).not.toHaveBeenCalled();
  });

  it('rejects refund exceeding remaining refundable balance', async () => {
    prisma.transactionPaymentIntent.findUnique.mockResolvedValue({
      id: 'pi-1',
      transactionId: 'tx-1',
      amount: new Prisma.Decimal('1000.00'),
      currency: 'EGP',
      status: PaymentIntentStatus.SUCCEEDED,
      refunds: [
        {
          amount: new Prisma.Decimal('800.00'),
          status: TransactionRefundStatus.SUCCEEDED,
        },
      ],
    });
    prisma.commerceTransaction.findUnique.mockResolvedValue({
      id: 'tx-1',
      buyerUserId: 'buyer-1',
      sellerAccountId: 'acc-1',
    });
    prisma.transactionRefund.findUnique.mockResolvedValue(null);

    await expect(
      service.requestRefund(
        'buyer-1',
        'pi-1',
        { amount: 300, reason: 'Over-refund test' },
        'ref-idem-1',
      ),
    ).rejects.toThrow(BadRequestException);
  });

  it('rejects refund on non-SUCCEEDED payment', async () => {
    prisma.transactionPaymentIntent.findUnique.mockResolvedValue({
      id: 'pi-1',
      transactionId: 'tx-1',
      amount: new Prisma.Decimal('1000.00'),
      currency: 'EGP',
      status: PaymentIntentStatus.FAILED,
      refunds: [],
    });
    prisma.commerceTransaction.findUnique.mockResolvedValue({
      id: 'tx-1',
      buyerUserId: 'buyer-1',
      sellerAccountId: 'acc-1',
    });

    await expect(
      service.requestRefund(
        'buyer-1',
        'pi-1',
        { reason: 'Cannot refund failed' },
        'ref-idem-2',
      ),
    ).rejects.toThrow(ConflictException);
  });
});
