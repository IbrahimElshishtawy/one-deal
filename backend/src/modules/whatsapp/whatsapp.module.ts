import { Global, Module } from '@nestjs/common';
import { PhoneNormalizationService } from '../../core/identity/phone-normalization.service';
import { SecurityAuditService } from '../../core/security/security-audit.service';
import { RateLimitGuard } from '../../core/guards/rate-limit.guard';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { WhatsAppAdminController } from './controllers/whatsapp-admin.controller';
import { WhatsAppWebhookController } from './controllers/whatsapp-webhook.controller';
import { WhatsAppQueueProcessor } from './processors/whatsapp-queue.processor';
import { BaileysWhatsAppProvider } from './providers/baileys-whatsapp.provider';
import { MetaCloudWhatsAppProvider } from './providers/meta-cloud-whatsapp.provider';
import { WhatsAppConnectionService } from './services/whatsapp-connection.service';
import { WhatsAppMessageService } from './services/whatsapp-message.service';
import { WhatsAppOtpService } from './services/whatsapp-otp.service';
import { WhatsAppSessionService } from './services/whatsapp-session.service';
import { WhatsAppTemplateService } from './services/whatsapp-template.service';

@Global()
@Module({
  imports: [AdminAuthModule],
  controllers: [WhatsAppAdminController, WhatsAppWebhookController],
  providers: [
    PhoneNormalizationService,
    SecurityAuditService,
    RateLimitGuard,
    WhatsAppSessionService,
    BaileysWhatsAppProvider,
    MetaCloudWhatsAppProvider,
    WhatsAppConnectionService,
    WhatsAppTemplateService,
    WhatsAppQueueProcessor,
    WhatsAppMessageService,
    WhatsAppOtpService,
  ],
  exports: [
    WhatsAppSessionService,
    WhatsAppConnectionService,
    WhatsAppTemplateService,
    WhatsAppQueueProcessor,
    WhatsAppMessageService,
    WhatsAppOtpService,
  ],
})
export class WhatsAppModule {}
