import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { AccountsModule } from '../accounts/accounts.module';
import { ListingsModule } from '../listings/listings.module';
import { AdminCommerceController } from './admin-commerce.controller';
import { CommerceOperationsService } from './commerce-operations.service';
import { AdminPropertyOperationsController } from './admin-property-operations.controller';
import { AdminFeedbackModerationController } from './admin-feedback-moderation.controller';
import { PropertyOperationsService } from './property-operations.service';
import { ElectronicsDecorConfigService } from './electronics-decor-config.service';
import { ShopTheLookService } from './shop-the-look.service';
import { RoomsService } from './rooms.service';
import { SmartBundlesService } from './smart-bundles.service';
import { PreOwnedService } from './pre-owned.service';
import { AppliancesDiscoveryService } from './appliances-discovery.service';
import { HomeLivingMarketplaceService } from './home-living-marketplace.service';
import { HomeSetupPlannerService } from './home-setup-planner.service';
import { HomeSetupPlannerController } from './home-setup-planner.controller';
import { FinancingRequestsService } from './financing-requests.service';
import {
  AdminFinancingController,
  BuyerFinancingController,
} from './financing-requests.controller';
import { ReelsAndShowroomsService } from './reels-and-showrooms.service';
import {
  AdminReelsController,
  ReelsAndShowroomsController,
} from './reels-and-showrooms.controller';
import { HomeLivingCentersService } from './home-living-centers.service';
import {
  AdminEcosystemOverviewController,
  HomeLivingCentersController,
} from './home-living-centers.controller';
import { AdminElectronicsDecorController } from './admin-electronics-decor.controller';
import { PublicElectronicsDecorController } from './public-electronics-decor.controller';
import { SavedDesignsService } from './saved-designs.service';
import { SavedDesignsController } from './saved-designs.controller';
import { BuyerQuickActionsService } from './buyer-quick-actions.service';
import {
  AdminBuyerQuickActionsController,
  BuyerQuickActionsController,
} from './buyer-quick-actions.controller';

@Module({
  imports: [PrismaModule, AdminAuthModule, AccountsModule, ListingsModule],
  controllers: [
    AdminCommerceController,
    AdminPropertyOperationsController,
    AdminFeedbackModerationController,
    AdminElectronicsDecorController,
    PublicElectronicsDecorController,
    HomeSetupPlannerController,
    BuyerFinancingController,
    AdminFinancingController,
    ReelsAndShowroomsController,
    AdminReelsController,
    HomeLivingCentersController,
    AdminEcosystemOverviewController,
    SavedDesignsController,
    BuyerQuickActionsController,
    AdminBuyerQuickActionsController,
  ],
  providers: [
    CommerceOperationsService,
    PropertyOperationsService,
    ElectronicsDecorConfigService,
    ShopTheLookService,
    RoomsService,
    SmartBundlesService,
    PreOwnedService,
    AppliancesDiscoveryService,
    HomeLivingMarketplaceService,
    HomeSetupPlannerService,
    FinancingRequestsService,
    ReelsAndShowroomsService,
    HomeLivingCentersService,
    SavedDesignsService,
    BuyerQuickActionsService,
  ],
  exports: [
    CommerceOperationsService,
    PropertyOperationsService,
    ElectronicsDecorConfigService,
    ShopTheLookService,
    RoomsService,
    SmartBundlesService,
    PreOwnedService,
    AppliancesDiscoveryService,
    HomeLivingMarketplaceService,
    HomeSetupPlannerService,
    FinancingRequestsService,
    ReelsAndShowroomsService,
    HomeLivingCentersService,
    SavedDesignsService,
    BuyerQuickActionsService,
  ],
})
export class CommerceOperationsModule {}
