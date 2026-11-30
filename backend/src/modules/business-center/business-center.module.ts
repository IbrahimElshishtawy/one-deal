import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { SectionMembershipsModule } from '../section-memberships/section-memberships.module';
import { SellerSettingsModule } from '../seller-settings/seller-settings.module';
import { BusinessCenterController } from './business-center.controller';
import { BusinessContextHelper } from './services/business-context.helper';
import { BusinessOverviewService } from './services/business-overview.service';
import { BusinessActivitiesService } from './services/business-activities.service';
import { BusinessListingsService } from './services/business-listings.service';
import { BusinessInquiriesService } from './services/business-inquiries.service';
import { BusinessConversationsService } from './services/business-conversations.service';
import { BusinessAnalyticsService } from './services/business-analytics.service';

@Module({
  imports: [PrismaModule, SectionMembershipsModule, SellerSettingsModule],
  controllers: [BusinessCenterController],
  providers: [
    BusinessContextHelper,
    BusinessOverviewService,
    BusinessActivitiesService,
    BusinessListingsService,
    BusinessInquiriesService,
    BusinessConversationsService,
    BusinessAnalyticsService,
  ],
})
export class BusinessCenterModule {}
