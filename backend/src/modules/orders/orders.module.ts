import { Module } from '@nestjs/common';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { AdminOrdersController } from './admin-orders.controller';
import { OrdersController } from './orders.controller';
import { OrdersService } from './orders.service';
import { ShippingQuoteService } from './shipping-quote.service';
import { OrderOutboxService } from './services/order-outbox.service';
import { OrderPaymentsService } from './services/order-payments.service';

@Module({
  imports: [AdminAuthModule],
  controllers: [OrdersController, AdminOrdersController],
  providers: [
    OrdersService,
    ShippingQuoteService,
    OrderOutboxService,
    OrderPaymentsService,
  ],
  exports: [
    OrdersService,
    ShippingQuoteService,
    OrderOutboxService,
    OrderPaymentsService,
  ],
})
export class OrdersModule {}
