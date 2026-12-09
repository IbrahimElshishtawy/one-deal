import {
  IsString,
  IsOptional,
  IsBoolean,
  IsInt,
  IsNumber,
  IsArray,
  IsIn,
  IsUUID,
  MaxLength,
  Min,
  Matches,
  ValidateNested,
  IsObject,
} from 'class-validator';
import { Type } from 'class-transformer';
import {
  SUPPORTED_CONTROL_TYPES,
  SUPPORTED_DATA_TYPES,
  SUPPORTED_FILTER_OPERATORS,
} from '../filters.types';

export class CreateFilterGroupDto {
  @IsString()
  @MaxLength(64)
  @Matches(/^[a-z][a-z0-9_]{0,63}$/)
  key!: string;

  @IsString()
  @MaxLength(150)
  labelAr!: string;

  @IsString()
  @MaxLength(150)
  labelEn!: string;

  @IsOptional()
  @IsString()
  descriptionAr?: string;

  @IsOptional()
  @IsString()
  descriptionEn?: string;

  @IsOptional()
  @IsString()
  @MaxLength(64)
  icon?: string;

  @IsOptional()
  @IsInt()
  @Min(0)
  sortOrder?: number;

  @IsOptional()
  @IsBoolean()
  isCollapsible?: boolean;

  @IsOptional()
  @IsBoolean()
  isExpandedByDefault?: boolean;

  @IsOptional()
  @IsBoolean()
  isActive?: boolean;
}

export class UpdateFilterGroupDto {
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
  descriptionAr?: string;

  @IsOptional()
  @IsString()
  descriptionEn?: string;

  @IsOptional()
  @IsString()
  @MaxLength(64)
  icon?: string;

  @IsOptional()
  @IsInt()
  @Min(0)
  sortOrder?: number;

  @IsOptional()
  @IsBoolean()
  isCollapsible?: boolean;

  @IsOptional()
  @IsBoolean()
  isExpandedByDefault?: boolean;

  @IsOptional()
  @IsBoolean()
  isActive?: boolean;
}

export class FilterOptionInputDto {
  @IsString()
  @MaxLength(120)
  value!: string;

  @IsString()
  @MaxLength(150)
  labelAr!: string;

  @IsString()
  @MaxLength(150)
  labelEn!: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  parentOptionValue?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(16)
  colorHex?: string | null;

  @IsOptional()
  @IsInt()
  @Min(0)
  sortOrder?: number;

  @IsOptional()
  @IsBoolean()
  isActive?: boolean;
}

export class FilterConditionInputDto {
  @IsString()
  @MaxLength(64)
  @Matches(/^[a-zA-Z][a-zA-Z0-9_]{0,63}$/)
  dependsOnKey!: string;

  @IsString()
  @IsIn(['eq', 'neq', 'in', 'not_in', 'exists', 'bool'])
  operator!: string;

  expectedValue: unknown;

  @IsOptional()
  @IsIn(['AND', 'OR'])
  logicGroup?: string;

  @IsOptional()
  @IsIn(['show', 'hide', 'require'])
  action?: string;

  @IsOptional()
  @IsBoolean()
  isActive?: boolean;
}

export class CreateFilterDefinitionDto {
  @IsOptional()
  @IsUUID()
  groupId?: string | null;

  @IsString()
  @MaxLength(64)
  @Matches(/^[a-z][a-z0-9_]{0,63}$/)
  key!: string;

  @IsString()
  @MaxLength(150)
  labelAr!: string;

  @IsString()
  @MaxLength(150)
  labelEn!: string;

  @IsOptional()
  @IsString()
  descriptionAr?: string;

  @IsOptional()
  @IsString()
  descriptionEn?: string;

  @IsOptional()
  @IsString()
  @MaxLength(150)
  placeholderAr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(150)
  placeholderEn?: string;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  unitAr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  unitEn?: string;

  @IsString()
  @IsIn([...SUPPORTED_CONTROL_TYPES])
  controlType!: string;

  @IsString()
  @IsIn([...SUPPORTED_DATA_TYPES])
  dataType!: string;

  @IsOptional()
  @IsArray()
  @IsIn([...SUPPORTED_FILTER_OPERATORS], { each: true })
  allowedOperators?: string[];

