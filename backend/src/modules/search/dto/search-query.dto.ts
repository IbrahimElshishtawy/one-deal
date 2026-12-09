import {
  IsString,
  MaxLength,
  IsOptional,
  IsUUID,
  IsInt,
  IsNumber,
  IsEnum,
  Min,
  Max,
  IsBoolean,
} from 'class-validator';
import { Type } from 'class-transformer';
import { ApiPropertyOptional } from '@nestjs/swagger';
import { ListingCondition } from '../../../core/enums/domain.enums';

export class SearchQueryDto {
  @ApiPropertyOptional({
    example: 'تويوتا كورولا',
    description: 'Arabic or English search term',
  })
  @IsOptional()
  @IsString()
  @MaxLength(100, { message: 'Search term cannot exceed 100 characters' })
  q?: string;

  @ApiPropertyOptional({
    example: 'تويوتا كورولا',
    description: 'Search term query alias',
  })
  @IsOptional()
  @IsString()
  @MaxLength(100, { message: 'Search term cannot exceed 100 characters' })
  query?: string;

  @ApiPropertyOptional({
    description: 'Category slug (e.g. real-estate, cars)',
  })
  @IsOptional()
  @IsString()
  categorySlug?: string;

  @ApiPropertyOptional({ description: 'Category slug snake_case alias' })
  @IsOptional()
  @IsString()
  category_slug?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsUUID()
  categoryId?: string;

  @ApiPropertyOptional({ description: 'Subcategory UUID' })
  @IsOptional()
  @IsUUID()
  subcategoryId?: string;

  @ApiPropertyOptional({ description: 'Subcategory slug' })
  @IsOptional()
  @IsString()
  subcategorySlug?: string;

  @ApiPropertyOptional({
    enum: [
      'recommended',
      'newest',
      'latest',
      'oldest',
      'price_asc',
      'price_desc',
      'most_viewed',
      'most_favorited',
      'recently_updated',
      'featured',
      'featured_first',
      'nearest',
      'price_per_sqm_asc',
      'year_desc',
      'mileage_asc',
      'experience_desc',
    ],
    default: 'newest',
  })
  @IsOptional()
  @IsString()
  sort?: string;

  @ApiPropertyOptional({ description: 'Sort alias snake_case' })
  @IsOptional()
  @IsString()
  sort_by?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  governorateId?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  cityId?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  minPrice?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  maxPrice?: number;

  @ApiPropertyOptional({ enum: ListingCondition })
  @IsOptional()
  @IsEnum(ListingCondition)
  condition?: ListingCondition;

  @ApiPropertyOptional({
    enum: ['sale', 'rent', 'buy', 'service', 'product'],
    description: 'Listing kind (sale, rent, service, product)',
  })
  @IsOptional()
  @IsString()
  listingKind?: string;

  @ApiPropertyOptional({
    description: 'Return only featured/promoted listings',
  })
  @IsOptional()
  @Type(() => Boolean)
  @IsBoolean()
  featured?: boolean;

  @ApiPropertyOptional({ description: 'Clothing or product size' })
  @IsOptional()
  @IsString()
  size?: string;

  @ApiPropertyOptional({ description: 'Product or vehicle color' })
  @IsOptional()
  @IsString()
  color?: string;

  // Geographic spatial filtering
  @ApiPropertyOptional({ description: 'User latitude coordinate (-90 to 90)' })
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(-90)
  @Max(90)
  lat?: number;

  @ApiPropertyOptional({ description: 'Latitude alias' })
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(-90)
  @Max(90)
  latitude?: number;

  @ApiPropertyOptional({
    description: 'User longitude coordinate (-180 to 180)',
  })
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(-180)
  @Max(180)
  lng?: number;

  @ApiPropertyOptional({ description: 'Longitude alias' })
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(-180)
  @Max(180)
  longitude?: number;

