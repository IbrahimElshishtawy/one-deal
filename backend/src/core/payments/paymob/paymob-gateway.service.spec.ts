import { PaymobGatewayConfig } from './paymob.config';
import {
  PaymobConfigError,
  PaymobIntegrationNotFoundError,
  PaymobNetworkError,
  PaymobSignatureError,
  PaymobTimeoutError,
  PaymobValidationError,
} from './paymob.errors';
import { PaymobGatewayService } from './paymob-gateway.service';
import { PaymobHmacVerifier } from './paymob-hmac.verifier';
import { PaymobHttpTransport } from './paymob.types';

describe('PaymobGatewayService (Phase 1 Shared Infrastructure)', () => {
  const makeConfigService = (overrides: Record<string, any> = {}) =>
    ({
      get: jest.fn((key: string, def?: any) => {
        const defaults: Record<string, any> = {
          NODE_ENV: 'test',
          PAYMOB_API_BASE_URL: 'https://accept.paymob.com',
          PAYMOB_TIMEOUT_MS: 5000,
          PAYMOB_SECRET_KEY: 'egy_sk_test_mock_key',
          PAYMOB_PUBLIC_KEY: 'egy_pk_test_mock_key',
          PAYMOB_HMAC_SECRET: 'mock_hmac_secret_12345',
          PAYMOB_INTEGRATION_ID_CARD: 501234,
          PAYMOB_INTEGRATION_ID_WALLET: 505678,
          ...overrides,
        };
        return key in defaults ? defaults[key] : def;
      }),
    }) as any;

  const baseInput = {
    domain: 'MNT-PAY' as const,
    specialReference: 'MNT-PAY-1001',
    idempotencyKey: 'idem-key-1001',
    amountEgp: 450,
    currency: 'EGP',
    methods: ['CARD'] as ('CARD' | 'WALLET')[],
    billingData: {
      firstName: 'Ahmed',
      lastName: 'Ali',
      phoneNumber: '+201000000000',
      email: 'ahmed@dealone.eg',
    },
  };

  it('creates valid Card, Wallet, and combined Card+Wallet Intentions with Unified Checkout URL', async () => {
    const transport: PaymobHttpTransport = {
      post: jest.fn(async (_url, _headers, body) => ({
        status: 201,
        ok: true,
        body: { id: 'int_1', client_secret: 'cs_test_abc', sent: body },
      })),
    };
    const service = new PaymobGatewayService(
      new PaymobGatewayConfig(makeConfigService()),
      transport,
    );

    const cardRes = await service.createIntention(baseInput);
    expect(cardRes.integrationIds).toEqual([501234]);
    expect(cardRes.amountCents).toBe(45000);
    expect(cardRes.checkoutUrl).toContain(
      'https://accept.paymob.com/unifiedcheckout/?publicKey=egy_pk_test_mock_key&clientSecret=cs_test_abc',
    );

    const walletRes = await service.createIntention({
      ...baseInput,
      idempotencyKey: 'idem-key-wallet',
      methods: ['WALLET'],
    });
    expect(walletRes.integrationIds).toEqual([505678]);

    const bothRes = await service.createIntention({
      ...baseInput,
      idempotencyKey: 'idem-key-both',
      methods: ['CARD', 'WALLET'],
    });
    expect(bothRes.integrationIds).toEqual([501234, 505678]);
  });

  it('rejects invalid requests, non-HTTPS in production, missing IDs, and placeholder IDs', async () => {
    const transport: PaymobHttpTransport = { post: jest.fn() };

    const svcValid = new PaymobGatewayService(
      new PaymobGatewayConfig(makeConfigService()),
      transport,
    );
    await expect(
      svcValid.createIntention({ ...baseInput, amountEgp: 0 }),
    ).rejects.toThrow(PaymobValidationError);
    await expect(
      svcValid.createIntention({ ...baseInput, idempotencyKey: 'a' }),
    ).rejects.toThrow(PaymobValidationError);

    const svcMissingId = new PaymobGatewayService(
      new PaymobGatewayConfig(
        makeConfigService({ PAYMOB_INTEGRATION_ID_CARD: 0 }),
      ),
      transport,
    );
    await expect(svcMissingId.createIntention(baseInput)).rejects.toThrow(
      PaymobConfigError,
    );

    const svcPlaceholderId = new PaymobGatewayService(
      new PaymobGatewayConfig(
        makeConfigService({ PAYMOB_INTEGRATION_ID_CARD: 123456 }),
      ),
      transport,
    );
    await expect(svcPlaceholderId.createIntention(baseInput)).rejects.toThrow(
      PaymobConfigError,
    );

    const svcProdHttp = new PaymobGatewayService(
      new PaymobGatewayConfig(
        makeConfigService({
          NODE_ENV: 'production',
          PAYMOB_API_BASE_URL: 'http://accept.paymob.com',
        }),
      ),
      transport,
    );
    await expect(svcProdHttp.createIntention(baseInput)).rejects.toThrow(
      PaymobConfigError,
    );
  });

  it('deduplicates duplicate Idempotency-Key without calling HTTP transport twice', async () => {
    const postMock = jest.fn(async () => ({
      status: 201,
      ok: true,
      body: { id: 'int_dup', client_secret: 'cs_dup' },
    }));
    const service = new PaymobGatewayService(
      new PaymobGatewayConfig(makeConfigService()),
      { post: postMock },
    );

    const first = await service.createIntention(baseInput);
    const second = await service.createIntention(baseInput);

    expect(first.cachedByIdempotency).toBe(false);
    expect(second.cachedByIdempotency).toBe(true);
    expect(second.clientSecret).toBe('cs_dup');
    expect(postMock).toHaveBeenCalledTimes(1);
  });

  it('handles timeout, network failure, and Paymob 404 integration not found errors', async () => {
    const timeoutSvc = new PaymobGatewayService(
      new PaymobGatewayConfig(makeConfigService()),
      {
        post: jest.fn(async () => {
          throw new PaymobTimeoutError(5000);
        }),
      },
    );
    await expect(timeoutSvc.createIntention(baseInput)).rejects.toThrow(
      PaymobTimeoutError,
    );

    const netSvc = new PaymobGatewayService(
      new PaymobGatewayConfig(makeConfigService()),
      {
        post: jest.fn(async () => {
          throw new PaymobNetworkError();
        }),
      },
    );
    await expect(netSvc.createIntention(baseInput)).rejects.toThrow(
      PaymobNetworkError,
    );

    const notFoundSvc = new PaymobGatewayService(
      new PaymobGatewayConfig(makeConfigService()),
      {
        post: jest.fn(async () => ({
          status: 404,
          ok: false,
          body: { detail: 'Integration ID does not exist' },
        })),
      },
    );
    await expect(notFoundSvc.createIntention(baseInput)).rejects.toThrow(
      PaymobIntegrationNotFoundError,
    );
  });

  it('verifies official Paymob HMAC, amount, currency, and blocks cross-domain references', () => {
    const service = new PaymobGatewayService(
      new PaymobGatewayConfig(makeConfigService()),
      { post: jest.fn() },
    );

    const obj = {
      id: 999111,
      amount_cents: 45000,
      currency: 'EGP',
      success: true,
      order: { id: 888, merchant_order_id: 'MNT-PAY-1001' },
      source_data: { pan: '1234', sub_type: 'MasterCard', type: 'card' },
    };

    const validHmac = PaymobHmacVerifier.computeOfficialHmac(
      'mock_hmac_secret_12345',
      obj,
    );
    expect(() => service.verifyWebhookSignature(obj, validHmac)).not.toThrow();
    expect(() => service.verifyWebhookSignature(obj, 'wrong_hmac')).toThrow(
      PaymobSignatureError,
    );

    expect(() => service.validatePaymentAmount(450, 45000)).not.toThrow();
    expect(() => service.validatePaymentAmount(450, 100)).toThrow(
      PaymobValidationError,
    );

    expect(() => service.validatePaymentCurrency('EGP', 'EGP')).not.toThrow();
    expect(() => service.validatePaymentCurrency('EGP', 'USD')).toThrow(
      PaymobValidationError,
    );

    expect(() =>
      service.validatePaymentReference('MNT-PAY', 'MNT-PAY-1001', 'MNT-PAY-1001'),
    ).not.toThrow();
    expect(() =>
      service.validatePaymentReference('MNT-PAY', 'MNT-PAY-1001', 'ORD-1001'),
    ).toThrow(PaymobValidationError);
  });
});
