import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsArray,
  IsBoolean,
  IsIn,
  IsInt,
  IsObject,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
  MinLength,
} from 'class-validator';
import { Type } from 'class-transformer';
import { WHATSAPP_OTP_LIMITS } from '../whatsapp.constants';

export class DisconnectWhatsAppDto {
  @ApiPropertyOptional({
    description: 'Also wipe encrypted session credentials from storage',
    default: true,
  })
  @IsOptional()
  @IsBoolean()
  clearSession?: boolean;
}

export class UpdateWhatsAppOtpSettingsDto {
  @ApiPropertyOptional({ enum: ['BAILEYS_QR', 'META_CLOUD'] })
  @IsOptional()
  @IsIn(['BAILEYS_QR', 'META_CLOUD'])
  providerType?: 'BAILEYS_QR' | 'META_CLOUD';

  @ApiPropertyOptional()
  @IsOptional()
  @IsBoolean()
  otpEnabled?: boolean;

  @ApiPropertyOptional({
    minimum: WHATSAPP_OTP_LIMITS.MIN_EXPIRY_SECONDS,
    maximum: WHATSAPP_OTP_LIMITS.MAX_EXPIRY_SECONDS,
  })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(WHATSAPP_OTP_LIMITS.MIN_EXPIRY_SECONDS)
  @Max(WHATSAPP_OTP_LIMITS.MAX_EXPIRY_SECONDS)
  otpExpirySeconds?: number;

  @ApiPropertyOptional({
    minimum: WHATSAPP_OTP_LIMITS.MIN_COOLDOWN_SECONDS,
    maximum: WHATSAPP_OTP_LIMITS.MAX_COOLDOWN_SECONDS,
  })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(WHATSAPP_OTP_LIMITS.MIN_COOLDOWN_SECONDS)
  @Max(WHATSAPP_OTP_LIMITS.MAX_COOLDOWN_SECONDS)
  otpResendCooldownSeconds?: number;

  @ApiPropertyOptional({
    minimum: WHATSAPP_OTP_LIMITS.MIN_MAX_ATTEMPTS,
    maximum: WHATSAPP_OTP_LIMITS.MAX_MAX_ATTEMPTS,
  })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(WHATSAPP_OTP_LIMITS.MIN_MAX_ATTEMPTS)
  @Max(WHATSAPP_OTP_LIMITS.MAX_MAX_ATTEMPTS)
  otpMaxAttempts?: number;

  @ApiPropertyOptional({ minimum: 1, maximum: 20 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(WHATSAPP_OTP_LIMITS.MIN_RATE_LIMIT)
  @Max(WHATSAPP_OTP_LIMITS.MAX_PHONE_RATE_LIMIT)
  otpPhoneRateLimitPer15m?: number;

  @ApiPropertyOptional({ minimum: 1, maximum: 100 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(WHATSAPP_OTP_LIMITS.MIN_RATE_LIMIT)
  @Max(WHATSAPP_OTP_LIMITS.MAX_IP_RATE_LIMIT)
  otpIpRateLimitPer15m?: number;

  @ApiPropertyOptional({ minimum: 1, maximum: 20 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(WHATSAPP_OTP_LIMITS.MIN_RATE_LIMIT)
  @Max(WHATSAPP_OTP_LIMITS.MAX_ACCOUNT_RATE_LIMIT)
  otpAccountRateLimitPer15m?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsBoolean()
  fallbackToSms?: boolean;
}

export class CreateWhatsAppTemplateDto {
  @ApiProperty()
  @IsString()
  @MinLength(2)
  @MaxLength(80)
  key!: string;

  @ApiProperty()
  @IsString()
  @MinLength(2)
  @MaxLength(160)
  name!: string;

  @ApiPropertyOptional({ enum: ['OTP', 'TRANSACTIONAL', 'MARKETING', 'SUPPORT'] })
  @IsOptional()
  @IsIn(['OTP', 'TRANSACTIONAL', 'MARKETING', 'SUPPORT'])
  category?: 'OTP' | 'TRANSACTIONAL' | 'MARKETING' | 'SUPPORT';

  @ApiPropertyOptional({ default: 'ar' })
  @IsOptional()
  @IsString()
  @MaxLength(15)
  language?: string;

  @ApiProperty()
  @IsString()
  @MinLength(2)
  @MaxLength(2000)
  body!: string;

  @ApiPropertyOptional({ type: [String] })
  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  variables?: string[];

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(120)
  providerTemplateName?: string;

  @ApiPropertyOptional({ default: true })
  @IsOptional()
  @IsBoolean()
  isActive?: boolean;
}

export class UpdateWhatsAppTemplateDto {
  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MinLength(2)
  @MaxLength(160)
  name?: string;

  @ApiPropertyOptional({ enum: ['OTP', 'TRANSACTIONAL', 'MARKETING', 'SUPPORT'] })
  @IsOptional()
  @IsIn(['OTP', 'TRANSACTIONAL', 'MARKETING', 'SUPPORT'])
  category?: 'OTP' | 'TRANSACTIONAL' | 'MARKETING' | 'SUPPORT';

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(15)
  language?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MinLength(2)
  @MaxLength(2000)
  body?: string;

  @ApiPropertyOptional({ type: [String] })
  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  variables?: string[];

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(120)
  providerTemplateName?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsBoolean()
  isActive?: boolean;
}

export class SendWhatsAppMessageDto {
  @ApiPropertyOptional({ description: 'Target customer user ID' })
  @IsOptional()
  @IsUUID()
  userId?: string;

  @ApiPropertyOptional({ description: 'Direct phone number (normalized to E.164)' })
  @IsOptional()
  @IsString()
  @MaxLength(25)
  phone?: string;

  @ApiPropertyOptional({ description: 'Template ID to render' })
  @IsOptional()
  @IsUUID()
  templateId?: string;

  @ApiPropertyOptional({ description: 'Free-text message body (if no templateId)' })
  @IsOptional()
  @IsString()
  @MaxLength(2000)
  message?: string;

  @ApiPropertyOptional({ description: 'Template variable substitutions' })
  @IsOptional()
  @IsObject()
  variables?: Record<string, string>;
}

export class PreviewWhatsAppCampaignDto {
  @ApiPropertyOptional({
    enum: ['all', 'verified_phone', 'sellers', 'buyers', 'selected_users'],
    default: 'verified_phone',
  })
  @IsOptional()
  @IsIn(['all', 'verified_phone', 'sellers', 'buyers', 'selected_users'])
  audienceType?: 'all' | 'verified_phone' | 'sellers' | 'buyers' | 'selected_users';

  @ApiPropertyOptional({ type: [String] })
  @IsOptional()
  @IsArray()
  @IsUUID('4', { each: true })
  userIds?: string[];

  @ApiPropertyOptional()
  @IsOptional()
  @IsUUID()
  templateId?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(2000)
  customMessage?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsObject()
  variables?: Record<string, string>;
}

export class CreateWhatsAppCampaignDto extends PreviewWhatsAppCampaignDto {
  @ApiProperty()
  @IsString()
  @MinLength(2)
  @MaxLength(180)
  name!: string;

  @ApiPropertyOptional({ default: false })
  @IsOptional()
  @IsBoolean()
  sendImmediately?: boolean;
}

export class ListWhatsAppMessagesQueryDto {
  @ApiPropertyOptional({ default: 1 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  page?: number;

  @ApiPropertyOptional({ default: 20 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(100)
  limit?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  status?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  messageType?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  search?: string;
}

export class SearchWhatsAppCustomersQueryDto {
  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  search?: string;

  @ApiPropertyOptional({ default: 25 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(100)
  limit?: number;
}
