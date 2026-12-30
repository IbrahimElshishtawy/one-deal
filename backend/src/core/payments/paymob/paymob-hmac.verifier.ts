import * as crypto from 'crypto';
import { PaymobSignatureError } from './paymob.errors';
import { PaymobOfficialWebhookObj } from './paymob.types';

export class PaymobHmacVerifier {
  /**
   * Computes Paymob's official 20-field alphabetical concatenated HMAC-SHA512 digest.
   */
  static computeOfficialHmac(
    secret: string,
    obj: PaymobOfficialWebhookObj,
  ): string {
    const concatenated = [
      obj.amount_cents ?? '',
      obj.created_at ?? '',
      obj.currency ?? '',
      obj.error_occured ?? '',
      obj.has_parent_transaction ?? '',
      obj.id ?? '',
      obj.integration_id ?? '',
      obj.is_3d_secure ?? '',
      obj.is_auth ?? '',
      obj.is_capture ?? '',
      obj.is_refunded ?? '',
      obj.is_standalone_payment ?? '',
      obj.is_voided ?? '',
      obj.order?.id ?? '',
      obj.owner ?? '',
      obj.pending ?? '',
      obj.source_data?.pan ?? '',
      obj.source_data?.sub_type ?? '',
      obj.source_data?.type ?? '',
      obj.success ?? '',
    ].join('');

    return crypto
      .createHmac('sha512', secret)
      .update(concatenated)
      .digest('hex');
  }

  static verify(
    secret: string,
    obj: PaymobOfficialWebhookObj,
    incomingHmac?: string,
  ): void {
    if (!incomingHmac || !incomingHmac.trim()) {
      throw new PaymobSignatureError('Missing Paymob webhook HMAC signature');
    }
    if (!obj || obj.id === undefined) {
      throw new PaymobSignatureError('Missing Paymob transaction object');
    }

    const expected = PaymobHmacVerifier.computeOfficialHmac(secret, obj);
    const incomingBuf = Buffer.from(incomingHmac.trim().toLowerCase(), 'utf8');
    const expectedBuf = Buffer.from(expected.toLowerCase(), 'utf8');

    if (
      incomingBuf.length !== expectedBuf.length ||
      !crypto.timingSafeEqual(incomingBuf, expectedBuf)
    ) {
      throw new PaymobSignatureError('Invalid Paymob webhook HMAC signature');
    }
  }
}
