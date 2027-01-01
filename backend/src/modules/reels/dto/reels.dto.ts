import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  ArrayMaxSize,
  IsArray,
  IsIn,
  IsInt,
  IsEnum,
  IsOptional,
  IsString,
  IsUUID,
  IsBooleanString,
  IsBoolean,
  Matches,
  Max,
  MaxLength,
  Min,
  MinLength,
} from 'class-validator';
import { Type } from 'class-transformer';
import { ReelModerationStatus } from '@prisma/client';
import {
  CANONICAL_REEL_SECTIONS,
  CanonicalReelSection,
} from '../reels.constants';

export class CreateUploadSessionDto {
  @ApiProperty({ enum: CANONICAL_REEL_SECTIONS, example: 'real-estate' })
  @IsIn(CANONICAL_REEL_SECTIONS)
  sectionSlug!: CanonicalReelSection;

  @ApiPropertyOptional({ example: 45, maximum: 180 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(5)
  @Max(180)
  maxDurationSeconds?: number;

  @ApiPropertyOptional({
    example: 52428800,
    description: 'Expected video size in bytes',
  })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(200 * 1024 * 1024)
  expectedSizeBytes?: number;
}

export class CreateReelDto {
  @ApiProperty({ format: 'uuid' })
  @IsUUID()
  assetId!: string;

  @ApiProperty({ enum: CANONICAL_REEL_SECTIONS, example: 'cars' })
  @IsIn(CANONICAL_REEL_SECTIONS)
  sectionSlug!: CanonicalReelSection;

  @ApiProperty({ example: '2024 BMW X5 M Sport Tour' })
  @IsString()
  @MinLength(3)
  @MaxLength(200)
  title!: string;

  @ApiPropertyOptional({
    example: 'Full walkthrough of exterior and interior condition',
  })
  @IsOptional()
  @IsString()
  @MaxLength(2000)
  caption?: string;

  @ApiPropertyOptional({ type: [String], maxItems: 10 })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(10)
  @IsString({ each: true })
  @MaxLength(40, { each: true })
  tags?: string[];

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID()
  categoryId?: string;

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID()
  linkedListingId?: string;

  @ApiPropertyOptional({ example: 'uploads/images/2026-12/user-id/cover.jpg' })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  @Matches(/^uploads\/[a-zA-Z0-9/_.-]+$/, {
    message: 'coverImageKey must be a valid storage key',
  })
  coverImageKey?: string;

  @ApiPropertyOptional({ enum: ['ar', 'en'], default: 'ar' })
  @IsOptional()
  @IsIn(['ar', 'en'])
  language?: 'ar' | 'en';
}

export class UpdateReelDto {
  @ApiPropertyOptional({ example: 'Updated title' })
  @IsOptional()
  @IsString()
  @MinLength(3)
  @MaxLength(200)
  title?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(2000)
  caption?: string;

  @ApiPropertyOptional({ type: [String], maxItems: 10 })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(10)
  @IsString({ each: true })
  @MaxLength(40, { each: true })
  tags?: string[];

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID()
  linkedListingId?: string | null;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(500)
  @Matches(/^uploads\/[a-zA-Z0-9/_.-]+$/, {
    message: 'coverImageKey must be a valid storage key',
  })
  coverImageKey?: string | null;
}

export class SellerReelsQueryDto {
  @ApiPropertyOptional({ enum: CANONICAL_REEL_SECTIONS })
  @IsOptional()
  @IsIn(CANONICAL_REEL_SECTIONS)
  sectionSlug?: CanonicalReelSection;

  @ApiPropertyOptional({ enum: ReelModerationStatus })
  @IsOptional()
  @IsEnum(ReelModerationStatus)
  moderationStatus?: ReelModerationStatus;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(256)
  cursor?: string;

  @ApiPropertyOptional({ default: 20, maximum: 50 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(50)
  limit?: number;
}

export class ReelsFeedQueryDto {
  @ApiPropertyOptional({ enum: CANONICAL_REEL_SECTIONS })
  @IsOptional()
  @IsIn(CANONICAL_REEL_SECTIONS)
  sectionSlug?: CanonicalReelSection;

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID()
  accountId?: string;

  @ApiPropertyOptional({ enum: ['true', 'false'] })
  @IsOptional()
  @IsBooleanString()
  following?: string;

  @ApiPropertyOptional({ maxLength: 256 })
  @IsOptional()
  @IsString()
  @MaxLength(256)
  cursor?: string;

  @ApiPropertyOptional({ default: 15, minimum: 1, maximum: 30 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(30)
  limit?: number;
}

export class SavedReelsQueryDto {
  @ApiPropertyOptional({ enum: CANONICAL_REEL_SECTIONS })
  @IsOptional()
  @IsIn(CANONICAL_REEL_SECTIONS)
  sectionSlug?: CanonicalReelSection;

  @ApiPropertyOptional({ maxLength: 256 })
  @IsOptional()
  @IsString()
  @MaxLength(256)
  cursor?: string;

  @ApiPropertyOptional({ default: 15, minimum: 1, maximum: 30 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(30)
  limit?: number;
}

export class RecordReelViewDto {
  @ApiPropertyOptional({ minimum: 0, maximum: 600000, default: 0 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(0)
  @Max(600_000)
  watchDurationMs?: number;

  @ApiPropertyOptional({ default: false })
  @IsOptional()
  @IsBoolean()
  completed?: boolean;
}

export class ReelCommentsQueryDto {
  @ApiPropertyOptional({ default: 1, minimum: 1 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(10_000)
  page?: number;

  @ApiPropertyOptional({ default: 20, minimum: 1, maximum: 50 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(50)
  limit?: number;
}

export class CreateReelCommentDto {
  @ApiProperty({ minLength: 1, maxLength: 1000 })
  @IsString()
  @MinLength(1)
  @MaxLength(1000)
  body!: string;

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID()
  parentCommentId?: string;
}

export class ModerateReelDto {
  @ApiProperty({ enum: ['APPROVE', 'REJECT', 'REMOVE', 'RESTORE'] })
  @IsIn(['APPROVE', 'REJECT', 'REMOVE', 'RESTORE'])
  action!: 'APPROVE' | 'REJECT' | 'REMOVE' | 'RESTORE';

  @ApiPropertyOptional({ maxLength: 2000 })
  @IsOptional()
  @IsString()
  @MaxLength(2000)
  reason?: string;
}

export class AdminReelsQueryDto {
  @ApiPropertyOptional({ default: 1, minimum: 1, maximum: 1000000 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(1_000_000)
  page?: number;

  @ApiPropertyOptional({ default: 20, minimum: 1, maximum: 50 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(50)
  limit?: number;

  @ApiPropertyOptional({ enum: ReelModerationStatus })
  @IsOptional()
  @IsEnum(ReelModerationStatus)
  moderationStatus?: ReelModerationStatus;

  @ApiPropertyOptional({ enum: CANONICAL_REEL_SECTIONS })
  @IsOptional()
  @IsIn(CANONICAL_REEL_SECTIONS)
  sectionSlug?: CanonicalReelSection;

  @ApiPropertyOptional({ maxLength: 200 })
  @IsOptional()
  @IsString()
  @MaxLength(200)
  search?: string;
}
