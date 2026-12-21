import { Module } from '@nestjs/common';
import { AccountsModule } from '../accounts/accounts.module';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { AdminOrdersController } from './admin-orders.controller';
import { OrdersController } from './orders.controller';
import { OrdersService } from './orders.service';
import { PaymentGatewayWebhookController } from './payment-gateway-webhook.controller';
import { ShippingQuoteService } from './shipping-quote.service';
import { OrderOutboxService } from './services/order-outbox.service';
import { OrderPaymentsService } from './services/order-payments.service';
import { PaymentGatewayWebhookService } from './services/payment-gateway-webhook.service';

@Module({
  imports: [AdminAuthModule, AccountsModule],
  controllers: [
    OrdersController,
    AdminOrdersController,
    PaymentGatewayWebhookController,
  ],
  providers: [
    OrdersService,
    ShippingQuoteService,
    OrderOutboxService,
    OrderPaymentsService,
    PaymentGatewayWebhookService,
  ],
  exports: [
    OrdersService,
    ShippingQuoteService,
    OrderOutboxService,
    OrderPaymentsService,
    PaymentGatewayWebhookService,
  ],
})
export class OrdersModule {}
