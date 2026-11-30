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

export class BusinessListingsQueryDto {
  @IsOptional()
  @IsString()
  @MaxLength(60)
  sectionSlug?: string;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  activityId?: string;

  @IsOptional()
  @IsIn(['all', 'active', 'pending', 'rejected', 'draft', 'expired', 'archived'])
  status?: string = 'all';

  @IsOptional()
  @IsString()
  @MaxLength(120)
  search?: string;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  page?: number = 1;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(50)
  limit?: number = 15;
}

export class BusinessInquiriesQueryDto {
  @IsOptional()
  @IsString()
  @MaxLength(60)
  sectionSlug?: string;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  activityId?: string;

  @IsOptional()
  @IsIn(['all', 'new', 'pending', 'responded', 'closed'])
  status?: string = 'all';

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  page?: number = 1;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(50)
  limit?: number = 15;
}

export class BusinessConversationsQueryDto {
  @IsOptional()
  @IsString()
  @MaxLength(60)
  sectionSlug?: string;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(30)
  limit?: number = 10;
}

export class BusinessAnalyticsQueryDto {
  @IsOptional()
  @IsIn(['7d', '30d', '90d', 'all'])
  dateRange?: '7d' | '30d' | '90d' | 'all' = '30d';

  @IsOptional()
  @IsString()
  @MaxLength(60)
  sectionSlug?: string;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  activityId?: string;
}
