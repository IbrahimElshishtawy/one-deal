import { ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
} from 'class-validator';

export const INTELLIGENCE_TIMEFRAMES = ['7d', '30d', '90d'] as const;
export type IntelligenceTimeframe = (typeof INTELLIGENCE_TIMEFRAMES)[number];

export const PRODUCT_INTEL_SORT_VALUES = [
  'score',
  'views',
  'favorites',
  'contacts',
  'comparisons',
] as const;
export type ProductIntelSort = (typeof PRODUCT_INTEL_SORT_VALUES)[number];

export class IntelligenceBaseQueryDto {
  @ApiPropertyOptional({
    enum: INTELLIGENCE_TIMEFRAMES,
    default: '30d',
  })
  @IsOptional()
  @IsIn(INTELLIGENCE_TIMEFRAMES)
  timeframe?: IntelligenceTimeframe = '30d';
}

export class MarketOverviewQueryDto extends IntelligenceBaseQueryDto {
  @ApiPropertyOptional({ description: 'Optional root category slug filter' })
  @IsOptional()
  @IsString()
  @MaxLength(150)
  categorySlug?: string;

  @ApiPropertyOptional({
    description: 'Optional governorate name (Arabic or English) filter',
  })
  @IsOptional()
  @IsString()
  @MaxLength(120)
  governorate?: string;
}

export class ProductIntelligenceQueryDto extends IntelligenceBaseQueryDto {
  @ApiPropertyOptional({ description: 'Optional root category slug filter' })
  @IsOptional()
  @IsString()
  @MaxLength(150)
  categorySlug?: string;

  @ApiPropertyOptional({ description: 'Optional listing title search' })
  @IsOptional()
  @IsString()
  @MaxLength(120)
  search?: string;

  @ApiPropertyOptional({
    enum: PRODUCT_INTEL_SORT_VALUES,
    default: 'score',
  })
  @IsOptional()
  @IsIn(PRODUCT_INTEL_SORT_VALUES)
  sortBy?: ProductIntelSort = 'score';

  @ApiPropertyOptional({ default: 1, minimum: 1 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  page?: number = 1;

  @ApiPropertyOptional({ default: 20, minimum: 1, maximum: 50 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(50)
  limit?: number = 20;
}

export class AudienceInsightsQueryDto extends IntelligenceBaseQueryDto {
  @ApiPropertyOptional({ description: 'Optional root category slug filter' })
  @IsOptional()
  @IsString()
  @MaxLength(150)
  categorySlug?: string;
}
