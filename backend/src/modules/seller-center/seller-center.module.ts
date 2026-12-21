import { Module } from '@nestjs/common';
import { AccountsModule } from '../accounts/accounts.module';
import { ListingsModule } from '../listings/listings.module';
import { CommerceOperationsModule } from '../commerce-operations/commerce-operations.module';
import { SellerCenterController } from './seller-center.controller';
import { SellerCenterService } from './seller-center.service';
import { PropertyWorkspaceService } from './property-workspace.service';
import { ElectronicsDecorSellerService } from './electronics-decor-seller.service';

@Module({
  imports: [AccountsModule, ListingsModule, CommerceOperationsModule],
  controllers: [SellerCenterController],
  providers: [
    SellerCenterService,
    PropertyWorkspaceService,
    ElectronicsDecorSellerService,
  ],
  exports: [
    SellerCenterService,
    PropertyWorkspaceService,
    ElectronicsDecorSellerService,
  ],
})
export class SellerCenterModule {}