  @IsOptional()
  @IsString()
  @IsIn([...SUPPORTED_FILTER_OPERATORS])
  defaultOperator?: string;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  minValue?: number | null;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  maxValue?: number | null;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  stepValue?: number | null;

  @IsOptional()
  defaultValue?: unknown;

  @IsOptional()
  @IsObject()
  validationRules?: Record<string, unknown>;

  @IsOptional()
  @IsObject()
  uiConfig?: Record<string, unknown>;

  @IsOptional()
  @IsBoolean()
  isRequired?: boolean;

  @IsOptional()
  @IsBoolean()
  isMultiSelect?: boolean;

  @IsOptional()
  @IsBoolean()
  isSearchable?: boolean;

  @IsOptional()
  @IsBoolean()
  isVisible?: boolean;

  @IsOptional()
  @IsBoolean()
  isFilterable?: boolean;

  @IsOptional()
  @IsBoolean()
  isSortable?: boolean;

  @IsOptional()
  @IsBoolean()
  isActive?: boolean;

  @IsOptional()
  @IsInt()
  @Min(0)
  sortOrder?: number;

  @IsOptional()
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => FilterOptionInputDto)
  options?: FilterOptionInputDto[];

  @IsOptional()
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => FilterConditionInputDto)
  conditions?: FilterConditionInputDto[];
}

export class UpdateFilterDefinitionDto {
  @IsOptional()
  @IsUUID()
  groupId?: string | null;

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
  descriptionAr?: string | null;

  @IsOptional()
  @IsString()
  descriptionEn?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(150)
  placeholderAr?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(150)
  placeholderEn?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  unitAr?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  unitEn?: string | null;

  @IsOptional()
  @IsString()
  @IsIn([...SUPPORTED_CONTROL_TYPES])
  controlType?: string;

  @IsOptional()
  @IsString()
  @IsIn([...SUPPORTED_DATA_TYPES])
  dataType?: string;

  @IsOptional()
  @IsArray()
  @IsIn([...SUPPORTED_FILTER_OPERATORS], { each: true })
  allowedOperators?: string[];

  @IsOptional()
  @IsString()
  @IsIn([...SUPPORTED_FILTER_OPERATORS])
  defaultOperator?: string;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  minValue?: number | null;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  maxValue?: number | null;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  stepValue?: number | null;

  @IsOptional()
  defaultValue?: unknown;

  @IsOptional()
  @IsObject()
  validationRules?: Record<string, unknown>;

  @IsOptional()
  @IsObject()
  uiConfig?: Record<string, unknown>;

  @IsOptional()
  @IsBoolean()
  isRequired?: boolean;

  @IsOptional()
  @IsBoolean()
  isMultiSelect?: boolean;

  @IsOptional()
  @IsBoolean()
  isSearchable?: boolean;

  @IsOptional()
  @IsBoolean()
  isVisible?: boolean;

  @IsOptional()
  @IsBoolean()
  isFilterable?: boolean;

  @IsOptional()
  @IsBoolean()
  isSortable?: boolean;

  @IsOptional()
  @IsBoolean()
  isActive?: boolean;

  @IsOptional()
  @IsInt()
  @Min(0)
  sortOrder?: number;

  @IsOptional()
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => FilterOptionInputDto)
  options?: FilterOptionInputDto[];

  @IsOptional()
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => FilterConditionInputDto)
  conditions?: FilterConditionInputDto[];
}

export class ReorderItemDto {
  @IsUUID()
  id!: string;

  @IsInt()
  @Min(0)
  sortOrder!: number;

  @IsOptional()
  @IsUUID()
  groupId?: string | null;
}

export class ReorderFilterDefinitionsDto {
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => ReorderItemDto)
  items!: ReorderItemDto[];
}

export class PublishFilterConfigDto {
  @IsOptional()
  @IsString()
  @MaxLength(300)
  changeSummary?: string;
}

export class CreateSavedSearchDto {
  @IsString()
  @MaxLength(150)
  name!: string;

  @IsOptional()
  @IsUUID()
  categoryId?: string;

  @IsOptional()
  @IsUUID()
  subcategoryId?: string;

  @IsOptional()
  @IsString()
  @MaxLength(200)
  queryText?: string;

  @IsOptional()
  @IsObject()
  filters?: Record<string, unknown>;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  sortBy?: string;

  @IsOptional()
  @IsBoolean()
  notifyEnabled?: boolean;
}
