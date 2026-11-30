import {
  ArrayMaxSize,
  IsArray,
  IsIn,
  IsOptional,
  IsString,
  IsUUID,
  MaxLength,
  MinLength,
  ValidateNested,
} from 'class-validator';
import { Type } from 'class-transformer';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export const SUPPORT_TICKET_CATEGORIES = [
  'general',
  'complaint',
  'technical',
  'listing',
  'account',
  'verification',
] as const;

export type SupportTicketCategory = (typeof SUPPORT_TICKET_CATEGORIES)[number];

export class SupportDeviceInfoDto {
  @ApiPropertyOptional({ example: '1.0.0' })
  @IsOptional()
  @IsString()
  @MaxLength(40)
  appVersion?: string;

  @ApiPropertyOptional({ example: '1' })
  @IsOptional()
  @IsString()
  @MaxLength(40)
  buildNumber?: string;

  @ApiPropertyOptional({ example: 'android' })
  @IsOptional()
  @IsString()
  @MaxLength(40)
  os?: string;

  @ApiPropertyOptional({ example: '14' })
  @IsOptional()
  @IsString()
  @MaxLength(60)
  osVersion?: string;

  @ApiPropertyOptional({ example: 'Pixel 8' })
  @IsOptional()
  @IsString()
  @MaxLength(120)
  deviceModel?: string;

  @ApiPropertyOptional({ example: 'ar' })
  @IsOptional()
  @IsString()
  @MaxLength(20)
  locale?: string;

  @ApiPropertyOptional({ example: '2026-11-30T20:00:00.000Z' })
  @IsOptional()
  @IsString()
  @MaxLength(60)
  timestamp?: string;
}

export class CreateSupportTicketDto {
  @ApiProperty({ example: 'مشكلة في تحديث الإعلان', minLength: 4, maxLength: 200 })
  @IsString()
  @MinLength(4)
  @MaxLength(200)
  subject!: string;

  @ApiProperty({
    example: 'عند محاولة حفظ تعديلات الإعلان يظهر خطأ في الاتصال.',
    minLength: 10,
    maxLength: 3000,
  })
  @IsString()
  @MinLength(10)
  @MaxLength(3000)
  description!: string;

  @ApiProperty({ enum: SUPPORT_TICKET_CATEGORIES, default: 'general' })
  @IsIn(SUPPORT_TICKET_CATEGORIES)
  category!: SupportTicketCategory;

  @ApiPropertyOptional({ example: 'misleading_listing', maxLength: 50 })
  @IsOptional()
  @IsString()
  @MaxLength(50)
  subCategory?: string;

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID()
  relatedListingId?: string;

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID()
  relatedUserId?: string;

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID()
  relatedConversationId?: string;

  @ApiPropertyOptional({ maxLength: 2000 })
  @IsOptional()
  @IsString()
  @MaxLength(2000)
  stepsToReproduce?: string;

  @ApiPropertyOptional({ maxLength: 1000 })
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  expectedBehavior?: string;

  @ApiPropertyOptional({ maxLength: 1000 })
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  actualBehavior?: string;

  @ApiPropertyOptional({ type: SupportDeviceInfoDto })
  @IsOptional()
  @ValidateNested()
  @Type(() => SupportDeviceInfoDto)
  deviceInfo?: SupportDeviceInfoDto;

  @ApiPropertyOptional({ type: [String], maxItems: 5 })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(5)
  @IsString({ each: true })
  @MaxLength(500, { each: true })
  attachments?: string[];
}
