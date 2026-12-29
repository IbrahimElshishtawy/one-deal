import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  EngineeringBudgetCategory,
  EngineeringChangeOrderType,
  EngineeringFileCategory,
  EngineeringFileVisibility,
} from '@prisma/client';
import { Type } from 'class-transformer';
import {
  IsEnum,
  IsIn,
  IsInt,
  IsNotEmpty,
  IsNumber,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
} from 'class-validator';

export class CreateBudgetItemDto {
  @ApiProperty({ maxLength: 200 })
  @IsString()
  @IsNotEmpty()
  @MaxLength(200)
  title!: string;

  @ApiProperty({ enum: EngineeringBudgetCategory, default: EngineeringBudgetCategory.OTHER })
  @IsEnum(EngineeringBudgetCategory)
  category: EngineeringBudgetCategory = EngineeringBudgetCategory.OTHER;

  @ApiProperty({ minimum: 0 })
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  quotedAmount!: number;

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID('4')
  milestoneId?: string;

  @ApiPropertyOptional({ maxLength: 1000 })
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  notes?: string;
}

export class CreateChangeOrderDto {
  @ApiProperty({ maxLength: 200 })
  @IsString()
  @IsNotEmpty()
  @MaxLength(200)
  title!: string;

  @ApiProperty({ maxLength: 1500 })
  @IsString()
  @IsNotEmpty()
  @MaxLength(1500)
  reason!: string;

  @ApiProperty({ enum: EngineeringChangeOrderType, default: EngineeringChangeOrderType.ADDITIONAL_COST })
  @IsEnum(EngineeringChangeOrderType)
  type: EngineeringChangeOrderType = EngineeringChangeOrderType.ADDITIONAL_COST;

  @ApiProperty({ minimum: 0.01 })
  @Type(() => Number)
  @IsNumber()
  @Min(0.01)
  amount!: number;

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID('4')
  transactionId?: string;

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID('4')
  milestoneId?: string;
}

export class DecideChangeOrderDto {
  @ApiProperty({ enum: ['APPROVE', 'REJECT'] })
  @IsIn(['APPROVE', 'REJECT'])
  decision!: 'APPROVE' | 'REJECT';

  @ApiPropertyOptional({ maxLength: 1500 })
  @IsOptional()
  @IsString()
  @MaxLength(1500)
  reason?: string;

  @ApiPropertyOptional({ minimum: 1 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  expectedVersion?: number;
}

export class CreateProjectFileDto {
  @ApiProperty({ maxLength: 200 })
  @IsString()
  @IsNotEmpty()
  @MaxLength(200)
  title!: string;

  @ApiProperty({ enum: EngineeringFileCategory, default: EngineeringFileCategory.OTHER })
  @IsEnum(EngineeringFileCategory)
  category: EngineeringFileCategory = EngineeringFileCategory.OTHER;

  @ApiProperty({ enum: EngineeringFileVisibility, default: EngineeringFileVisibility.PROJECT_MEMBERS })
  @IsEnum(EngineeringFileVisibility)
  visibility: EngineeringFileVisibility = EngineeringFileVisibility.PROJECT_MEMBERS;

  @ApiProperty({ maxLength: 500 })
  @IsString()
  @IsNotEmpty()
  @MaxLength(500)
  storageKey!: string;

  @ApiProperty({ maxLength: 120 })
  @IsString()
  @IsNotEmpty()
  @MaxLength(120)
  mimeType!: string;

  @ApiProperty({ minimum: 1, maximum: 52428800 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(52428800) // 50 MB max
  sizeBytes!: number;

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID('4')
  milestoneId?: string;

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID('4')
  transactionId?: string;

  @ApiPropertyOptional({ maxLength: 500 })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  changeNote?: string;
}

export class AddFileVersionDto {
  @ApiProperty({ maxLength: 500 })
  @IsString()
  @IsNotEmpty()
  @MaxLength(500)
  storageKey!: string;

  @ApiProperty({ maxLength: 120 })
  @IsString()
  @IsNotEmpty()
  @MaxLength(120)
  mimeType!: string;

  @ApiProperty({ minimum: 1, maximum: 52428800 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(52428800)
  sizeBytes!: number;

  @ApiPropertyOptional({ maxLength: 500 })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  changeNote?: string;
}

export class UpdateFileVisibilityDto {
  @ApiProperty({ enum: EngineeringFileVisibility })
  @IsEnum(EngineeringFileVisibility)
  visibility!: EngineeringFileVisibility;
}

export class ListProjectFilesQueryDto {
  @ApiPropertyOptional({ enum: EngineeringFileCategory })
  @IsOptional()
  @IsEnum(EngineeringFileCategory)
  category?: EngineeringFileCategory;

  @ApiPropertyOptional({ maxLength: 100 })
  @IsOptional()
  @IsString()
  @MaxLength(100)
  search?: string;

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
