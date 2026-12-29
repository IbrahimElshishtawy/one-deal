import {
  IsArray,
  IsBoolean,
  IsIn,
  IsInt,
  IsObject,
  IsOptional,
  IsString,
  IsUUID,
  Matches,
  MaxLength,
  Min,
  ValidateNested,
} from 'class-validator';
import { Type } from 'class-transformer';
import {
  ULE_ALLOWED_COMPONENTS,
  ULE_SECTION_SLUGS,
} from '../constants/ule-sections.constant';

export class UleTemplateSlotDto {
  @IsIn(ULE_ALLOWED_COMPONENTS)
  componentKey!: string;

  @IsInt()
  @Min(0)
  sortOrder!: number;

  @IsBoolean()
  visible!: boolean;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  titleAr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  titleEn?: string;
}

export class CreateUleTemplateDto {
  @IsIn(ULE_SECTION_SLUGS)
  sectionSlug!: string;

  @IsOptional()
  @IsUUID()
  listingTypeId?: string;

  @IsString()
  @MaxLength(100)
  @Matches(/^[a-z0-9_-]+$/)
  code!: string;

  @IsString()
  @MaxLength(150)
  nameAr!: string;

  @IsString()
  @MaxLength(150)
  nameEn!: string;

  @IsOptional()
  @IsBoolean()
  isDefault?: boolean;

  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => UleTemplateSlotDto)
  sections!: UleTemplateSlotDto[];

  @IsOptional()
  @IsString()
  @MaxLength(500)
  changeSummary?: string;
}

export class SaveUleTemplateDraftDto {
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => UleTemplateSlotDto)
  sections!: UleTemplateSlotDto[];

  @IsOptional()
  @IsObject()
  themeOverridesJson?: Record<string, unknown>;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  changeSummary?: string;
}

export class RollbackUleTemplateDto {
  @IsUUID()
  targetVersionId!: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  reason?: string;
}
