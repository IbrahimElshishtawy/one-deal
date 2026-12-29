import {
  IsBoolean,
  IsEnum,
  IsIn,
  IsInt,
  IsISO8601,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
  MinLength,
} from 'class-validator';
import { UleActionType } from '@prisma/client';
import { ULE_SECTION_SLUGS } from '../constants/ule-sections.constant';

export const SUPPORTED_WORKFLOW_CODES = [
  'ORDER',
  'PURCHASE_REQUEST',
  'BOOKING',
  'LIVE_VIEWING',
  'REAL_ESTATE_WORKFLOW',
  'RFQ',
] as const;

export class ExecuteUleActionDto {
  @IsString()
  @MinLength(8)
  @MaxLength(120)
  idempotencyKey!: string;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(10000)
  quantity?: number;

  @IsOptional()
  @IsString()
  @MaxLength(1000)
  notes?: string;

  @IsOptional()
  @IsISO8601()
  preferredDate?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  selectedVariant?: string;
}

export class UpsertUleActionPolicyDto {
  @IsIn(ULE_SECTION_SLUGS)
  sectionSlug!: string;

  @IsEnum(UleActionType)
  actionType!: UleActionType;

  @IsBoolean()
  isEnabled!: boolean;

  @IsOptional()
  @IsIn(SUPPORTED_WORKFLOW_CODES)
  workflowCode?: string;

  @IsOptional()
  @IsBoolean()
  requiresAuth?: boolean;

  @IsOptional()
  @IsBoolean()
  requiresVerifiedUser?: boolean;

  @IsOptional()
  @IsBoolean()
  requiresStock?: boolean;

  @IsOptional()
  @IsInt()
  @Min(0)
  priority?: number;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  labelAr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  labelEn?: string;
}
