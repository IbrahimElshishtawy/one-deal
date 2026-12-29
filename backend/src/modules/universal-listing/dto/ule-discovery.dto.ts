import {
  IsIn,
  IsInt,
  IsNumber,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import { Type } from 'class-transformer';
import { ULE_SECTION_SLUGS } from '../constants/ule-sections.constant';

export const ULE_SEARCH_SORT_OPTIONS = [
  'relevance',
  'newest',
  'price_asc',
  'price_desc',
  'popular',
] as const;

export class UleSearchQueryDto {
  @IsOptional()
  @IsIn(ULE_SECTION_SLUGS)
  sectionSlug?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  q?: string;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  governorateName?: string;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  cityName?: string;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  minPrice?: number;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  maxPrice?: number;

  @IsOptional()
  @IsIn(ULE_SEARCH_SORT_OPTIONS)
  sortBy?: (typeof ULE_SEARCH_SORT_OPTIONS)[number] = 'relevance';

  /**
   * JSON-encoded dynamic attribute filters, validated against published
   * `UleAttributeDefinition` (isFilterable == true) for the target section.
   */
  @IsOptional()
  @IsString()
  @MaxLength(2000)
  attributesJson?: string;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(100)
  page?: number = 1;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(50)
  limit?: number = 20;
}

export class UleRecommendationsQueryDto {
  @IsOptional()
  @IsIn(ULE_SECTION_SLUGS)
  sectionSlug?: string;

  @IsOptional()
  @IsIn(['trending', 'new_arrivals', 'featured', 'recently_viewed', 'location_popular'])
  mode?: 'trending' | 'new_arrivals' | 'featured' | 'recently_viewed' | 'location_popular' =
    'trending';

  @IsOptional()
  @IsString()
  @MaxLength(80)
  governorateName?: string;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(30)
  limit?: number = 10;
}
