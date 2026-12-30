import {
  BadRequestException,
  GatewayTimeoutException,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import {
  MaintenanceInvoiceStatus,
  MaintenancePaymentStatus,
} from '@prisma/client';
import { PaymobGatewayConfig } from '../../core/payments/paymob/paymob.config';
import { PaymobTimeoutError } from '../../core/payments/paymob/paymob.errors';
import { PaymobHmacVerifier } from '../../core/payments/paymob/paymob-hmac.verifier';
import { PaymobGatewayService } from '../../core/payments/paymob/paymob-gateway.service';
import {
  PaymobHttpTransport,
  PaymobOfficialWebhookObj,
} from '../../core/payments/paymob/paymob.types';
import { AutomotiveMaintenancePaymentService } from './automotive-maintenance-payment.service';

describe('Automotive Maintenance — Paymob Gateway Phase 2A', () => {
  const TEST_HMAC_SECRET = 'phase2a_test_hmac_secret_321ce0ac';
  const TEST_SECRET_KEY = 'egy_sk_test_phase2a_dummy_key';
  const TEST_PUBLIC_KEY = 'egy_pk_test_phase2a_dummy_pub';
  const CARD_INTEGRATION_ID = 500001;
  const WALLET_INTEGRATION_ID = 500002;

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
    const invoices = new Map<string, any>([
      [
        'inv-1',
        {
          id: 'inv-1',
          workOrderId: 'wo-1',
          buyerUserId: 'buyer-1',
          providerAccountId: 'acc-1',
          totalAmount: 1500,
          currency: 'EGP',
          status: MaintenanceInvoiceStatus.ISSUED,
          paymentIntentId: null,
          paidAt: null,
        },
      ],
    ]);
    const attempts = new Map<string, any>();
    const workOrders = new Map<string, any>([
      ['wo-1', { id: 'wo-1', transactionPaymentId: null }],
    ]);
    const auditLogs: any[] = [];
    let seq = 1;

    const findAttemptByUnique = (where: any) => {
      for (const a of attempts.values()) {
        if (where.id && a.id === where.id) return a;
        if (where.idempotencyKey && a.idempotencyKey === where.idempotencyKey)
          return a;
        if (
          where.providerReference &&
          a.providerReference === where.providerReference
        )
          return a;
        if (where.webhookEventId && a.webhookEventId === where.webhookEventId)
          return a;
      }
      return null;
    };

    const prisma: any = {
      user: {
        findUnique: jest.fn(async ({ where }: any) =>
          where.id === 'buyer-1'
            ? {
                fullName: 'Ahmed Ali',
                email: 'ahmed@example.com',
                phone: '+201001112233',
              }
            : null,
        ),
      },
      maintenanceInvoice: {
        findUnique: jest.fn(async ({ where }: any) => {
          const inv = invoices.get(where.id);
          return inv ? { ...inv } : null;
        }),
        update: jest.fn(async ({ where, data }: any) => {
          const inv = invoices.get(where.id);
          if (!inv) throw new Error('Invoice not found');
          const updated = { ...inv, ...data };
          invoices.set(where.id, updated);
          return { ...updated };
        }),
        updateMany: jest.fn(async ({ where, data }: any) => {
          const inv = invoices.get(where.id);
          if (!inv) return { count: 0 };
          if (where.status?.not && inv.status === where.status.not) {
            return { count: 0 };
          }
          if (
            where.status?.notIn &&
            where.status.notIn.includes(inv.status)
          ) {
            return { count: 0 };
          }
          if (
            typeof where.status === 'string' &&
            inv.status !== where.status
          ) {
            return { count: 0 };
          }
          invoices.set(where.id, { ...inv, ...data });
          return { count: 1 };
        }),
      },
      maintenancePaymentAttempt: {
        findUnique: jest.fn(async ({ where }: any) => {
          const found = findAttemptByUnique(where);
          return found ? { ...found } : null;
        }),
        create: jest.fn(async ({ data }: any) => {
          for (const existing of attempts.values()) {
            if (existing.idempotencyKey === data.idempotencyKey) {
              const err: any = new Error('Unique constraint failed');
              err.code = 'P2002';
              throw err;
            }
            if (existing.providerReference === data.providerReference) {
              const err: any = new Error('Unique constraint failed');
              err.code = 'P2002';
              throw err;
            }
          }
          const created = {
            id: `att-${seq++}`,
            webhookEventId: null,
            rawWebhookPayload: null,
            failureReason: null,
            paidAt: null,
            refundedAt: null,
            createdAt: new Date(),
            ...data,
          };
          attempts.set(created.id, created);
          return { ...created };
        }),
        update: jest.fn(async ({ where, data }: any) => {
          const existing = attempts.get(where.id);
          if (!existing) throw new Error('Attempt not found');
          const updated = { ...existing, ...data };
          attempts.set(where.id, updated);
          return { ...updated };
        }),
      },
      repairWorkOrder: {
        update: jest.fn(async ({ where, data }: any) => {
          const wo = workOrders.get(where.id);
          if (!wo) throw new Error('WorkOrder not found');
          const updated = { ...wo, ...data };
          workOrders.set(where.id, updated);
          return { ...updated };
        }),
      },
      auditLog: {
        create: jest.fn(async ({ data }: any) => {
          auditLogs.push(data);
          return data;
        }),
      },
      $transaction: jest.fn(async (cb: any) => cb(prisma)),
      _state: { invoices, attempts, workOrders, auditLogs },
    };

    return prisma;
  }

  function makeHarness(transportPost?: PaymobHttpTransport['post']) {
    const prisma = makeStatefulPrisma();
    const configService = makeConfigService();
    const gatewayConfig = new PaymobGatewayConfig(configService);
    const transport: PaymobHttpTransport = {
      post: transportPost
        ? jest.fn(transportPost)
        : jest.fn(async () => ({
            status: 201,
            ok: true,
            body: {
              id: 'pi_test_123',
              client_secret: 'egy_cs_test_secret_never_leak',
            },
          })),
    };
    const gateway = new PaymobGatewayService(gatewayConfig, transport);
    const service = new AutomotiveMaintenancePaymentService(
      prisma,
      configService,
      gateway,
    );
    return { prisma, transport, gateway, service };
  }

  function buildOfficialObj(
    providerReference: string,
    overrides: Partial<PaymobOfficialWebhookObj> = {},
  ): PaymobOfficialWebhookObj {
    return {
      id: 990001,
      amount_cents: 150000,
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
      order: { id: 777, merchant_order_id: providerReference },
      source_data: { pan: '1234', sub_type: 'Visa', type: 'card' },
      ...overrides,
    };
  }

  it('1. creates Card Intention with MNT-PAY prefix and never leaks clientSecret', async () => {
    const { service, transport, prisma } = makeHarness();
    const res = await service.initiateInvoicePayment('buyer-1', 'inv-1', {
      idempotencyKey: 'idem-card-1',
      methods: ['CARD'],
    });

    expect(res.duplicate).toBe(false);
    expect(res.intentionId).toBe('pi_test_123');
    expect(res.checkoutUrl).toContain('unifiedcheckout');
    expect(res.checkoutUrl).toContain(TEST_PUBLIC_KEY);
    expect(res.attempt.providerReference.startsWith('MNT-PAY-')).toBe(true);
    expect(res.attempt.status).toBe(MaintenancePaymentStatus.PENDING);

    // Must not expose secretKey or raw clientSecret field in response or DB
    const serialized = JSON.stringify(res);
    expect(serialized).not.toContain(TEST_SECRET_KEY);
    expect(res).not.toHaveProperty('clientSecret');
    const dbAttempt = prisma._state.attempts.get(res.attempt.id);
    expect(dbAttempt.rawWebhookPayload.gatewayMeta).not.toHaveProperty(
      'clientSecret',
    );

    const postCall = (transport.post as jest.Mock).mock.calls[0];
    expect(postCall[2].payment_methods).toEqual([CARD_INTEGRATION_ID]);
  });

  it('2. creates Wallet Intention using WALLET integration ID', async () => {
    const { service, transport } = makeHarness();
    const res = await service.initiateInvoicePayment('buyer-1', 'inv-1', {
      idempotencyKey: 'idem-wallet-1',
      paymentMethod: 'WALLET',
    });

    expect(res.paymentMethods).toEqual(['WALLET']);
    const postCall = (transport.post as jest.Mock).mock.calls[0];
    expect(postCall[2].payment_methods).toEqual([WALLET_INTEGRATION_ID]);
  });

  it('3. deduplicates repeat requests with same idempotencyKey without calling Paymob twice', async () => {
    const { service, transport } = makeHarness();
    const first = await service.initiateInvoicePayment('buyer-1', 'inv-1', {
      idempotencyKey: 'idem-dup-1',
      methods: ['CARD'],
    });
    const second = await service.initiateInvoicePayment('buyer-1', 'inv-1', {
      idempotencyKey: 'idem-dup-1',
      methods: ['CARD'],
    });

    expect(first.duplicate).toBe(false);
    expect(second.duplicate).toBe(true);
    expect(second.attempt.id).toBe(first.attempt.id);
    expect(second.checkoutUrl).toBe(first.checkoutUrl);
    expect(transport.post).toHaveBeenCalledTimes(1);
  });

  it('4. handles concurrent payment attempts safely via DB P2002 without duplicate Intention', async () => {
    const { service, transport, prisma } = makeHarness(async () => {
      await new Promise((r) => setTimeout(r, 20));
      return {
        status: 201,
        ok: true,
        body: { id: 'pi_concurrent', client_secret: 'cs_concurrent' },
      };
    });

    // Simulate race: both callers pass pre-check findUnique before either commits
    const origFindUnique = prisma.maintenancePaymentAttempt.findUnique;
    let preCheckCount = 0;
    prisma.maintenancePaymentAttempt.findUnique = jest.fn(async (args: any) => {
      if (args.where.idempotencyKey && preCheckCount < 2) {
        preCheckCount++;
        return null;
      }
      return origFindUnique(args);
    });

    const [r1, r2] = await Promise.all([
      service.initiateInvoicePayment('buyer-1', 'inv-1', {
        idempotencyKey: 'idem-race-1',
        methods: ['CARD'],
      }),
      service.initiateInvoicePayment('buyer-1', 'inv-1', {
        idempotencyKey: 'idem-race-1',
        methods: ['CARD'],
      }),
    ]);

    expect(prisma._state.attempts.size).toBe(1);
    expect(transport.post).toHaveBeenCalledTimes(1);
    expect(r1.attempt.id).toBe(r2.attempt.id);
    expect([r1.duplicate, r2.duplicate].sort()).toEqual([false, true]);
  });

  it('5. rejects invalid or missing HMAC on Paymob webhook', async () => {
    const { service } = makeHarness();
    const init = await service.initiateInvoicePayment('buyer-1', 'inv-1', {
      idempotencyKey: 'idem-hmac-1',
    });
    const obj = buildOfficialObj(init.attempt.providerReference);

    await expect(
      service.handleMaintenancePaymentWebhook('PAYMOB', { obj }, 'bad_hmac'),
    ).rejects.toThrow(UnauthorizedException);

    await expect(
      service.handleMaintenancePaymentWebhook('PAYMOB', { obj }, undefined),
    ).rejects.toThrow(UnauthorizedException);
  });

  it('6. rejects amount and currency mismatch without altering invoice', async () => {
    const { service, prisma } = makeHarness();
    const init = await service.initiateInvoicePayment('buyer-1', 'inv-1', {
      idempotencyKey: 'idem-mismatch-1',
    });

    const badAmountObj = buildOfficialObj(init.attempt.providerReference, {
      id: 990010,
      amount_cents: 50000,
    });
    const badAmountHmac = PaymobHmacVerifier.computeOfficialHmac(
      TEST_HMAC_SECRET,
      badAmountObj,
    );
    await expect(
      service.handleMaintenancePaymentWebhook(
        'PAYMOB',
        { obj: badAmountObj },
        badAmountHmac,
      ),
    ).rejects.toThrow(BadRequestException);

    const badCurrencyObj = buildOfficialObj(init.attempt.providerReference, {
      id: 990011,
      currency: 'USD',
    });
    const badCurrencyHmac = PaymobHmacVerifier.computeOfficialHmac(
      TEST_HMAC_SECRET,
      badCurrencyObj,
    );
    await expect(
      service.handleMaintenancePaymentWebhook(
        'PAYMOB',
        { obj: badCurrencyObj },
        badCurrencyHmac,
      ),
    ).rejects.toThrow(BadRequestException);

    expect(prisma._state.invoices.get('inv-1').status).toBe(
      MaintenanceInvoiceStatus.PENDING_PAYMENT,
    );
  });

  it('7. rejects cross-domain webhook references (ORD-* or TX-*)', async () => {
    const { service } = makeHarness();
    const crossObj = buildOfficialObj('ORD-123456', { id: 990020 });
    const hmac = PaymobHmacVerifier.computeOfficialHmac(
      TEST_HMAC_SECRET,
      crossObj,
    );

    await expect(
      service.handleMaintenancePaymentWebhook('PAYMOB', { obj: crossObj }, hmac),
    ).rejects.toThrow(BadRequestException);
  });

  it('8. deduplicates duplicate webhooks and updates invoice only once', async () => {
    const { service, prisma } = makeHarness();
    const init = await service.initiateInvoicePayment('buyer-1', 'inv-1', {
      idempotencyKey: 'idem-dup-wh-1',
    });
    const obj = buildOfficialObj(init.attempt.providerReference, { id: 990030 });
    const hmac = PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC_SECRET, obj);

    const first = await service.handleMaintenancePaymentWebhook(
      'PAYMOB',
      { obj },
      hmac,
    );
    const second = await service.handleMaintenancePaymentWebhook(
      'PAYMOB',
      { obj },
      hmac,
    );

    expect(first.duplicate).toBe(false);
    expect(second.duplicate).toBe(true);
    expect(prisma.maintenanceInvoice.updateMany).toHaveBeenCalledTimes(1);
    expect(prisma._state.invoices.get('inv-1').status).toBe(
      MaintenanceInvoiceStatus.PAID,
    );
  });

  it('9. rejects unknown MNT-PAY transaction reference with NotFoundException', async () => {
    const { service } = makeHarness();
    const unknownObj = buildOfficialObj('MNT-PAY-DOES-NOT-EXIST', {
      id: 990040,
    });
    const hmac = PaymobHmacVerifier.computeOfficialHmac(
      TEST_HMAC_SECRET,
      unknownObj,
    );

    await expect(
      service.handleMaintenancePaymentWebhook(
        'PAYMOB',
        { obj: unknownObj },
        hmac,
      ),
    ).rejects.toThrow(NotFoundException);
  });

  it('10. keeps attempt PENDING on timeout and prevents spawning a second Intention on retry', async () => {
    const { service, transport, prisma } = makeHarness(async () => {
      throw new PaymobTimeoutError(5000);
    });

    await expect(
      service.initiateInvoicePayment('buyer-1', 'inv-1', {
        idempotencyKey: 'idem-timeout-1',
      }),
    ).rejects.toThrow(GatewayTimeoutException);

    const attempts = Array.from(prisma._state.attempts.values()) as any[];
    expect(attempts).toHaveLength(1);
    expect(attempts[0].status).toBe(MaintenancePaymentStatus.PENDING);
    expect(attempts[0].failureReason).toBe(
      'GATEWAY_TIMEOUT_PENDING_RECONCILIATION',
    );

    // Retry with same idempotencyKey must NOT spawn a second Paymob Intention
    const retryRes = await service.initiateInvoicePayment('buyer-1', 'inv-1', {
      idempotencyKey: 'idem-timeout-1',
    });
    expect(retryRes.duplicate).toBe(true);
    expect(retryRes.attempt.id).toBe(attempts[0].id);
    expect(transport.post).toHaveBeenCalledTimes(1);
  });

  it('11. handles PENDING, FAILED, CANCELLED (is_voided), EXPIRED, and REFUNDED states', async () => {
    const { service, prisma } = makeHarness();
    const init = await service.initiateInvoicePayment('buyer-1', 'inv-1', {
      idempotencyKey: 'idem-states-1',
    });
    const ref = init.attempt.providerReference;

    // PENDING
    const pendingObj = buildOfficialObj(ref, {
      id: 990050,
      pending: true,
      success: false,
    });
    const pendingRes = await service.handleMaintenancePaymentWebhook(
      'PAYMOB',
      { obj: pendingObj },
      PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC_SECRET, pendingObj),
    );
    expect(pendingRes.status).toBe(MaintenancePaymentStatus.PENDING);
    expect(prisma._state.invoices.get('inv-1').status).toBe(
      MaintenanceInvoiceStatus.PENDING_PAYMENT,
    );

    // CANCELLED (is_voided)
    const voidObj = buildOfficialObj(ref, {
      id: 990051,
      is_voided: true,
      success: false,
    });
    const voidRes = await service.handleMaintenancePaymentWebhook(
      'PAYMOB',
      { obj: voidObj },
      PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC_SECRET, voidObj),
    );
    expect(voidRes.status).toBe(MaintenancePaymentStatus.FAILED);
    expect(prisma._state.invoices.get('inv-1').status).toBe(
      MaintenanceInvoiceStatus.ISSUED,
    );

    // FAILED
    const failObj = buildOfficialObj(ref, { id: 990052, success: false });
    const failRes = await service.handleMaintenancePaymentWebhook(
      'PAYMOB',
      { obj: failObj },
      PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC_SECRET, failObj),
    );
    expect(failRes.status).toBe(MaintenancePaymentStatus.FAILED);

    // EXPIRED (structured webhook)
    const ts = Date.now();
    const expPayload = {
      eventId: 'evt-exp-1',
      providerReference: ref,
      status: 'EXPIRED' as const,
      amount: 1500,
      timestamp: ts,
    };
    const expHmac = AutomotiveMaintenancePaymentService.computeHmac(
      TEST_HMAC_SECRET,
      JSON.stringify({
        eventId: expPayload.eventId,
        providerReference: expPayload.providerReference,
        status: expPayload.status,
        amount: expPayload.amount,
        timestamp: expPayload.timestamp,
      }),
    );
    const expRes = await service.handleMaintenancePaymentWebhook(
      'PAYMOB',
      expPayload,
      expHmac,
    );
    expect(expRes.status).toBe(MaintenancePaymentStatus.EXPIRED);
    expect(prisma._state.invoices.get('inv-1').status).toBe(
      MaintenanceInvoiceStatus.OVERDUE,
    );

    // REFUNDED
    const refundObj = buildOfficialObj(ref, {
      id: 990053,
      is_refunded: true,
      success: true,
    });
    const refundRes = await service.handleMaintenancePaymentWebhook(
      'PAYMOB',
      { obj: refundObj },
      PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC_SECRET, refundObj),
    );
    expect(refundRes.status).toBe(MaintenancePaymentStatus.REFUNDED);
    expect(prisma._state.invoices.get('inv-1').status).toBe(
      MaintenanceInvoiceStatus.REFUNDED,
    );
  });

  it('12. successful webhook updates invoice to PAID once, links workOrder, and preserves gatewayMeta', async () => {
    const { service, prisma } = makeHarness();
    const init = await service.initiateInvoicePayment('buyer-1', 'inv-1', {
      idempotencyKey: 'idem-success-1',
    });

    const okObj = buildOfficialObj(init.attempt.providerReference, {
      id: 990060,
    });
    const hmac = PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC_SECRET, okObj);
    const res = await service.handleMaintenancePaymentWebhook(
      'PAYMOB',
      { obj: okObj },
      hmac,
    );

    expect(res.status).toBe(MaintenancePaymentStatus.SUCCEEDED);
    const inv = prisma._state.invoices.get('inv-1');
    expect(inv.status).toBe(MaintenanceInvoiceStatus.PAID);
    expect(inv.paidAt).toBeInstanceOf(Date);
    expect(prisma._state.workOrders.get('wo-1').transactionPaymentId).toBe(
      init.attempt.id,
    );

    const attempt = prisma._state.attempts.get(init.attempt.id);
    expect(attempt.rawWebhookPayload.gatewayMeta.intentionId).toBe(
      'pi_test_123',
    );
    expect(attempt.rawWebhookPayload.webhook.obj.id).toBe(990060);
  });
});
