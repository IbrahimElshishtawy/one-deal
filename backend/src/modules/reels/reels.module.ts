import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module';
import { AccountsModule } from '../accounts/accounts.module';
import { SellerReelsController } from './controllers/seller-reels.controller';
import { ReelsWebhookController } from './controllers/reels-webhook.controller';
import { CloudflareStreamService } from './services/cloudflare-stream.service';
import { ReelsSellerService } from './services/reels-seller.service';
import { ReelsWebhookService } from './services/reels-webhook.service';

@Module({
  imports: [AuthModule, AccountsModule],
  controllers: [SellerReelsController, ReelsWebhookController],
  providers: [CloudflareStreamService, ReelsSellerService, ReelsWebhookService],
  exports: [CloudflareStreamService, ReelsSellerService],
})
export class ReelsModule {}
