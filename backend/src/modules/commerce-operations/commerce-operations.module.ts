import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { ListingsModule } from '../listings/listings.module';
import { AdminCommerceController } from './admin-commerce.controller';
import { CommerceOperationsService } from './commerce-operations.service';
import { AdminPropertyOperationsController } from './admin-property-operations.controller';
import { AdminFeedbackModerationController } from './admin-feedback-moderation.controller';
import { PropertyOperationsService } from './property-operations.service';
import { ElectronicsDecorConfigService } from './electronics-decor-config.service';
import { ShopTheLookService } from './shop-the-look.service';
import { RoomsService } from './rooms.service';
import { AdminElectronicsDecorController } from './admin-electronics-decor.controller';
import { PublicElectronicsDecorController } from './public-electronics-decor.controller';

@Module({
  imports: [PrismaModule, AdminAuthModule, ListingsModule],
  controllers: [
    AdminCommerceController,
    AdminPropertyOperationsController,
    AdminFeedbackModerationController,
    AdminElectronicsDecorController,
    PublicElectronicsDecorController,
  ],
  providers: [
    CommerceOperationsService,
    PropertyOperationsService,
    ElectronicsDecorConfigService,
    ShopTheLookService,
    RoomsService,
  ],
  exports: [
    CommerceOperationsService,
    PropertyOperationsService,
    ElectronicsDecorConfigService,
    ShopTheLookService,
    RoomsService,
  ],
})
export class CommerceOperationsModule {}
