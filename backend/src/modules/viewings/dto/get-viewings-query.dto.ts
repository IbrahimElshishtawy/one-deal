import { ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsEnum,
  IsInt,
  IsNumber,
  IsOptional,
  IsString,
  IsUUID,
  Matches,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import {
  PropertyViewingStatus,
  PropertyViewingType,
  ViewingSortOption,
  ViewingTimeframeFilter,
} from '../viewings.enums';

export class GetViewingsQueryDto {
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

  @ApiPropertyOptional({ description: 'Search title, description, location, or property title' })
  @IsOptional()
  @IsString()
  @MaxLength(120)
  q?: string;

  @ApiPropertyOptional({ enum: ViewingTimeframeFilter, default: ViewingTimeframeFilter.ALL })
  @IsOptional()
  @IsEnum(ViewingTimeframeFilter)
  timeframe?: ViewingTimeframeFilter;

  @ApiPropertyOptional({ enum: PropertyViewingStatus })
  @IsOptional()
  @IsEnum(PropertyViewingStatus)
  status?: PropertyViewingStatus;

  @ApiPropertyOptional({ enum: PropertyViewingType })
  @IsOptional()
  @IsEnum(PropertyViewingType)
  viewingType?: PropertyViewingType;

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID()
  propertyId?: string;

  @ApiPropertyOptional({ description: 'Filter by governorate, city, district, or location text' })
  @IsOptional()
  @IsString()
  @MaxLength(100)
  area?: string;

  @ApiPropertyOptional({ description: 'Filter by real estate sub-category slug or listing kind' })
  @IsOptional()
  @IsString()
  @MaxLength(60)
  propertyType?: string;

  @ApiPropertyOptional({ minimum: 0 })
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  minPrice?: number;

  @ApiPropertyOptional({ minimum: 0 })
  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  maxPrice?: number;

  @ApiPropertyOptional({ example: '2026-12-08', description: 'YYYY-MM-DD' })
  @IsOptional()
  @IsString()
  @Matches(/^\d{4}-\d{2}-\d{2}$/, { message: 'dateFrom must be YYYY-MM-DD' })
  dateFrom?: string;

  @ApiPropertyOptional({ example: '2026-12-31', description: 'YYYY-MM-DD' })
  @IsOptional()
  @IsString()
  @Matches(/^\d{4}-\d{2}-\d{2}$/, { message: 'dateTo must be YYYY-MM-DD' })
  dateTo?: string;

  @ApiPropertyOptional({ enum: ViewingSortOption, default: ViewingSortOption.SOONEST })
  @IsOptional()
  @IsEnum(ViewingSortOption)
  sort?: ViewingSortOption = ViewingSortOption.SOONEST;
}
