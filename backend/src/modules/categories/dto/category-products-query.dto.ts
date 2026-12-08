import { ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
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

export class CategoryProductsQueryDto {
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

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(120)
  q?: string;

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

  @ApiPropertyOptional({ description: 'Condition filter (NEW, USED, or localized)' })
  @IsOptional()
  @IsString()
  @MaxLength(40)
  condition?: string;

  @ApiPropertyOptional({ description: 'JSON-encoded dynamic attribute filters' })
  @IsOptional()
  @IsString()
  @MaxLength(2000)
  attributes?: string;

  @ApiPropertyOptional({
    enum: ['newest', 'price_asc', 'price_desc', 'popular', 'featured'],
    default: 'newest',
  })
  @IsOptional()
  @IsIn(['newest', 'price_asc', 'price_desc', 'popular', 'featured'])
  sort?: 'newest' | 'price_asc' | 'price_desc' | 'popular' | 'featured' = 'newest';

  @ApiPropertyOptional({ description: 'Optional ISO country code filter (e.g. EG, SA)' })
  @IsOptional()
  @IsString()
  @MaxLength(5)
  countryCode?: string;
}
