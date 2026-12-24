import { Module } from '@nestjs/common';
import { MockPaymentProviderAdapter } from './payment-provider.adapter';
import { TransactionPaymentsController } from './transaction-payments.controller';
import { TransactionPaymentsService } from './transaction-payments.service';

@Module({
  controllers: [TransactionPaymentsController],
  providers: [MockPaymentProviderAdapter, TransactionPaymentsService],
  exports: [TransactionPaymentsService],
})
export class TransactionPaymentsModule {}
