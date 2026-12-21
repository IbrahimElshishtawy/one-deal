import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { AdminRealEstateWorkflowController } from './admin-real-estate-workflow.controller';
import { RealEstateWorkflowController } from './real-estate-workflow.controller';
import { RealEstateWorkflowService } from './real-estate-workflow.service';

@Module({
  imports: [PrismaModule, AdminAuthModule],
  controllers: [
    RealEstateWorkflowController,
    AdminRealEstateWorkflowController,
  ],
  providers: [RealEstateWorkflowService],
  exports: [RealEstateWorkflowService],
})
export class RealEstateWorkflowModule {}
