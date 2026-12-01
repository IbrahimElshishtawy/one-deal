import { Module } from '@nestjs/common';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { OtaCicdWebhookGuard } from './guards/ota-cicd-webhook.guard';
import {
  OtaAdminController,
  OtaCicdController,
  OtaTelemetryController,
} from './ota-updates.controller';
import { OtaUpdatesService } from './ota-updates.service';

@Module({
  imports: [AdminAuthModule],
  controllers: [
    OtaAdminController,
    OtaCicdController,
    OtaTelemetryController,
  ],
  providers: [OtaUpdatesService, OtaCicdWebhookGuard],
  exports: [OtaUpdatesService],
})
export class OtaUpdatesModule {}
