import { Module } from '@nestjs/common';
import {
  MockPaymentProviderAdapter,
  PaymobPaymentProviderAdapter,
} from './payment-provider.adapter';
import { TransactionPaymentsController } from './transaction-payments.controller';
import { TransactionPaymentsService } from './transaction-payments.service';

@Module({
  controllers: [TransactionPaymentsController],
  providers: [
    MockPaymentProviderAdapter,
    PaymobPaymentProviderAdapter,
    TransactionPaymentsService,
  ],
  exports: [TransactionPaymentsService],
})
export class TransactionPaymentsModule {}
