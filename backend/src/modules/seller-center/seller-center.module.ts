import { Module } from '@nestjs/common';
import { AccountsModule } from '../accounts/accounts.module';
import { ListingsModule } from '../listings/listings.module';
import { SellerCenterController } from './seller-center.controller';
import { SellerCenterService } from './seller-center.service';

@Module({
  imports: [AccountsModule, ListingsModule],
  controllers: [SellerCenterController],
  providers: [SellerCenterService],
  exports: [SellerCenterService],
})
export class SellerCenterModule {}
