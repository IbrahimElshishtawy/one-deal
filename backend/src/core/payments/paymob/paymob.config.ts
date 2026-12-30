import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { PaymobConfigError } from './paymob.errors';
import { PaymobPaymentMethod } from './paymob.types';

const PLACEHOLDER_INTEGRATION_IDS = new Set([0, 12345, 123456, 999999]);

@Injectable()
export class PaymobGatewayConfig {
  constructor(private readonly configService: ConfigService) {}

  get nodeEnv(): string {
    return this.configService.get<string>('NODE_ENV', 'development');
  }

  get baseUrl(): string {
    const raw = (
      this.configService.get<string>('PAYMOB_API_BASE_URL', '') ||
      'https://accept.paymob.com'
    )
      .trim()
      .replace(/\/+$/, '');
    if (this.nodeEnv === 'production' && !raw.startsWith('https://')) {
      throw new PaymobConfigError('Paymob API base URL must use HTTPS in production');
    }
    return raw;
  }

  get timeoutMs(): number {
    const val = Number(this.configService.get<number>('PAYMOB_TIMEOUT_MS', 12000));
    return Number.isFinite(val) && val >= 1000 ? val : 12000;
  }

  get secretKey(): string {
    const val = (this.configService.get<string>('PAYMOB_SECRET_KEY', '') || '').trim();
    if (!val || val.includes('placeholder')) {
      throw new PaymobConfigError('PAYMOB_SECRET_KEY is missing or placeholder');
    }
    return val;
  }

  get publicKey(): string {
    const val = (this.configService.get<string>('PAYMOB_PUBLIC_KEY', '') || '').trim();
    if (!val || val.includes('placeholder')) {
      throw new PaymobConfigError('PAYMOB_PUBLIC_KEY is missing or placeholder');
    }
    return val;
  }

  get hmacSecret(): string {
    const val = (this.configService.get<string>('PAYMOB_HMAC_SECRET', '') || '').trim();
    if (!val || val.includes('placeholder') || val === 'test_hmac_secret') {
      throw new PaymobConfigError('PAYMOB_HMAC_SECRET is missing or placeholder');
    }
    return val;
  }

  getIntegrationIds(methods: PaymobPaymentMethod[]): number[] {
    if (!methods || methods.length === 0) {
      throw new PaymobConfigError('At least one Paymob payment method is required');
    }
    const ids: number[] = [];
    for (const method of methods) {
      const envKey =
        method === 'CARD'
          ? 'PAYMOB_INTEGRATION_ID_CARD'
          : 'PAYMOB_INTEGRATION_ID_WALLET';
      const id = Number(this.configService.get<number>(envKey, 0));
      if (!Number.isInteger(id) || id <= 0 || PLACEHOLDER_INTEGRATION_IDS.has(id)) {
        throw new PaymobConfigError(
          `${envKey} is missing or configured with an invalid placeholder ID`,
        );
      }
      if (!ids.includes(id)) ids.push(id);
    }
    return ids;
  }
}
