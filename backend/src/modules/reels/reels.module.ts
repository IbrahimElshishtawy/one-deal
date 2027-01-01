import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { AccountsModule } from '../accounts/accounts.module';
import { SellerReelsController } from './controllers/seller-reels.controller';
import { ReelsWebhookController } from './controllers/reels-webhook.controller';
import { ReelsFeedController } from './controllers/reels-feed.controller';
import { AdminReelsController } from './controllers/admin-reels.controller';
import { CloudflareStreamService } from './services/cloudflare-stream.service';
import { ReelsSellerService } from './services/reels-seller.service';
import { ReelsWebhookService } from './services/reels-webhook.service';
import { ReelsFeedService } from './services/reels-feed.service';
import { AdminReelsService } from './services/admin-reels.service';

@Module({
  imports: [AuthModule, AccountsModule],
  controllers: [
    SellerReelsController,
    ReelsWebhookController,
    ReelsFeedController,
    AdminReelsController,
  ],
  providers: [
    CloudflareStreamService,
    ReelsSellerService,
    ReelsWebhookService,
    ReelsFeedService,
    AdminReelsService,
  ],
  exports: [
    CloudflareStreamService,
    ReelsSellerService,
    ReelsFeedService,
    AdminReelsService,
  ],
})
export class ReelsModule {}
