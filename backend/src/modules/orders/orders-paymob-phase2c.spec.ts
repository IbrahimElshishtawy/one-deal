import {
  BadRequestException,
  ConflictException,
  GatewayTimeoutException,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { OrderPaymentMethod, OrderPaymentStatus } from '@prisma/client';
import { PaymentStatus } from '../../core/enums/domain.enums';
import { PaymobGatewayConfig } from '../../core/payments/paymob/paymob.config';
import { PaymobTimeoutError } from '../../core/payments/paymob/paymob.errors';
import { PaymobHmacVerifier } from '../../core/payments/paymob/paymob-hmac.verifier';
import { PaymobGatewayService } from '../../core/payments/paymob/paymob-gateway.service';
import {
  PaymobHttpTransport,
  PaymobOfficialWebhookObj,
} from '../../core/payments/paymob/paymob.types';
import { PaymentsService } from '../payments/payments.service';
import { OrderOutboxService } from './services/order-outbox.service';
import { OrderPaymentsService } from './services/order-payments.service';
import { PaymentGatewayWebhookService } from './services/payment-gateway-webhook.service';

describe('Orders & Promotions — Paymob Gateway Phase 2C', () => {
  const TEST_HMAC = 'phase2c_test_hmac_secret_321ce0ac';
  const TEST_SECRET_KEY = 'egy_sk_test_phase2c_dummy_key';
  const TEST_PUBLIC_KEY = 'egy_pk_test_phase2c_dummy_pub';
  const CARD_ID = 700001;
  const WALLET_ID = 700002;
  const ORDER_ID = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee';
  const SESSION_ID = '12121212-3434-5656-7878-909090909090';

  function makeConfig(overrides: Record<string, any> = {}) {
    const map: Record<string, any> = {
      NODE_ENV: 'test',
      PAYMOB_API_BASE_URL: 'https://accept.paymob.com',
      PAYMOB_TIMEOUT_MS: 5000,
      PAYMOB_SECRET_KEY: TEST_SECRET_KEY,
      PAYMOB_PUBLIC_KEY: TEST_PUBLIC_KEY,
      PAYMOB_HMAC_SECRET: TEST_HMAC,
      PAYMOB_INTEGRATION_ID_CARD: CARD_ID,
      PAYMOB_INTEGRATION_ID_WALLET: WALLET_ID,
      ...overrides,
    };
    return {
      get: jest.fn((k: string, d?: any) => (k in map ? map[k] : d)),
    } as any;
  }

  function makeOrderPrisma() {
    const payments = new Map<string, any>([
      [
        'op-1',
        {
          id: 'op-1',
          orderId: ORDER_ID,
          buyerUserId: 'buyer-1',
          sellerAccountId: 'acc-1',
          paymentSessionId: SESSION_ID,
          method: OrderPaymentMethod.ONLINE_GATEWAY,
          status: OrderPaymentStatus.PENDING,
          amount: '1250.00',
          currency: 'EGP',
          providerName: null,
          providerReference: null,
          providerEventId: null,
          version: 1,
        },
      ],
    ]);
    const orders = new Map<string, any>([
      [ORDER_ID, { id: ORDER_ID, paymentStatus: OrderPaymentStatus.PENDING }],
    ]);
    const outbox: any[] = [];

    const prisma: any = {
      user: {
        findUnique: jest.fn(async () => ({
          fullName: 'Omar Tarek',
          email: 'omar@example.com',
          phone: '+201001234567',
        })),
      },
      orderPayment: {
        findFirst: jest.fn(async ({ where }: any) => {
          for (const p of payments.values()) {
            if (
              p.orderId === where.orderId &&
              (!where.buyerUserId || p.buyerUserId === where.buyerUserId)
            ) {
              return { ...p };
            }
          }
          return null;
        }),
        findUnique: jest.fn(async ({ where }: any) => {
          for (const p of payments.values()) {
            if (
              where.paymentSessionId &&
              p.paymentSessionId === where.paymentSessionId
            )
              return { ...p };
            if (
              where.providerEventId &&
              p.providerEventId === where.providerEventId
            )
              return { ...p };
          }
          return null;
        }),
        update: jest.fn(async ({ where, data }: any) => {
          const p = payments.get(where.id);
          const next = { ...p, ...data };
          payments.set(where.id, next);
          return { ...next };
        }),
        updateMany: jest.fn(async ({ where, data }: any) => {
          const p = payments.get(where.id);
          if (!p) return { count: 0 };
          if (where.version !== undefined && p.version !== where.version) {
            return { count: 0 };
          }
          if (where.status?.in && !where.status.in.includes(p.status)) {
            return { count: 0 };
          }
          if (typeof where.status === 'string' && p.status !== where.status) {
            return { count: 0 };
          }
          const next = {
            ...p,
            ...data,
            version:
              data.version?.increment !== undefined
                ? p.version + data.version.increment
                : p.version,
          };
          payments.set(where.id, next);
          return { count: 1 };
        }),
      },
      order: {
        update: jest.fn(async ({ where, data }: any) => {
          const o = orders.get(where.id);
          const next = { ...o, ...data };
          orders.set(where.id, next);
          return next;
        }),
      },
      outboxEvent: {
        create: jest.fn(async ({ data }: any) => {
          outbox.push(data);
          return data;
        }),
      },
      $transaction: jest.fn(async (cb: any) => cb(prisma)),
      _state: { payments, orders, outbox },
    };

    return prisma;
  }

  function makeOrderHarness(transportPost?: PaymobHttpTransport['post']) {
    const prisma = makeOrderPrisma();
    const config = makeConfig();
    const transport: PaymobHttpTransport = {
      post: transportPost
        ? jest.fn(transportPost)
        : jest.fn(async () => ({
            status: 201,
            ok: true,
            body: { id: 'pi_ord_123', client_secret: 'egy_cs_test_ord_sec' },
          })),
    };
    const gateway = new PaymobGatewayService(
      new PaymobGatewayConfig(config),
      transport,
    );
    const outbox = new OrderOutboxService();
    const orderPayments = new OrderPaymentsService(prisma, outbox, gateway);
    const webhookService = new PaymentGatewayWebhookService(
      prisma,
      config,
      outbox,
      gateway,
    );
    return { prisma, transport, gateway, orderPayments, webhookService };
  }

  function buildObj(
    merchantOrderId: string,
    overrides: Partial<PaymobOfficialWebhookObj> = {},
  ): PaymobOfficialWebhookObj {
    return {
      id: 770001,
      amount_cents: 125000,
      created_at: new Date().toISOString(),
      currency: 'EGP',
      error_occured: false,
      has_parent_transaction: false,
      integration_id: CARD_ID,
      is_3d_secure: true,
      is_auth: false,
      is_capture: false,
      is_refunded: false,
      is_standalone_payment: true,
      is_voided: false,
      owner: 1,
      pending: false,
      success: true,
      order: { id: 555, merchant_order_id: merchantOrderId },
      source_data: { pan: '1234', sub_type: 'Visa', type: 'card' },
      ...overrides,
    };
  }

  it('1. creates Order Card & Wallet Intention with ORD-<sessionId> and never leaks clientSecret or secretKey', async () => {
    const { orderPayments, transport } = makeOrderHarness();
    const res = await orderPayments.initiateOnlineGatewayPayment(
      'buyer-1',
      ORDER_ID,
      { methods: ['CARD', 'WALLET'] },
      'ord-idem-1',
    );

    expect(res.specialReference).toBe(`ORD-${SESSION_ID}`);
    expect(res.checkoutUrl).toContain('unifiedcheckout');
    expect(res.intentionId).toBe('pi_ord_123');
    expect(res).not.toHaveProperty('clientSecret');
    expect(JSON.stringify(res)).not.toContain(TEST_SECRET_KEY);
    expect((transport.post as jest.Mock).mock.calls[0][2].payment_methods).toEqual([
      CARD_ID,
      WALLET_ID,
    ]);
  });

  it('2. blocks concurrent Order gateway initiations once locked in PROCESSING', async () => {
    const { orderPayments, transport } = makeOrderHarness(async () => {
      await new Promise((r) => setTimeout(r, 20));
      return {
        status: 201,
        ok: true,
        body: { id: 'pi_ord_race', client_secret: 'cs_ord_race' },
      };
    });

    const p1 = orderPayments.initiateOnlineGatewayPayment(
      'buyer-1',
      ORDER_ID,
      { methods: ['CARD'] },
      'ord-idem-race',
    );
    const p2 = orderPayments.initiateOnlineGatewayPayment(
      'buyer-1',
      ORDER_ID,
      { methods: ['CARD'] },
      'ord-idem-race',
    );

    const results = await Promise.allSettled([p1, p2]);
    const fulfilled = results.filter((r) => r.status === 'fulfilled');
    const rejected = results.filter((r) => r.status === 'rejected');

    expect(fulfilled).toHaveLength(1);
    expect(rejected).toHaveLength(1);
    expect((rejected[0] as PromiseRejectedResult).reason).toBeInstanceOf(
      ConflictException,
    );
    expect(transport.post).toHaveBeenCalledTimes(1);
  });

  it('3. keeps OrderPayment in PROCESSING on PaymobTimeoutError', async () => {
    const { orderPayments, prisma } = makeOrderHarness(async () => {
      throw new PaymobTimeoutError(5000);
    });

    await expect(
      orderPayments.initiateOnlineGatewayPayment(
        'buyer-1',
        ORDER_ID,
        { methods: ['CARD'] },
        'ord-idem-timeout',
      ),
    ).rejects.toThrow(GatewayTimeoutException);

    expect(prisma._state.payments.get('op-1').status).toBe(
      OrderPaymentStatus.PROCESSING,
    );
  });

  it('4. Orders Paymob webhook validates HMAC, rejects cross-domain, amount/currency mismatch, and unknown session', async () => {
    const { webhookService } = makeOrderHarness();

    const validObj = buildObj(`ORD-${SESSION_ID}`);
    await expect(
      webhookService.processPaymobWebhook({ obj: validObj }, 'bad_hmac'),
    ).rejects.toThrow(UnauthorizedException);

    for (const crossRef of ['MNT-PAY-123', 'TX-123', 'PROMO-123']) {
      const crossObj = buildObj(crossRef);
      await expect(
        webhookService.processPaymobWebhook(
          { obj: crossObj },
          PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC, crossObj),
        ),
      ).rejects.toThrow(BadRequestException);
    }

    const badAmt = buildObj(`ORD-${SESSION_ID}`, { amount_cents: 100 });
    await expect(
      webhookService.processPaymobWebhook(
        { obj: badAmt },
        PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC, badAmt),
      ),
    ).rejects.toThrow(BadRequestException);

    const unknownObj = buildObj('ORD-00000000-0000-0000-0000-000000000000');
    await expect(
      webhookService.processPaymobWebhook(
        { obj: unknownObj },
        PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC, unknownObj),
      ),
    ).rejects.toThrow(NotFoundException);
  });

  it('5. Orders Paymob webhook processes PENDING -> PAID with same obj.id, deduplicates repeat, and ignores late FAILED', async () => {
    const { webhookService, prisma } = makeOrderHarness();

    const pendingObj = buildObj(`ORD-${SESSION_ID}`, {
      id: 770050,
      pending: true,
      success: false,
    });
    const rPending = await webhookService.processPaymobWebhook(
      { obj: pendingObj },
      PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC, pendingObj),
    );
    expect(rPending.status).toBe(OrderPaymentStatus.PROCESSING);

    const paidObj = buildObj(`ORD-${SESSION_ID}`, {
      id: 770050,
      pending: false,
      success: true,
    });
    const paidHmac = PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC, paidObj);
    const rPaid = await webhookService.processPaymobWebhook(
      { obj: paidObj },
      paidHmac,
    );
    expect(rPaid.status).toBe(OrderPaymentStatus.PAID);
    expect(prisma._state.orders.get(ORDER_ID).paymentStatus).toBe(
      OrderPaymentStatus.PAID,
    );

    const rDup = await webhookService.processPaymobWebhook(
      { obj: paidObj },
      paidHmac,
    );
    expect(rDup.deduplicated).toBe(true);

    const lateFailObj = buildObj(`ORD-${SESSION_ID}`, {
      id: 770051,
      success: false,
    });
    const rLate = await webhookService.processPaymobWebhook(
      { obj: lateFailObj },
      PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC, lateFailObj),
    );
    expect(rLate.deduplicated).toBe(true);
    expect(prisma._state.payments.get('op-1').status).toBe(
      OrderPaymentStatus.PAID,
    );
  });

  it('6. Promotions PaymentsService uses Modern Intention PROMO-* and rejects cross-domain & amount tampering', async () => {
    const promoPaymentId = '22222222-3333-4444-5555-666666666666';
    const prisma: any = {
      listing: {
        findUnique: jest.fn(async () => ({
          id: 'listing-1',
          account: {
            ownerUserId: 'seller-1',
            owner: {
              fullName: 'Karim Adel',
              phone: '+201005556677',
              email: 'karim@example.com',
            },
          },
        })),
        update: jest.fn(),
      },
      promotionPackage: { findUnique: jest.fn(async () => null) },
      payment: {
        create: jest.fn(async ({ data }: any) => ({
          id: promoPaymentId,
          ...data,
        })),
        findFirst: jest.fn(async () => ({
          id: promoPaymentId,
          listingId: 'listing-1',
          packageId: 'BUMP_UP',
          amountEgp: 35,
          status: PaymentStatus.PENDING,
          package: { durationDays: 0 },
        })),
      },
    };
    const config = makeConfig();
    const transport: PaymobHttpTransport = {
      post: jest.fn(async () => ({
        status: 201,
        ok: true,
        body: { id: 'pi_promo_1', client_secret: 'cs_promo_1' },
      })),
    };
    const gateway = new PaymobGatewayService(
      new PaymobGatewayConfig(config),
      transport,
    );
    const service = new PaymentsService(prisma, config, gateway);

    const checkout = await service.initiateCheckout('seller-1', {
      listingId: 'listing-1',
      packageId: 'BUMP_UP',
    });
    expect(checkout.checkoutUrl).toContain('unifiedcheckout');
    expect((transport.post as jest.Mock).mock.calls[0][2].special_reference).toBe(
      `PROMO-${promoPaymentId}`,
    );

    const crossObj = buildObj('ORD-123456', { id: 660001, amount_cents: 3500 });
    await expect(
      service.handlePaymobWebhook(
        { obj: crossObj },
        PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC, crossObj),
      ),
    ).rejects.toThrow(BadRequestException);

    const tamperedObj = buildObj(`PROMO-${promoPaymentId}`, {
      id: 660002,
      amount_cents: 100,
    });
    await expect(
      service.handlePaymobWebhook(
        { obj: tamperedObj },
        PaymobHmacVerifier.computeOfficialHmac(TEST_HMAC, tamperedObj),
      ),
    ).rejects.toThrow(BadRequestException);
  });
});
