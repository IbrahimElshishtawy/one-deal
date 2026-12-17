import { ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsBoolean,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import { Transform, Type } from 'class-transformer';

export const FAVORITE_INTEREST_FILTER_VALUES = [
  'INTERESTED',
  'REVIEWING',
  'CONTACTED',
  'SHORTLISTED',
  'PURCHASED',
  'NOT_INTERESTED',
  'UNCLASSIFIED',
] as const;

export type FavoriteInterestFilter =
  (typeof FAVORITE_INTEREST_FILTER_VALUES)[number];

export const FAVORITE_SORT_VALUES = [
  'newest',
  'price_asc',
  'price_desc',
  'status_priority',
  'recently_updated',
] as const;

export type FavoriteSortOption = (typeof FAVORITE_SORT_VALUES)[number];

export class GetFavoritesQueryDto {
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
    description: 'Filter by category or root category UUID',
  })
  @IsOptional()
  @IsUUID()
  categoryId?: string;

  @ApiPropertyOptional({
    description: 'Filter by category or root category slug (e.g. real-estate)',
  })
  @IsOptional()
  @IsString()
  @MaxLength(150)
  categorySlug?: string;

  @ApiPropertyOptional({
    description: 'Search within favorited listing title or description',
  })
  @IsOptional()
  @IsString()
  @MaxLength(120)
  search?: string;

  @ApiPropertyOptional({
    description: 'Include unavailable/sold/reserved listings in results',
    default: false,
  })
  @IsOptional()
  @Transform(({ value }) => value === 'true' || value === true)
  @IsBoolean()
  includeUnavailable?: boolean = false;

  @ApiPropertyOptional({
    description:
      'Filter by buyer interest status or UNCLASSIFIED (interest_status IS NULL)',
    enum: FAVORITE_INTEREST_FILTER_VALUES,
  })
  @IsOptional()
  @IsIn(FAVORITE_INTEREST_FILTER_VALUES)
  interestStatus?: FavoriteInterestFilter;

  @ApiPropertyOptional({
    description: 'Filter favorites belonging to a buyer-owned collection UUID',
  })
  @IsOptional()
  @IsUUID()
  collectionId?: string;

  @ApiPropertyOptional({
    description: 'Sort order for saved listings',
    enum: FAVORITE_SORT_VALUES,
    default: 'newest',
  })
  @IsOptional()
  @IsIn(FAVORITE_SORT_VALUES)
  sortBy?: FavoriteSortOption = 'newest';
}