  @ApiPropertyOptional({
    description: 'Spatial search radius in kilometers (default: 25km)',
  })
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0.5)
  @Max(500)
  radiusKm?: number;

  @ApiPropertyOptional({ description: 'Radius in km snake_case alias' })
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0.5)
  @Max(500)
  radius_km?: number;

  // Dynamic Category Attribute Filters
  @ApiPropertyOptional({ description: 'Number of bedrooms/rooms' })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(0)
  rooms?: number;

  @ApiPropertyOptional({ description: 'Number of bathrooms' })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(0)
  baths?: number;

  @ApiPropertyOptional({ description: 'Property finishing type' })
  @IsOptional()
  @IsString()
  finishing?: string;

  @ApiPropertyOptional({ description: 'Furnished property flag' })
  @IsOptional()
  @Type(() => Boolean)
  @IsBoolean()
  furnished?: boolean;

  @ApiPropertyOptional({ description: 'Automotive brand/make' })
  @IsOptional()
  @IsString()
  brand?: string;

  @ApiPropertyOptional({ description: 'Make alias' })
  @IsOptional()
  @IsString()
  make?: string;

  @ApiPropertyOptional({ description: 'Automotive model' })
  @IsOptional()
  @IsString()
  model?: string;

  @ApiPropertyOptional({ description: 'Manufacturing year' })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  year?: number;

  @ApiPropertyOptional({ description: 'Vehicle transmission type' })
  @IsOptional()
  @IsString()
  transmission?: string;

  @ApiPropertyOptional({ description: 'Vehicle fuel type' })
  @IsOptional()
  @IsString()
  fuelType?: string;

  @ApiPropertyOptional({ description: 'Fuel type snake_case alias' })
  @IsOptional()
  @IsString()
  fuel_type?: string;

  @ApiPropertyOptional({ description: 'Unit type (e.g. commercial, office)' })
  @IsOptional()
  @IsString()
  unitType?: string;

  @ApiPropertyOptional({ description: 'Unit type snake_case alias' })
  @IsOptional()
  @IsString()
  unit_type?: string;

  @ApiPropertyOptional({
    description: 'JSON-encoded dynamic category attributes string',
  })
  @IsOptional()
  @IsString()
  attributes?: string;

  @ApiPropertyOptional({
    description:
      'JSON-encoded advanced filter clauses or AND/OR filter group (validated against category definitions)',
  })
  @IsOptional()
  @IsString()
  filters?: string;

  @ApiPropertyOptional({ description: 'Exact price filter' })
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  exactPrice?: number;

  @ApiPropertyOptional({ description: 'Negotiable price only' })
  @IsOptional()
  @Type(() => Boolean)
  @IsBoolean()
  negotiable?: boolean;

  @ApiPropertyOptional({ description: 'Free items only (price = 0)' })
  @IsOptional()
  @Type(() => Boolean)
  @IsBoolean()
  freeOnly?: boolean;

  @ApiPropertyOptional({ description: 'Currency code (e.g. EGP, SAR, AED, USD)' })
  @IsOptional()
  @IsString()
  @MaxLength(5)
  currency?: string;

  @ApiPropertyOptional({ description: 'Country name or code' })
  @IsOptional()
  @IsString()
  @MaxLength(80)
  country?: string;

  @ApiPropertyOptional({ description: 'Area UUID' })
  @IsOptional()
  @IsUUID()
  areaId?: string;

  @ApiPropertyOptional({ description: 'District or neighborhood name' })
  @IsOptional()
  @IsString()
  @MaxLength(120)
  district?: string;

  @ApiPropertyOptional({ description: 'Availability status filter (defaults to available)' })
  @IsOptional()
  @IsString()
  availabilityStatus?: string;

  @ApiPropertyOptional({ description: 'Verified sellers only' })
  @IsOptional()
  @Type(() => Boolean)
  @IsBoolean()
  verifiedSeller?: boolean;

  @ApiPropertyOptional({ description: 'Seller type (INDIVIDUAL, BUSINESS, SERVICE_PROVIDER)' })
  @IsOptional()
  @IsString()
  sellerType?: string;

  @ApiPropertyOptional({ description: 'Listings with at least one image' })
  @IsOptional()
  @Type(() => Boolean)
  @IsBoolean()
  hasImages?: boolean;

  @ApiPropertyOptional({ description: 'Listings with at least one video' })
  @IsOptional()
  @Type(() => Boolean)
  @IsBoolean()
  hasVideo?: boolean;

  @ApiPropertyOptional({ description: 'ISO date string: published on or after' })
  @IsOptional()
  @IsString()
  publishedAfter?: string;

  @ApiPropertyOptional({ description: 'ISO date string: updated on or after' })
  @IsOptional()
  @IsString()
  updatedAfter?: string;

  @ApiPropertyOptional({ description: 'Pricing unit for unit-aware price comparison (e.g. ton, meter, box)' })
  @IsOptional()
  @IsString()
  unitOfMeasure?: string;

  @ApiPropertyOptional({ description: 'Include facet counts in response' })
  @IsOptional()
  @Type(() => Boolean)
  @IsBoolean()
  includeFacets?: boolean;

  @ApiPropertyOptional({ description: 'Include published filter definitions in response' })
  @IsOptional()
  @Type(() => Boolean)
  @IsBoolean()
  includeFilterConfig?: boolean;

  @ApiPropertyOptional({ description: 'Filter synthetic demo listings' })
  @IsOptional()
  @Type(() => Boolean)
  @IsBoolean()
  isDemo?: boolean;

  @ApiPropertyOptional({ default: 1 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  page: number = 1;

  @ApiPropertyOptional({ default: 20 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(50)
  limit: number = 20;
}
