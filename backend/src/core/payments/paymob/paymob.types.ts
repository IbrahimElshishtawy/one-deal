export type PaymobPaymentMethod = 'CARD' | 'WALLET';

export type PaymobDomainPrefix = 'PROMO' | 'MNT-PAY' | 'TX' | 'ORD';

export interface PaymobBillingData {
  firstName: string;
  lastName: string;
  phoneNumber: string;
  email: string;
  city?: string;
  country?: string;
  street?: string;
}

export interface CreatePaymobIntentionInput {
  domain: PaymobDomainPrefix;
  specialReference: string;
  idempotencyKey: string;
  amountEgp: number;
  currency?: string;
  methods: PaymobPaymentMethod[];
  billingData: PaymobBillingData;
  notificationUrl?: string;
  redirectionUrl?: string;
  extras?: Record<string, unknown>;
}

export interface CreatePaymobIntentionResult {
  intentionId: string;
  clientSecret: string;
  checkoutUrl: string;
  specialReference: string;
  amountCents: number;
  currency: string;
  integrationIds: number[];
  cachedByIdempotency: boolean;
}

export interface PaymobOfficialWebhookObj {
  id: number | string;
  amount_cents?: number | string;
  created_at?: string;
  currency?: string;
  error_occured?: boolean;
  has_parent_transaction?: boolean;
  integration_id?: number | string;
  is_3d_secure?: boolean;
  is_auth?: boolean;
  is_capture?: boolean;
  is_refunded?: boolean;
  is_standalone_payment?: boolean;
  is_voided?: boolean;
  owner?: number | string;
  pending?: boolean;
  success?: boolean;
  order?: {
    id?: number | string;
    merchant_order_id?: string;
  };
  source_data?: {
    pan?: string;
    sub_type?: string;
    type?: string;
  };
}

export interface PaymobHttpResponse {
  status: number;
  ok: boolean;
  body: Record<string, any>;
}

export interface PaymobHttpTransport {
  post(
    url: string,
    headers: Record<string, string>,
    body: Record<string, unknown>,
    timeoutMs: number,
  ): Promise<PaymobHttpResponse>;
}

export const PAYMOB_HTTP_TRANSPORT = Symbol('PAYMOB_HTTP_TRANSPORT');
