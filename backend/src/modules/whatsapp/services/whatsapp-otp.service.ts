import { Injectable, Logger } from '@nestjs/common';
import { PrismaService } from '../../../core/database/prisma.service';
import { SecurityAuditService } from '../../../core/security/security-audit.service';
import { UpdateWhatsAppOtpSettingsDto } from '../dto/whatsapp.dto';
import { WhatsAppQueueProcessor } from '../processors/whatsapp-queue.processor';
import {
  WHATSAPP_DEFAULT_CONNECTION_ID,
  WHATSAPP_OTP_LIMITS,
  WHATSAPP_OTP_REDACTED_PREVIEW,
  WhatsAppProviderType,
} from '../whatsapp.constants';
import { WhatsAppConnectionService } from './whatsapp-connection.service';
import { WhatsAppTemplateService } from './whatsapp-template.service';

export interface WhatsAppOtpSettingsSnapshot {
  providerType: WhatsAppProviderType;
  otpEnabled: boolean;
  otpExpirySeconds: number;
  otpResendCooldownSeconds: number;
  otpMaxAttempts: number;
  otpPhoneRateLimitPer15m: number;
  otpIpRateLimitPer15m: number;
  otpAccountRateLimitPer15m: number;
  fallbackToSms: boolean;
  isConnected: boolean;
  updatedAt: string;
}

@Injectable()
export class WhatsAppOtpService {
  private readonly logger = new Logger(WhatsAppOtpService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly securityAudit: SecurityAuditService,
    private readonly connectionService: WhatsAppConnectionService,
    private readonly templateService: WhatsAppTemplateService,
    private readonly queueProcessor: WhatsAppQueueProcessor,
  ) {}

  async getOtpSettings(): Promise<WhatsAppOtpSettingsSnapshot> {
    const conn = await this.connectionService.getOrCreateConnection();
    const isConnected = await this.connectionService.isWhatsAppConnected();

    return {
      providerType: conn.providerType as WhatsAppProviderType,
      otpEnabled: conn.otpEnabled,
      otpExpirySeconds: this.clamp(
        conn.otpExpirySeconds,
        WHATSAPP_OTP_LIMITS.MIN_EXPIRY_SECONDS,
        WHATSAPP_OTP_LIMITS.MAX_EXPIRY_SECONDS,
      ),
      otpResendCooldownSeconds: this.clamp(
        conn.otpResendCooldownSeconds,
        WHATSAPP_OTP_LIMITS.MIN_COOLDOWN_SECONDS,
        WHATSAPP_OTP_LIMITS.MAX_COOLDOWN_SECONDS,
      ),
      otpMaxAttempts: this.clamp(
        conn.otpMaxAttempts,
        WHATSAPP_OTP_LIMITS.MIN_MAX_ATTEMPTS,
        WHATSAPP_OTP_LIMITS.MAX_MAX_ATTEMPTS,
      ),
      otpPhoneRateLimitPer15m: conn.otpPhoneRateLimitPer15m,
      otpIpRateLimitPer15m: conn.otpIpRateLimitPer15m,
      otpAccountRateLimitPer15m: conn.otpAccountRateLimitPer15m,
      fallbackToSms: conn.fallbackToSms,
      isConnected,
      updatedAt: conn.updatedAt.toISOString(),
    };
  }

