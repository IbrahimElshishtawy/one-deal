import {
  BadRequestException,
  GatewayTimeoutException,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import {
  PaymentIntentStatus,
  Prisma,
  UnifiedTransactionStatus,
} from '@prisma/client';
import { PaymobGatewayConfig } from '../../core/payments/paymob/paymob.config';
import { PaymobTimeoutError } from '../../core/payments/paymob/paymob.errors';
import { PaymobHmacVerifier } from '../../core/payments/paymob/paymob-hmac.verifier';
import { PaymobGatewayService } from '../../core/payments/paymob/paymob-gateway.service';
import {
  PaymobHttpTransport,
  PaymobOfficialWebhookObj,
} from '../../core/payments/paymob/paymob.types';
import {
  MockPaymentProviderAdapter,
  PaymobPaymentProviderAdapter,
} from './payment-provider.adapter';
import { TransactionPaymentsService } from './transaction-payments.service';

describe('TransactionPaymentsService — Paymob Gateway Phase 2B', () => {
  const TEST_HMAC_SECRET = 'phase2b_test_hmac_secret_321ce0ac';
  const TEST_SECRET_KEY = 'egy_sk_test_phase2b_dummy_key';
  const TEST_PUBLIC_KEY = 'egy_pk_test_phase2b_dummy_pub';
  const CARD_INTEGRATION_ID = 600001;
  const WALLET_INTEGRATION_ID = 600002;
  const TX_ID = '11111111-2222-3333-4444-555555555555';

  function makeConfigService(overrides: Record<string, any> = {}) {
    const map: Record<string, any> = {
      NODE_ENV: 'test',
      PAYMOB_API_BASE_URL: 'https://accept.paymob.com',
      PAYMOB_TIMEOUT_MS: 5000,
      PAYMOB_SECRET_KEY: TEST_SECRET_KEY,
      PAYMOB_PUBLIC_KEY: TEST_PUBLIC_KEY,
      PAYMOB_HMAC_SECRET: TEST_HMAC_SECRET,
      PAYMOB_INTEGRATION_ID_CARD: CARD_INTEGRATION_ID,
      PAYMOB_INTEGRATION_ID_WALLET: WALLET_INTEGRATION_ID,
      ...overrides,
    };
    return {
      get: jest.fn((key: string, defaultVal?: any) =>
        key in map ? map[key] : defaultVal,
      ),
    } as any;
  }

  function makeStatefulPrisma() {
    const transactions = new Map<string, any>([
      [
        TX_ID,
        {
          id: TX_ID,
          buyerUserId: 'buyer-1',
          sellerAccountId: 'acc-1',
          mainStatus: UnifiedTransactionStatus.CONFIRMED,
          currentStatus: UnifiedTransactionStatus.CONFIRMED,
          version: 1,
          agreement: {
            totalAmount: new Prisma.Decimal('2500.00'),
            currency: 'EGP',
          },
          acceptedOfferId: null,
        },
      ],
    ]);
    const intents = new Map<string, any>();
    const attempts: any[] = [];
    const webhookEvents = new Map<string, any>();
    const txEvents: any[] = [];
    const outboxEvents: any[] = [];
    let seq = 1;

    const findIntentByUnique = (where: any) => {
      for (const i of intents.values()) {
        if (where.id && i.id === where.id) return i;
        if (where.providerIntentId && i.providerIntentId === where.providerIntentId)
          return i;
        if (
          where.uq_tx_pay_intent_idempotency &&
          i.transactionId === where.uq_tx_pay_intent_idempotency.transactionId &&
          i.idempotencyKey === where.uq_tx_pay_intent_idempotency.idempotencyKey
        ) {
          return i;
        }
      }
      return null;
    };

    const prisma: any = {
      user: {
        findUnique: jest.fn(async () => ({
          fullName: 'Sara Hassan',
          email: 'sara@example.com',
          phone: '+201009998877',
        })),
      },
      commerceTransaction: {
        findUnique: jest.fn(async ({ where }: any) => {
          const tx = transactions.get(where.id);
          return tx ? { ...tx } : null;
        }),
        update: jest.fn(async ({ where, data }: any) => {
          const tx = transactions.get(where.id);
          if (!tx) throw new Error('Transaction not found');
          const next = {
            ...tx,
            ...data,
            version:
              data.version?.increment !== undefined
                ? tx.version + data.version.increment
                : tx.version,
          };
          transactions.set(where.id, next);
          return { ...next };
        }),
      },
      accountMember: { findFirst: jest.fn(async () => null) },
      offer: { findUnique: jest.fn(async () => null) },
      transactionPaymentIntent: {
        findUnique: jest.fn(async ({ where }: any) => {
          const found = findIntentByUnique(where);
          return found ? { ...found, attempts: attempts.filter((a) => a.paymentIntentId === found.id) } : null;
        }),
        create: jest.fn(async ({ data }: any) => {
          for (const i of intents.values()) {
            if (
              i.transactionId === data.transactionId &&
              i.idempotencyKey === data.idempotencyKey
            ) {
              const err: any = new Error('Unique constraint failed');
              err.code = 'P2002';
              throw err;
            }
          }
          const created = {
            id: `pi-${seq++}`,
            version: 1,
            failureReason: null,
            succeededAt: null,
            failedAt: null,
            createdAt: new Date(),
            ...data,
          };
          intents.set(created.id, created);
          return { ...created };
        }),
        update: jest.fn(async ({ where, data }: any) => {
          const existing = intents.get(where.id);
          if (!existing) throw new Error('Intent not found');
          const next = {
            ...existing,
            ...data,
            version:
              data.version?.increment !== undefined
                ? existing.version + data.version.increment
                : existing.version,
          };
          intents.set(where.id, next);
          return { ...next };
        }),
        updateMany: jest.fn(async ({ where, data }: any) => {
          const existing = intents.get(where.id);
          if (!existing || existing.version !== where.version) {
            return { count: 0 };
          }
          const next = {
            ...existing,
            ...data,
            version:
              data.version?.increment !== undefined
                ? existing.version + data.version.increment
                : existing.version,
          };
          intents.set(where.id, next);
          return { count: 1 };
        }),
      },
      transactionPaymentAttempt: {
        create: jest.fn(async ({ data }: any) => {
          const created = { id: `att-${attempts.length + 1}`, ...data };
          attempts.push(created);
          return created;
        }),
      },
      paymentWebhookEvent: {
        findUnique: jest.fn(async ({ where }: any) => {
          const k = where.uq_payment_webhook_provider_event
            ? `${where.uq_payment_webhook_provider_event.provider}:${where.uq_payment_webhook_provider_event.providerEventId}`
            : '';
          return webhookEvents.get(k) ?? null;
        }),
        create: jest.fn(async ({ data }: any) => {
          const k = `${data.provider}:${data.providerEventId}`;
          const created = { id: `wh-${webhookEvents.size + 1}`, ...data };
          webhookEvents.set(k, created);
          return created;
        }),
      },
      transactionEvent: {
        create: jest.fn(async ({ data }: any) => {
          txEvents.push(data);
          return data;
        }),
      },
      outboxEvent: {
        create: jest.fn(async ({ data }: any) => {
          outboxEvents.push(data);
          return data;
        }),
      },
      $transaction: jest.fn(async (cb: any) => cb(prisma)),
      _state: {
        transactions,
        intents,
        attempts,
        webhookEvents,
        txEvents,
        outboxEvents,
      },
    };

    return prisma;
  }

  function makeHarness(
    transportPost?: PaymobHttpTransport['post'],
    configOverrides: Record<string, any> = {},
  ) {
    const prisma = makeStatefulPrisma();
    const configService = makeConfigService(configOverrides);
    const gatewayConfig = new PaymobGatewayConfig(configService);
    const transport: PaymobHttpTransport = {
      post: transportPost
        ? jest.fn(transportPost)
        : jest.fn(async () => ({
            status: 201,
            ok: true,
            body: {
              id: 'pi_tx_123',
              client_secret: 'egy_cs_test_tx_secret',
            },
          })),
    };
    const gateway = new PaymobGatewayService(gatewayConfig, transport);
    const paymobAdapter = new PaymobPaymentProviderAdapter(gateway);
    const service = new TransactionPaymentsService(
      prisma,
      configService,
      new MockPaymentProviderAdapter(),
      paymobAdapter,
      gateway,
    );
    return { prisma, transport, gateway, service };
  }

  function buildOfficialObj(
    providerIntentId: string,
    overrides: Partial<PaymobOfficialWebhookObj> = {},
  ): PaymobOfficialWebhookObj {
    return {
      id: 880001,
      amount_cents: 250000,
      created_at: new Date().toISOString(),
      currency: 'EGP',
      error_occured: false,
      has_parent_transaction: false,
      integration_id: CARD_INTEGRATION_ID,
      is_3d_secure: true,
      is_auth: false,
      is_capture: false,
      is_refunded: false,
      is_standalone_payment: true,
      is_voided: false,
      owner: 1,
      pending: false,
      success: true,
      order: { id: 999, merchant_order_id: providerIntentId },
      source_data: { pan: '1234', sub_type: 'Visa', type: 'card' },
      ...overrides,
    };
  }

  it('1. creates Card Intention with TX- prefix, returns checkoutUrl, and never leaks clientSecret or secretKey', async () => {
    const { service, transport } = makeHarness();
    const res: any = await service.createPaymentIntent(
      'buyer-1',
      TX_ID,
      { methods: ['CARD'] },
      'tx-idem-card-1',
    );

    expect(res.provider).toBe('paymob');
    expect(res.providerIntentId.startsWith('TX-')).toBe(true);
    expect(res.status).toBe(PaymentIntentStatus.REQUIRES_ACTION);
    expect(res.checkoutUrl).toContain('unifiedcheckout');
    expect(res.intentionId).toBe('pi_tx_123');
    expect(res.duplicate).toBe(false);
    expect(res).not.toHaveProperty('clientSecret');
    expect(JSON.stringify(res)).not.toContain(TEST_SECRET_KEY);
    expect((transport.post as jest.Mock).mock.calls[0][2].payment_methods).toEqual([
      CARD_INTEGRATION_ID,
    ]);
  });

  it('2. creates Wallet Intention using WALLET integration ID', async () => {
    const { service, transport } = makeHarness();
    const res: any = await service.createPaymentIntent(
      'buyer-1',
      TX_ID,
      { paymentMethod: 'WALLET' },
      'tx-idem-wallet-1',
    );

    expect(res.paymentMethods).toEqual(['WALLET']);
    expect((transport.post as jest.Mock).mock.calls[0][2].payment_methods).toEqual([
      WALLET_INTEGRATION_ID,
    ]);
  });

  it('3. deduplicates repeat Idempotency-Key without calling Paymob twice', async () => {
    const { service, transport } = makeHarness();
    const first: any = await service.createPaymentIntent(
      'buyer-1',
      TX_ID,
      { methods: ['CARD'] },
      'tx-idem-dup-1',
    );
    const second: any = await service.createPaymentIntent(
      'buyer-1',
      TX_ID,
      { methods: ['CARD'] },
      'tx-idem-dup-1',
    );

    expect(first.id).toBe(second.id);
    expect(second.duplicate).toBe(true);
    expect(transport.post).toHaveBeenCalledTimes(1);
  });

  it('4. handles concurrent payment intent creation via DB P2002 without duplicate Intention', async () => {
    const { service, transport, prisma } = makeHarness(async () => {
      await new Promise((r) => setTimeout(r, 20));
      return {
        status: 201,
        ok: true,
        body: { id: 'pi_tx_race', client_secret: 'cs_tx_race' },
      };
    });

    const origFindUnique = prisma.transactionPaymentIntent.findUnique;
    let preChecks = 0;
    prisma.transactionPaymentIntent.findUnique = jest.fn(async (args: any) => {
      if (args.where.uq_tx_pay_intent_idempotency && preChecks < 2) {
        preChecks++;
        return null;
      }
      return origFindUnique(args);
    });

    const [r1, r2]: any[] = await Promise.all([
      service.createPaymentIntent('buyer-1', TX_ID, {}, 'tx-idem-race-1'),
      service.createPaymentIntent('buyer-1', TX_ID, {}, 'tx-idem-race-1'),
    ]);

    expect(prisma._state.intents.size).toBe(1);
    expect(transport.post).toHaveBeenCalledTimes(1);
    expect(r1.id).toBe(r2.id);
    expect([r1.duplicate, r2.duplicate].sort()).toEqual([false, true]);
  });

  it('5. keeps intent PROCESSING on PaymobTimeoutError and prevents spawning second Intention on retry', async () => {
    const { service, transport, prisma } = makeHarness(async () => {
      throw new PaymobTimeoutError(5000);
    });

    await expect(
      service.createPaymentIntent('buyer-1', TX_ID, {}, 'tx-idem-timeout-1'),
    ).rejects.toThrow(GatewayTimeoutException);

    const intents = Array.from(prisma._state.intents.values()) as any[];
    expect(intents).toHaveLength(1);
    expect(intents[0].status).toBe(PaymentIntentStatus.PROCESSING);
    expect(intents[0].failureReason).toBe(
      'GATEWAY_TIMEOUT_PENDING_RECONCILIATION',
    );

    const retry: any = await service.createPaymentIntent(
      'buyer-1',
      TX_ID,
      {},
      'tx-idem-timeout-1',
    );
    expect(retry.duplicate).toBe(true);
    expect(transport.post).toHaveBeenCalledTimes(1);
  });

  it('6. rejects invalid or missing HMAC on Paymob webhook', async () => {
    const { service } = makeHarness();
    const created: any = await service.createPaymentIntent(
      'buyer-1',
      TX_ID,
      {},
      'tx-idem-hmac-1',
    );
    const obj = buildOfficialObj(created.providerIntentId);

    await expect(
      service.processWebhook('paymob', { obj }, JSON.stringify({ obj }), 'bad'),
    ).rejects.toThrow(UnauthorizedException);

    await expect(
      service.processWebhook('paymob', { obj }, JSON.stringify({ obj }), undefined),
    ).rejects.toThrow(UnauthorizedException);
  });

  it('7. rejects cross-domain webhook references (MNT-PAY-* and ORD-*)', async () => {
    const { service } = makeHarness();
    for (const ref of ['MNT-PAY-999', 'ORD-999']) {
      const obj = buildOfficialObj(ref, { id: 880010 });
      const hmac = PaymobHmacVerifier.computeOfficialHmac(
        TEST_HMAC_SECRET,
        obj,
      );
      await expect(
        service.processWebhook('paymob', { obj }, JSON.stringify({ obj }), hmac),
      ).rejects.toThrow(BadRequestException);
    }
  });

  it('8. rejects amount and currency mismatch on Paymob webhook', async () => {
    const { service } = makeHarness();
    const created: any = await service.createPaymentIntent(
      'buyer-1',
      TX_ID,
      {},
      'tx-idem-mismatch-1',
    );

    const badAmt = buildOfficialObj(created.providerIntentId, {
      id: 880020,
      amount_cents: 10000,
    });
    await expect(
      service.processWebhook(
        'paymob',
        { obj: badAmt },
        JSON.stringify({ obj: badAmt }),
        PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC_SECRET, badAmt),
      ),
    ).rejects.toThrow(BadRequestException);

    const badCur = buildOfficialObj(created.providerIntentId, {
      id: 880021,
      currency: 'USD',
    });
    await expect(
      service.processWebhook(
        'paymob',
        { obj: badCur },
        JSON.stringify({ obj: badCur }),
        PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC_SECRET, badCur),
      ),
    ).rejects.toThrow(BadRequestException);
  });

  it('9. throws NotFoundException for unknown TX-* reference', async () => {
    const { service } = makeHarness();
    const obj = buildOfficialObj('TX-UNKNOWN-999', { id: 880030 });
    const hmac = PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC_SECRET, obj);

    await expect(
      service.processWebhook('paymob', { obj }, JSON.stringify({ obj }), hmac),
    ).rejects.toThrow(NotFoundException);
  });

  it('10. transitions PROCESSING -> SUCCEEDED even with same obj.id and moves transaction to IN_PROGRESS once', async () => {
    const { service, prisma } = makeHarness();
    const created: any = await service.createPaymentIntent(
      'buyer-1',
      TX_ID,
      {},
      'tx-idem-life-1',
    );

    const pendingObj = buildOfficialObj(created.providerIntentId, {
      id: 880040,
      pending: true,
      success: false,
    });
    const pendingRes: any = await service.processWebhook(
      'paymob',
      { obj: pendingObj },
      JSON.stringify({ obj: pendingObj }),
      PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC_SECRET, pendingObj),
    );
    expect(pendingRes.status).toBe(PaymentIntentStatus.PROCESSING);
    expect(prisma._state.transactions.get(TX_ID).mainStatus).toBe(
      UnifiedTransactionStatus.PAYMENT_PENDING,
    );

    const okObj = buildOfficialObj(created.providerIntentId, {
      id: 880040,
      pending: false,
      success: true,
    });
    const okRes: any = await service.processWebhook(
      'paymob',
      { obj: okObj },
      JSON.stringify({ obj: okObj }),
      PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC_SECRET, okObj),
    );
    expect(okRes.status).toBe(PaymentIntentStatus.SUCCEEDED);
    expect(prisma._state.transactions.get(TX_ID).mainStatus).toBe(
      UnifiedTransactionStatus.IN_PROGRESS,
    );
  });

  it('11. deduplicates repeated settled webhook', async () => {
    const { service } = makeHarness();
    const created: any = await service.createPaymentIntent(
      'buyer-1',
      TX_ID,
      {},
      'tx-idem-wh-dup-1',
    );
    const obj = buildOfficialObj(created.providerIntentId, { id: 880050 });
    const hmac = PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC_SECRET, obj);

    const r1: any = await service.processWebhook(
      'paymob',
      { obj },
      JSON.stringify({ obj }),
      hmac,
    );
    const r2: any = await service.processWebhook(
      'paymob',
      { obj },
      JSON.stringify({ obj }),
      hmac,
    );

    expect(r1.deduplicated).toBe(false);
    expect(r2.deduplicated).toBe(true);
  });

  it('12. ignores out-of-order FAILED/CANCELLED webhook after SUCCEEDED', async () => {
    const { service, prisma } = makeHarness();
    const created: any = await service.createPaymentIntent(
      'buyer-1',
      TX_ID,
      {},
      'tx-idem-ooo-1',
    );
    const okObj = buildOfficialObj(created.providerIntentId, { id: 880060 });
    await service.processWebhook(
      'paymob',
      { obj: okObj },
      JSON.stringify({ obj: okObj }),
      PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC_SECRET, okObj),
    );

    const voidObj = buildOfficialObj(created.providerIntentId, {
      id: 880061,
      is_voided: true,
      success: false,
    });
    const res: any = await service.processWebhook(
      'paymob',
      { obj: voidObj },
      JSON.stringify({ obj: voidObj }),
      PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC_SECRET, voidObj),
    );

    expect(res.ignoredOutOfOrder).toBe(true);
    expect(prisma._state.intents.get(created.id).status).toBe(
      PaymentIntentStatus.SUCCEEDED,
    );
  });

  it('13. rejects provider=mock when NODE_ENV is production', async () => {
    const { service } = makeHarness(undefined, { NODE_ENV: 'production' });
    await expect(
      service.createPaymentIntent(
        'buyer-1',
        TX_ID,
        { provider: 'mock' },
        'tx-idem-prod-mock',
      ),
    ).rejects.toThrow(BadRequestException);
  });
});
