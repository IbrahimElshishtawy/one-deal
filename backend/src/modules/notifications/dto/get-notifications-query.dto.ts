import { ApiPropertyOptional } from '@nestjs/swagger';
import { Transform, Type } from 'class-transformer';
import {
  IsBoolean,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
} from 'class-validator';

export const NOTIFICATION_CATEGORIES = [
  'TRANSACTIONAL',
  'SECURITY',
  'CHAT',
  'LISTING',
  'SUPPORT',
  'SYSTEM',
  'MARKETING',
] as const;

export class GetNotificationsQueryDto {
  @ApiPropertyOptional({ default: 1, minimum: 1 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  page?: number = 1;

  @ApiPropertyOptional({ default: 20, minimum: 1, maximum: 100 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(100)
  limit?: number = 20;

  @ApiPropertyOptional({
    description: 'Opaque keyset cursor returned by previous response (nextCursor)',
  })
  @IsOptional()
  @IsString()
  @MaxLength(200)
  cursor?: string;

  @ApiPropertyOptional({
    description: 'Filter by read state: true returns only unread notifications',
  })
  @IsOptional()
  @Transform(({ obj, key }) => {
    const raw = obj?.[key];
    if (raw === undefined || raw === null || raw === '') return undefined;
    if (typeof raw === 'boolean') return raw;
    if (raw === 'true' || raw === '1') return true;
    if (raw === 'false' || raw === '0') return false;
    return raw;
  })
  @IsBoolean()
  unread?: boolean;

  @ApiPropertyOptional({
    enum: NOTIFICATION_CATEGORIES,
    description: 'Filter by notification category',
  })
  @IsOptional()
  @IsIn(NOTIFICATION_CATEGORIES)
  category?: (typeof NOTIFICATION_CATEGORIES)[number];

  @ApiPropertyOptional({
    description: 'Filter by marketplace section slug (e.g. cars, real-estate)',
  })
  @IsOptional()
  @IsString()
  @MaxLength(40)
  sectionSlug?: string;
}
