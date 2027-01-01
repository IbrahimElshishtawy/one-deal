import { Module } from '@nestjs/common';
import { SecurityAuditService } from '../../core/security/security-audit.service';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { MediaController } from './media.controller';
import { AdminMediaController } from './admin-media.controller';
import { MediaService } from './media.service';
import { CloudflareImagesService } from './cloudflare-images.service';
import { ImageOptimizationService } from './image-optimization.service';
import { ImageOptimizationQueueService } from './image-optimization.queue';
import { AuthModule } from '../auth/auth.module';

@Module({
  imports: [AuthModule, AdminAuthModule],
  controllers: [MediaController, AdminMediaController],
  providers: [
    MediaService,
    CloudflareImagesService,
    ImageOptimizationService,
    ImageOptimizationQueueService,
    SecurityAuditService,
  ],
  exports: [
    MediaService,
    CloudflareImagesService,
    ImageOptimizationService,
    ImageOptimizationQueueService,
  ],
})
export class MediaModule {}
