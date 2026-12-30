import { Body, Controller, Headers, HttpCode, Post, Query } from '@nestjs/common';
import {
  PaymentGatewayWebhookService,
  PaymentWebhookPayload,
} from './services/payment-gateway-webhook.service';

@Controller('orders/payments/webhooks')
export class PaymentGatewayWebhookController {
  constructor(private readonly webhookService: PaymentGatewayWebhookService) {}

  @Post('gateway')
  @HttpCode(200)
  handleGatewayWebhook(
    @Body() payload: PaymentWebhookPayload,
    @Headers('x-payment-signature') signature?: string,
  ) {
    const rawPayload = JSON.stringify(payload);
    return this.webhookService.processVerifiedWebhook(
      payload,
      rawPayload,
      signature,
    );
  }

  @Post('paymob')
  @HttpCode(200)
  handlePaymobWebhook(
    @Body() payload: Record<string, any>,
    @Query('hmac') queryHmac?: string,
    @Headers('x-paymob-hmac') paymobHmac?: string,
  ) {
    return this.webhookService.processPaymobWebhook(
      payload,
      queryHmac ?? paymobHmac,
    );
  }
}
