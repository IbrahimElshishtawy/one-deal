import { Module } from '@nestjs/common';
import { AccountsModule } from '../accounts/accounts.module';
import { ListingsModule } from '../listings/listings.module';
import { SellerCenterController } from './seller-center.controller';
import { SellerCenterService } from './seller-center.service';
import { PropertyWorkspaceService } from './property-workspace.service';

@Module({
  imports: [AccountsModule, ListingsModule],
  controllers: [SellerCenterController],
  providers: [SellerCenterService, PropertyWorkspaceService],
  exports: [SellerCenterService, PropertyWorkspaceService],
})
export class SellerCenterModule {}
