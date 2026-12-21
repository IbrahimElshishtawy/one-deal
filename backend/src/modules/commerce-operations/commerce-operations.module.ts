import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { ListingsModule } from '../listings/listings.module';
import { AdminCommerceController } from './admin-commerce.controller';
import { CommerceOperationsService } from './commerce-operations.service';
import { AdminPropertyOperationsController } from './admin-property-operations.controller';
import { AdminFeedbackModerationController } from './admin-feedback-moderation.controller';
import { PropertyOperationsService } from './property-operations.service';

@Module({
  imports: [PrismaModule, AdminAuthModule, ListingsModule],
  controllers: [
    AdminCommerceController,
    AdminPropertyOperationsController,
    AdminFeedbackModerationController,
  ],
  providers: [CommerceOperationsService, PropertyOperationsService],
  exports: [CommerceOperationsService, PropertyOperationsService],
})
export class CommerceOperationsModule {}
