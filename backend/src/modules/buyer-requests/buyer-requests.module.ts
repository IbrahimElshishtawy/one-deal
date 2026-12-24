import { Module } from '@nestjs/common';
import { AccountsModule } from '../accounts/accounts.module';
import { BuyerRequestsController } from './buyer-requests.controller';
import { BuyerRequestsService } from './buyer-requests.service';

@Module({
  imports: [AccountsModule],
  controllers: [BuyerRequestsController],
  providers: [BuyerRequestsService],
  exports: [BuyerRequestsService],
})
export class BuyerRequestsModule {}
