import { Module } from '@nestjs/common';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { AdminOrdersController } from './admin-orders.controller';
import { OrdersController } from './orders.controller';
import { OrdersService } from './orders.service';
import { ShippingQuoteService } from './shipping-quote.service';

@Module({
  imports: [AdminAuthModule],
  controllers: [OrdersController, AdminOrdersController],
  providers: [OrdersService, ShippingQuoteService],
  exports: [OrdersService, ShippingQuoteService],
})
export class OrdersModule {}
