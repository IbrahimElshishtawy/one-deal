import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  ArrayMaxSize,
  IsArray,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  IsUUID,
  Matches,
  Max,
  MaxLength,
  Min,
  MinLength,
} from 'class-validator';
import { Type } from 'class-transformer';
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

  @ApiPropertyOptional({
    enum: [
      'DRAFT',
      'PENDING_REVIEW',
      'IN_REVIEW',
      'ESCALATED',
      'APPROVED',
      'REJECTED',
      'SUSPENDED',
    ],
  })
  @IsOptional()
  @IsIn([
    'DRAFT',
    'PENDING_REVIEW',
    'IN_REVIEW',
    'ESCALATED',
    'APPROVED',
    'REJECTED',
    'SUSPENDED',
  ])
  moderationStatus?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  cursor?: string;

  @ApiPropertyOptional({ default: 20, maximum: 50 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(50)
  limit?: number;
}
