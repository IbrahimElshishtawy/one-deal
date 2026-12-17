import { Module } from '@nestjs/common';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { NotificationsModule } from '../notifications/notifications.module';
import { MetricsModule } from '../../core/metrics/metrics.module';
import { AdminDashboardAnalyticsService } from './services/admin-dashboard-analytics.service';
import { AdminMarketplaceService } from './services/admin-marketplace.service';
import { AdminGrowthPlatformService } from './services/admin-growth-platform.service';
import { AdminViewingsService } from './services/admin-viewings.service';
import { AdminIntelligenceService } from './services/admin-intelligence.service';
import { AdminDashboardController } from './controllers/admin-dashboard.controller';
import { AdminUsersController } from './controllers/admin-users.controller';
import { AdminListingsController } from './controllers/admin-listings.controller';
import { AdminMessagingController } from './controllers/admin-messaging.controller';
import { AdminNotificationsController } from './controllers/admin-notifications.controller';
import {
  AdminCmsController,
  CmsPublicController,
} from './controllers/admin-cms.controller';
import { AdminAnalyticsController } from './controllers/admin-analytics.controller';
import { AdminSystemController } from './controllers/admin-system.controller';
import { AdminFeatureFlagsController } from './controllers/admin-feature-flags.controller';
import { AdminViewingsController } from './controllers/admin-viewings.controller';
import { AdminIntelligenceController } from './controllers/admin-intelligence.controller';

@Module({
  imports: [AdminAuthModule, NotificationsModule, MetricsModule],
  controllers: [
    AdminDashboardController,
    AdminUsersController,
    AdminListingsController,
    AdminMessagingController,
    AdminNotificationsController,
    AdminCmsController,
    CmsPublicController,
    AdminAnalyticsController,
    AdminSystemController,
    AdminFeatureFlagsController,
    AdminViewingsController,
    AdminIntelligenceController,
  ],
  providers: [
    AdminDashboardAnalyticsService,
    AdminMarketplaceService,
    AdminGrowthPlatformService,
    AdminViewingsService,
    AdminIntelligenceService,
  ],
  exports: [
    AdminDashboardAnalyticsService,
    AdminMarketplaceService,
    AdminGrowthPlatformService,
    AdminViewingsService,
    AdminIntelligenceService,
  ],
})
export class AdminOperationsModule {}