  async updateOtpSettings(
    dto: UpdateWhatsAppOtpSettingsDto,
    staffId: string,
    ipAddress?: string,
    userAgent?: string,
  ): Promise<WhatsAppOtpSettingsSnapshot> {
    const before = await this.connectionService.getOrCreateConnection();

    await this.prisma.whatsAppConnection.update({
      where: { id: WHATSAPP_DEFAULT_CONNECTION_ID },
      data: {
        ...(dto.providerType !== undefined
          ? { providerType: dto.providerType }
          : {}),
        ...(dto.otpEnabled !== undefined ? { otpEnabled: dto.otpEnabled } : {}),
        ...(dto.otpExpirySeconds !== undefined
          ? { otpExpirySeconds: dto.otpExpirySeconds }
          : {}),
        ...(dto.otpResendCooldownSeconds !== undefined
          ? { otpResendCooldownSeconds: dto.otpResendCooldownSeconds }
          : {}),
        ...(dto.otpMaxAttempts !== undefined
          ? { otpMaxAttempts: dto.otpMaxAttempts }
          : {}),
        ...(dto.otpPhoneRateLimitPer15m !== undefined
          ? { otpPhoneRateLimitPer15m: dto.otpPhoneRateLimitPer15m }
          : {}),
        ...(dto.otpIpRateLimitPer15m !== undefined
          ? { otpIpRateLimitPer15m: dto.otpIpRateLimitPer15m }
          : {}),
        ...(dto.otpAccountRateLimitPer15m !== undefined
          ? { otpAccountRateLimitPer15m: dto.otpAccountRateLimitPer15m }
          : {}),
        ...(dto.fallbackToSms !== undefined
          ? { fallbackToSms: dto.fallbackToSms }
          : {}),
        updatedByStaffId: staffId,
      },
    });

    await this.securityAudit.logEvent({
      action: 'WHATSAPP_OTP_SETTINGS_UPDATED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'WhatsAppConnection',
      targetId: WHATSAPP_DEFAULT_CONNECTION_ID,
      ipAddress,
      userAgent,
      metadata: {
        before: {
          providerType: before.providerType,
          otpEnabled: before.otpEnabled,
          otpExpirySeconds: before.otpExpirySeconds,
          otpResendCooldownSeconds: before.otpResendCooldownSeconds,
          otpMaxAttempts: before.otpMaxAttempts,
          fallbackToSms: before.fallbackToSms,
        },
        after: dto,
      },
    });

    return this.getOtpSettings();
  }

  /**
   * Queues an OTP message via BullMQ without ever persisting or logging the plaintext OTP.
   */
  async dispatchOtpMessage(params: {
    otpId: string;
    normalizedPhone: string;
    code: string;
    expirySeconds: number;
    userId?: string;
  }): Promise<{
    dispatched: boolean;
    providerType: WhatsAppProviderType;
    messageLogId?: string;
    reason?: string;
  }> {
    const settings = await this.getOtpSettings();

    if (!settings.otpEnabled) {
      return {
        dispatched: false,
        providerType: settings.providerType,
        reason: 'WHATSAPP_OTP_DISABLED',
      };
    }

    if (!settings.isConnected) {
      return {
        dispatched: false,
        providerType: settings.providerType,
        reason: 'WHATSAPP_NOT_CONNECTED',
      };
    }

    const template = await this.templateService.getOtpTemplate();
    const expiryMinutes = Math.max(1, Math.round(params.expirySeconds / 60));
    const renderedBody = template
      ? this.templateService.renderBody(template.body, {
          code: params.code,
          expiry_minutes: String(expiryMinutes),
        })
      : `رمز التحقق الخاص بك في Deal One هو ${params.code}. صالح لمدة ${expiryMinutes} دقائق.`;

    const idempotencyKey = `otp:${params.otpId}`;

    // Store strictly redacted preview in DB (never plaintext OTP!)
    const log = await this.prisma.whatsAppMessageLog.upsert({
      where: { idempotencyKey },
      update: {},
      create: {
        idempotencyKey,
        recipientPhone: params.normalizedPhone,
        userId: params.userId ?? null,
        messageType: 'OTP',
        templateId: template?.id ?? null,
        bodyPreview: WHATSAPP_OTP_REDACTED_PREVIEW,
        providerType: settings.providerType,
        status: 'QUEUED',
      },
    });

    await this.queueProcessor.enqueueMessage({
      messageLogId: log.id,
      idempotencyKey,
      recipientPhone: params.normalizedPhone,
      body: renderedBody,
      messageType: 'OTP',
      templateName: template?.providerTemplateName || undefined,
      templateLanguage: template?.language || 'ar',
      isOtp: true,
      otpCode: params.code,
      otpId: params.otpId,
    });

    this.logger.log(
      `Queued WhatsApp OTP delivery (log=${log.id}, provider=${settings.providerType})`,
    );

    return {
      dispatched: true,
      providerType: settings.providerType,
      messageLogId: log.id,
    };
  }

  private clamp(val: number, min: number, max: number): number {
    return Math.min(max, Math.max(min, val));
  }
}
