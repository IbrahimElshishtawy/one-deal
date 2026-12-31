import { Module, NestModule, MiddlewareConsumer } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { validateEnv } from './core/config/env.config';
import { PrismaModule } from './core/database/prisma.module';
import { PaymobGatewayModule } from './core/payments/paymob/paymob-gateway.module';
import { HealthController } from './core/health/health.controller';
import { RequestIdMiddleware } from './core/middleware/request-id.middleware';

import { AuthModule } from './modules/auth/auth.module';
import { UsersModule } from './modules/users/users.module';
import { AccountsModule } from './modules/accounts/accounts.module';
import { CategoriesModule } from './modules/categories/categories.module';
import { MediaModule } from './modules/media/media.module';
import { ListingsModule } from './modules/listings/listings.module';
import { HomeModule } from './modules/home/home.module';
import { SearchModule } from './modules/search/search.module';
import { ChatModule } from './modules/chat/chat.module';
import { VideoModule } from './modules/video/video.module';
import { ReelsModule } from './modules/reels/reels.module';
import { PaymentsModule } from './modules/payments/payments.module';
import { ModerationModule } from './modules/moderation/moderation.module';
import { NotificationsModule } from './modules/notifications/notifications.module';
import { LocationsModule } from './modules/locations/locations.module';
import { FavoritesModule } from './modules/favorites/favorites.module';
import { BookingsModule } from './modules/bookings/bookings.module';
import { RealEstateWorkflowModule } from './modules/real-estate-workflows/real-estate-workflow.module';
import { ViewingsModule } from './modules/viewings/viewings.module';
import { RfqModule } from './modules/rfq/rfq.module';
import { CartModule } from './modules/cart/cart.module';
import { OrdersModule } from './modules/orders/orders.module';
import { CommerceOperationsModule } from './modules/commerce-operations/commerce-operations.module';
import { ActivityHubModule } from './modules/activity-hub/activity-hub.module';
import { QuotasModule } from './modules/quotas/quotas.module';
import { PlatformSettingsModule } from './modules/platform-settings/platform-settings.module';
import { StaffModule } from './modules/staff/staff.module';
import { EmailModule } from './modules/email/email.module';
import { AdminAuthModule } from './modules/admin-auth/admin-auth.module';
import { AdminOperationsModule } from './modules/admin-operations/admin-operations.module';
import { SellerCenterModule } from './modules/seller-center/seller-center.module';
import { SellerSettingsModule } from './modules/seller-settings/seller-settings.module';
import { SectionMembershipsModule } from './modules/section-memberships/section-memberships.module';
import { BusinessCenterModule } from './modules/business-center/business-center.module';
import { SupportModule } from './modules/support/support.module';
import { AppUpdateModule } from './modules/app-update/app-update.module';
import { OtaUpdatesModule } from './modules/ota-updates/ota-updates.module';
import { PurchaseRequestsModule } from './modules/purchase-requests/purchase-requests.module';
import { MobileConfigModule } from './modules/mobile-config/mobile-config.module';
import { NavigationExperienceModule } from './modules/navigation-experience/navigation-experience.module';
import { AdPlacementsModule } from './modules/ad-placements/ad-placements.module';
import { EnterpriseOpsModule } from './modules/enterprise-ops/enterprise-ops.module';
import { AuthPolicyModule } from './modules/auth-policy/auth-policy.module';
import { OnboardingCmsModule } from './modules/onboarding-cms/onboarding-cms.module';
import { WelcomeScreenModule } from './modules/welcome-screen/welcome-screen.module';
import { HomeCmsModule } from './modules/home-cms/home-cms.module';
import { FiltersModule } from './modules/filters/filters.module';
import { WhatsAppModule } from './modules/whatsapp/whatsapp.module';
import { WorkflowsModule } from './modules/workflows/workflows.module';
import { BuyerRequestsModule } from './modules/buyer-requests/buyer-requests.module';
import { OffersModule } from './modules/offers/offers.module';
import { NegotiationsModule } from './modules/negotiations/negotiations.module';
import { AgreementsModule } from './modules/agreements/agreements.module';
import { TransactionPaymentsModule } from './modules/transaction-payments/transaction-payments.module';
import { FulfillmentModule } from './modules/fulfillment/fulfillment.module';
import { DisputesModule } from './modules/disputes/disputes.module';
import { SpacePlannerModule } from './modules/space-planner/space-planner.module';
import { EngineeringServicesModule } from './modules/engineering-services/engineering-services.module';
import { AutomotiveOpsModule } from './modules/automotive-ops/automotive-ops.module';
import { FashionOpsModule } from './modules/fashion-ops/fashion-ops.module';
import { UniversalListingModule } from './modules/universal-listing/universal-listing.module';

import { RedisModule } from './core/redis/redis.module';
import { MetricsModule } from './core/metrics/metrics.module';
import { WorkerModule } from './workers/worker.module';

const isPaymentsEnabled = process.env.ENABLE_V2_PAYMENTS === 'true';

@Module({
  imports: [
    ConfigModule.forRoot({
      isGlobal: true,
      validate: validateEnv,
    }),
    PrismaModule,
    PaymobGatewayModule,
    RedisModule,
    MetricsModule,
    WorkerModule,
    AuthModule,
    EmailModule,
    UsersModule,
    AccountsModule,
    CategoriesModule,
    MediaModule,
    ListingsModule,
    HomeModule,
    SearchModule,
    ChatModule,
    VideoModule,
    ReelsModule,
    ModerationModule,
    NotificationsModule,
    LocationsModule,
    FavoritesModule,
    BookingsModule,
    RealEstateWorkflowModule,
    ViewingsModule,
    RfqModule,
    CartModule,
    OrdersModule,
    CommerceOperationsModule,
    ActivityHubModule,
    QuotasModule,
    PlatformSettingsModule,
    StaffModule,
    AdminAuthModule,
    AdminOperationsModule,
    SellerCenterModule,
    SellerSettingsModule,
    SectionMembershipsModule,
    BusinessCenterModule,
    SupportModule,
    AppUpdateModule,
    OtaUpdatesModule,
    PurchaseRequestsModule,
    MobileConfigModule,
    NavigationExperienceModule,
    AdPlacementsModule,
    EnterpriseOpsModule,
    AuthPolicyModule,
    OnboardingCmsModule,
    WelcomeScreenModule,
    AutomotiveOpsModule,
    FashionOpsModule,
    HomeCmsModule,
    FiltersModule,
    WhatsAppModule,
    WorkflowsModule,
    BuyerRequestsModule,
    OffersModule,
    NegotiationsModule,
    AgreementsModule,
    TransactionPaymentsModule,
    FulfillmentModule,
    DisputesModule,
    SpacePlannerModule,
    EngineeringServicesModule,
    UniversalListingModule,
    ...(isPaymentsEnabled ? [PaymentsModule] : []),
  ],
  controllers: [HealthController],
})
export class AppModule implements NestModule {
  configure(consumer: MiddlewareConsumer) {
    consumer.apply(RequestIdMiddleware).forRoutes('*');
  }
}
