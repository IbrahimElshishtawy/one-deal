import {
  IsArray,
  IsBoolean,
  IsEnum,
  IsIn,
  IsInt,
  IsObject,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
  Matches,
} from 'class-validator';
import { Type } from 'class-transformer';
import { UleAttributeDataType } from '@prisma/client';
import {
  ULE_ALLOWED_SECTION_SCOPES,
  ULE_SECTION_SLUGS,
} from '../constants/ule-sections.constant';

export class CreateUleListingTypeDto {
  @IsIn(ULE_SECTION_SLUGS)
  sectionSlug!: string;

  @IsString()
  @MaxLength(80)
  @Matches(/^[a-z0-9_-]+$/)
  code!: string;

  @IsString()
  @MaxLength(150)
  nameAr!: string;

  @IsString()
  @MaxLength(150)
  nameEn!: string;

  @IsOptional()
  @IsString()
  descriptionAr?: string;

  @IsOptional()
  @IsString()
  descriptionEn?: string;

  @IsOptional()
  @IsIn(['sale', 'rent', 'buy', 'service', 'product'])
  defaultListingKind?: string;

  @IsOptional()
  @IsInt()
  @Min(0)
  sortOrder?: number;

  @IsOptional()
  @IsBoolean()
  isActive?: boolean;
}

export class CreateUleAttributeGroupDto {
  @IsIn(ULE_ALLOWED_SECTION_SCOPES)
  sectionSlug!: string;

  @IsString()
  @MaxLength(80)
  @Matches(/^[a-z0-9_-]+$/)
  code!: string;

  @IsString()
  @MaxLength(150)
  nameAr!: string;

  @IsString()
  @MaxLength(150)
  nameEn!: string;

  @IsOptional()
  @IsString()
  descriptionAr?: string;

  @IsOptional()
  @IsString()
  descriptionEn?: string;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  icon?: string;

  @IsOptional()
  @IsInt()
  @Min(0)
  sortOrder?: number;

  @IsOptional()
  @IsBoolean()
  isActive?: boolean;
}

export class CreateUleAttributeDefinitionDto {
  @IsIn(ULE_ALLOWED_SECTION_SCOPES)
  sectionSlug!: string;

  @IsOptional()
  @IsUUID()
  groupId?: string;

  @IsOptional()
  @IsUUID()
  listingTypeId?: string;

  @IsOptional()
  @IsUUID()
  categoryId?: string;

  @IsString()
  @MaxLength(100)
  @Matches(/^[a-z][a-z0-9_]*$/)
  key!: string;

  @IsString()
  @MaxLength(150)
  labelAr!: string;

  @IsString()
  @MaxLength(150)
  labelEn!: string;

  @IsOptional()
  @IsString()
  @MaxLength(200)
  placeholderAr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(200)
  placeholderEn?: string;

  @IsOptional()
  @IsString()
  helpTextAr?: string;

  @IsOptional()
  @IsString()
  helpTextEn?: string;

  @IsEnum(UleAttributeDataType)
  dataType!: UleAttributeDataType;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  unit?: string;

  @IsOptional()
  @IsBoolean()
  isShared?: boolean;

  @IsOptional()
  @IsBoolean()
  isRequired?: boolean;

  @IsOptional()
  @IsBoolean()
  isFilterable?: boolean;

  @IsOptional()
  @IsBoolean()
  isComparable?: boolean;

  @IsOptional()
  @IsBoolean()
  isSearchable?: boolean;

  @IsOptional()
  defaultValueJson?: unknown;

  @IsOptional()
  @IsObject()
  validationRulesJson?: Record<string, unknown>;

  @IsOptional()
  @IsObject()
  visibilityRulesJson?: Record<string, unknown>;

  @IsOptional()
  @IsArray()
  allowedValuesJson?: unknown[];

  @IsOptional()
  @IsInt()
  @Min(0)
  sortOrder?: number;

  @IsOptional()
  @IsBoolean()
  isActive?: boolean;
}

export class UpdateUleAttributeDefinitionDto {
  @IsOptional()
  @IsUUID()
  groupId?: string | null;

  @IsOptional()
  @IsUUID()
  listingTypeId?: string | null;

  @IsOptional()
  @IsUUID()
  categoryId?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(150)
  labelAr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(150)
  labelEn?: string;

  @IsOptional()
  @IsString()
  @MaxLength(200)
  placeholderAr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(200)
  placeholderEn?: string;

  @IsOptional()
  @IsString()
  helpTextAr?: string;

  @IsOptional()
  @IsString()
  helpTextEn?: string;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  unit?: string;

  @IsOptional()
  @IsBoolean()
  isRequired?: boolean;

  @IsOptional()
  @IsBoolean()
  isFilterable?: boolean;

  @IsOptional()
  @IsBoolean()
  isComparable?: boolean;

  @IsOptional()
  @IsBoolean()
  isSearchable?: boolean;

  @IsOptional()
  defaultValueJson?: unknown;

  @IsOptional()
  @IsObject()
  validationRulesJson?: Record<string, unknown>;

  @IsOptional()
  @IsObject()
  visibilityRulesJson?: Record<string, unknown>;

  @IsOptional()
  @IsArray()
  allowedValuesJson?: unknown[];

  @IsOptional()
  @IsInt()
  @Min(0)
  sortOrder?: number;

  @IsOptional()
  @IsBoolean()
  isActive?: boolean;
}

export class QueryUleAttributesDto {
  @IsOptional()
  @IsIn(ULE_ALLOWED_SECTION_SCOPES)
  sectionSlug?: string;

  @IsOptional()
  @IsUUID()
  groupId?: string;

  @IsOptional()
  @IsUUID()
  listingTypeId?: string;

  @IsOptional()
  @IsUUID()
  categoryId?: string;

  @IsOptional()
  @IsEnum(UleAttributeDataType)
  dataType?: UleAttributeDataType;

  @IsOptional()
  @IsString()
  search?: string;

  @IsOptional()
  @Type(() => Boolean)
  @IsBoolean()
  includeShared?: boolean;

  @IsOptional()
  @Type(() => Boolean)
  @IsBoolean()
  isActive?: boolean;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  page?: number = 1;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(100)
  limit?: number = 50;
}

export class ValidateUleAttributesDto {
  @IsIn(ULE_SECTION_SLUGS)
  sectionSlug!: string;

  @IsOptional()
  @IsUUID()
  listingTypeId?: string;

  @IsOptional()
  @IsUUID()
  categoryId?: string;

  @IsObject()
  values!: Record<string, unknown>;
}
