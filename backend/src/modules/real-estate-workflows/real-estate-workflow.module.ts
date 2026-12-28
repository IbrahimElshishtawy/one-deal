import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { AdminRealEstateOffersController } from './admin-real-estate-offers.controller';
import { AdminRealEstateWorkflowController } from './admin-real-estate-workflow.controller';
import { RealEstateHubController } from './real-estate-hub.controller';
import { RealEstateHubService } from './real-estate-hub.service';
import { RealEstateOffersController } from './real-estate-offers.controller';
import { RealEstateOffersService } from './real-estate-offers.service';
import { RealEstateWorkflowController } from './real-estate-workflow.controller';
import { RealEstateWorkflowService } from './real-estate-workflow.service';

@Module({
  imports: [PrismaModule, AdminAuthModule],
  controllers: [
    RealEstateWorkflowController,
    AdminRealEstateWorkflowController,
    RealEstateOffersController,
    AdminRealEstateOffersController,
    RealEstateHubController,
  ],
  providers: [
    RealEstateWorkflowService,
    RealEstateOffersService,
    RealEstateHubService,
  ],
  exports: [
    RealEstateWorkflowService,
    RealEstateOffersService,
    RealEstateHubService,
  ],
})
export class RealEstateWorkflowModule {}
