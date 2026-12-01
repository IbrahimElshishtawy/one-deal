import {
  IsArray,
  IsBoolean,
  IsDateString,
  IsEnum,
  IsInt,
  IsObject,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import { AdPlacementMode, PromotionalAdStatus } from '@prisma/client';

export class UpsertAdPlacementDto {
  @IsString()
  @MaxLength(80)
  slotKey!: string;

  @IsString()
  @MaxLength(150)
  nameAr!: string;

  @IsString()
  @MaxLength(150)
  nameEn!: string;

  @IsString()
  @MaxLength(80)
  screenKey!: string;

  @IsOptional()
  @IsBoolean()
  isActive?: boolean;

  @IsOptional()
  @IsEnum(AdPlacementMode)
  mode?: AdPlacementMode;

  @IsOptional()
  @IsBoolean()
  allowOrganic?: boolean;

  @IsOptional()
  @IsBoolean()
  allowPromoted?: boolean;

  @IsOptional()
  @IsBoolean()
  prioritizeFeatured?: boolean;

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  allowedCategories?: string[];

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(50)
  maxItems?: number;

  @IsOptional()
  @IsInt()
  sortOrder?: number;

  @IsOptional()
  @IsString()
  sortMethod?: string;

  @IsOptional()
  @IsString()
  targetAudience?: string;

  @IsOptional()
  @IsDateString()
  startsAt?: string | null;

  @IsOptional()
  @IsDateString()
  endsAt?: string | null;

  @IsOptional()
  @IsInt()
  @Min(1)
  maxImpressions?: number | null;

  @IsOptional()
  @IsInt()
  @Min(1)
  frequencyCapPerUser?: number | null;

  @IsOptional()
  @IsObject()
  targetingRules?: Record<string, unknown>;
}

export class CreatePromotionalAdDto {
  @IsString()
  placementId!: string;

  @IsString()
  @MaxLength(200)
  titleAr!: string;

  @IsString()
  @MaxLength(200)
  titleEn!: string;

  @IsOptional()
  @IsString()
  @MaxLength(400)
  subtitleAr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(400)
  subtitleEn?: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  imageUrl?: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  actionUrl?: string;

  @IsOptional()
  @IsString()
  targetSectionSlug?: string;

  @IsOptional()
  @IsString()
  targetAudience?: string;

  @IsOptional()
  @IsInt()
  priority?: number;

  @IsOptional()
  @IsEnum(PromotionalAdStatus)
  status?: PromotionalAdStatus;

  @IsOptional()
  @IsDateString()
  startsAt?: string | null;

  @IsOptional()
  @IsDateString()
  endsAt?: string | null;

  @IsOptional()
  @IsInt()
  @Min(1)
  maxImpressions?: number | null;
}

export class UpdateRankingRuleDto {
  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(500)
  pinnedWeight?: number;

  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(500)
  featuredWeight?: number;

  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(500)
  recencyWeight?: number;

  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(500)
  priorityWeight?: number;

  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(500)
  categoryAffinityWeight?: number;

  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(500)
  geoProximityWeight?: number;

  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(500)
  userActivityWeight?: number;

  @IsOptional()
  @IsString()
  reason?: string;
}

export class AdminListingBoostDto {
  @IsOptional()
  @IsBoolean()
  isPinned?: boolean;

  @IsOptional()
  @IsInt()
  @Min(-100)
  @Max(1000)
  priorityScore?: number;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(365)
  extendDays?: number;

  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(365)
  featureDays?: number;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  reason?: string;
}
