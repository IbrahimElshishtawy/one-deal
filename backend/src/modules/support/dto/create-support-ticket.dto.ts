import {
  ArrayMaxSize,
  IsArray,
  IsIn,
  IsOptional,
  IsString,
  IsUUID,
  MaxLength,
  MinLength,
} from 'class-validator';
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

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID()
  relatedListingId?: string;

  @ApiPropertyOptional({ type: [String], maxItems: 5 })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(5)
  @IsString({ each: true })
  @MaxLength(500, { each: true })
  attachments?: string[];
}
