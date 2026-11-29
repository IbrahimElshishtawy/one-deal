import { Module } from '@nestjs/common';
import { AccountsModule } from '../accounts/accounts.module';
import { SellerSettingsController } from './seller-settings.controller';
import { SellerSettingsService } from './seller-settings.service';

@Module({
  imports: [AccountsModule],
  controllers: [SellerSettingsController],
  providers: [SellerSettingsService],
  exports: [SellerSettingsService],
})
export class SellerSettingsModule {}
