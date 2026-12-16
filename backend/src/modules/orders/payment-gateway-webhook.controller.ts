import { Body, Controller, Headers, HttpCode, Post } from '@nestjs/common';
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
}
