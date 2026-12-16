import {
  BadRequestException,
  ServiceUnavailableException,
  UnauthorizedException,
} from '@nestjs/common';
import * as crypto from 'crypto';
import { OrderPaymentMethod, OrderPaymentStatus } from '@prisma/client';
import { OrderOutboxService } from './order-outbox.service';
import {
  PaymentGatewayWebhookService,
  PaymentWebhookPayload,
} from './payment-gateway-webhook.service';

describe('PaymentGatewayWebhookService (Signed Gateway Boundary)', () => {
  const SECRET = 'test-webhook-secret-at-least-32-chars!!';
  const sign = (raw: string) =>
    crypto.createHmac('sha256', SECRET).update(raw).digest('hex');

  const makeConfig = (secret?: string): any => ({
    get: (key: string) => (key === 'PAYMENT_WEBHOOK_SECRET' ? secret : undefined),
  });

  const payload: PaymentWebhookPayload = {
    providerName: 'paymob_sandbox',
    providerEventId: 'evt-1001',
    providerReference: 'txn-9988',
    paymentSessionId: '11111111-1111-1111-1111-111111111111',
    outcome: 'SUCCEEDED',
    amount: '1050.00',
    currency: 'EGP',
  };

  it('refuses to process webhooks when PAYMENT_WEBHOOK_SECRET is not configured', async () => {
    const service = new PaymentGatewayWebhookService(
      {} as any,
      makeConfig(undefined),
      new OrderOutboxService(),
    );
    await expect(
      service.processVerifiedWebhook(payload, JSON.stringify(payload), 'deadbeef'),
    ).rejects.toThrow(ServiceUnavailableException);
  });

  it('rejects tampered or invalid HMAC signature with UnauthorizedException', async () => {
    const service = new PaymentGatewayWebhookService(
      {} as any,
      makeConfig(SECRET),
      new OrderOutboxService(),
    );
    await expect(
      service.processVerifiedWebhook(
        payload,
        JSON.stringify(payload),
        '0'.repeat(64),
      ),
    ).rejects.toThrow(UnauthorizedException);
  });

  it('deduplicates replayed providerEventId idempotently', async () => {
    const prisma: any = {
      orderPayment: {
        findUnique: jest.fn().mockResolvedValueOnce({
          id: 'pay-1',
          status: OrderPaymentStatus.PAID,
        }),
      },
    };
    const service = new PaymentGatewayWebhookService(
      prisma,
      makeConfig(SECRET),
      new OrderOutboxService(),
    );
    const raw = JSON.stringify(payload);
    const res = await service.processVerifiedWebhook(payload, raw, sign(raw));
    expect(res.deduplicated).toBe(true);
    expect(res.status).toBe(OrderPaymentStatus.PAID);
  });

  it('rejects webhook when amount does not match authoritative server payment amount', async () => {
    const prisma: any = {
      orderPayment: {
        findUnique: jest
          .fn()
          .mockResolvedValueOnce(null)
          .mockResolvedValueOnce({
            id: 'pay-1',
            orderId: 'order-1',
            method: OrderPaymentMethod.ONLINE_GATEWAY,
            status: OrderPaymentStatus.PROCESSING,
            amount: '9999.00',
            currency: 'EGP',
            version: 1,
          }),
      },
    };
    const service = new PaymentGatewayWebhookService(
      prisma,
      makeConfig(SECRET),
      new OrderOutboxService(),
    );
    const raw = JSON.stringify(payload);
    await expect(
      service.processVerifiedWebhook(payload, raw, sign(raw)),
    ).rejects.toThrow(BadRequestException);
  });

  it('processes valid signed webhook atomically and emits outbox event', async () => {
    const outboxCreate = jest.fn().mockResolvedValue({});
    const prisma: any = {
      orderPayment: {
        findUnique: jest
          .fn()
          .mockResolvedValueOnce(null)
          .mockResolvedValueOnce({
            id: 'pay-1',
            orderId: 'order-1',
            method: OrderPaymentMethod.ONLINE_GATEWAY,
            status: OrderPaymentStatus.PROCESSING,
            amount: '1050.00',
            currency: 'EGP',
            version: 1,
          }),
      },
      $transaction: jest.fn(async (fn: any) =>
        fn({
          orderPayment: { updateMany: jest.fn().mockResolvedValue({ count: 1 }) },
          order: { update: jest.fn().mockResolvedValue({}) },
          outboxEvent: { create: outboxCreate },
        }),
      ),
    };
    const service = new PaymentGatewayWebhookService(
      prisma,
      makeConfig(SECRET),
      new OrderOutboxService(),
    );
    const raw = JSON.stringify(payload);
    const res = await service.processVerifiedWebhook(payload, raw, sign(raw));

    expect(res.deduplicated).toBe(false);
    expect(res.status).toBe(OrderPaymentStatus.PAID);
    expect(outboxCreate).toHaveBeenCalledTimes(1);
  });
});
