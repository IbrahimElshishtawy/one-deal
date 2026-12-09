import {
  ArrayMinSize,
  IsArray,
  IsBoolean,
  IsDateString,
  IsIn,
  IsInt,
  IsObject,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
} from 'class-validator';

export class CreateHomeWidgetDto {
  @IsString()
  @MaxLength(64)
  widgetKey!: string;

  @IsString()
  @MaxLength(160)
  titleAr!: string;

  @IsString()
  @MaxLength(160)
  titleEn!: string;

  @IsOptional()
  @IsString()
  @MaxLength(240)
  subtitleAr?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(240)
  subtitleEn?: string | null;

  @IsOptional()
  @IsInt()
  @Min(0)
  sortOrder?: number;

  @IsOptional()
  @IsBoolean()
  isEnabled?: boolean;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  layout?: string;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(50)
  itemLimit?: number;

  @IsOptional()
  @IsIn(['all', 'guest', 'buyer', 'seller', 'verified_seller'])
  audience?: string;

  @IsOptional()
  @IsObject()
  visibilityRules?: Record<string, unknown>;

  @IsOptional()
  @IsObject()
  settings?: Record<string, unknown>;

  @IsOptional()
  @IsDateString()
  startsAt?: string | null;

  @IsOptional()
  @IsDateString()
  endsAt?: string | null;
}

export class UpdateHomeWidgetDto {
  @IsOptional()
  @IsString()
  @MaxLength(160)
  titleAr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(160)
  titleEn?: string;

  @IsOptional()
  @IsString()
  @MaxLength(240)
  subtitleAr?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(240)
  subtitleEn?: string | null;

  @IsOptional()
  @IsInt()
  @Min(0)
  sortOrder?: number;

  @IsOptional()
  @IsBoolean()
  isEnabled?: boolean;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  layout?: string;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(50)
  itemLimit?: number;

  @IsOptional()
  @IsIn(['all', 'guest', 'buyer', 'seller', 'verified_seller'])
  audience?: string;

  @IsOptional()
  @IsObject()
  visibilityRules?: Record<string, unknown>;

  @IsOptional()
  @IsObject()
  settings?: Record<string, unknown>;

  @IsOptional()
  @IsDateString()
  startsAt?: string | null;

  @IsOptional()
  @IsDateString()
  endsAt?: string | null;
}

export class ReorderIdsDto {
  @IsArray()
  @ArrayMinSize(1)
  @IsUUID('4', { each: true })
  ids!: string[];
}

export class PublishHomeConfigDto {
  @IsOptional()
  @IsString()
  @MaxLength(500)
  changeNote?: string;
}

export class CreateHomeShortcutDto {
  @IsString()
  @MaxLength(100)
  titleAr!: string;

  @IsString()
  @MaxLength(100)
  titleEn!: string;

  @IsOptional()
  @IsString()
  @MaxLength(160)
  subtitleAr?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(160)
  subtitleEn?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(64)
  iconName?: string;

  @IsOptional()
  @IsString()
  @MaxLength(1000)
  imageUrl?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  imageStorageKey?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(20)
  backgroundColor?: string;

  @IsOptional()
  @IsString()
  @MaxLength(20)
  textColor?: string;

  @IsOptional()
  @IsIn(['route', 'category', 'section', 'search', 'external'])
  destinationType?: string;

  @IsString()
  @MaxLength(250)
  destinationRoute!: string;

  @IsOptional()
  @IsString()
  @MaxLength(100)
  destinationSlug?: string | null;

  @IsOptional()
  @IsIn(['small', 'medium', 'large'])
  size?: string;

  @IsOptional()
  @IsInt()
  @Min(0)
  sortOrder?: number;

  @IsOptional()
  @IsBoolean()
  isEnabled?: boolean;

  @IsOptional()
  @IsIn(['all', 'guest', 'buyer', 'seller', 'verified_seller'])
  audience?: string;

  @IsOptional()
  @IsDateString()
  startsAt?: string | null;

  @IsOptional()
  @IsDateString()
  endsAt?: string | null;
}

export class UpdateHomeShortcutDto {
  @IsOptional()
  @IsString()
  @MaxLength(100)
  titleAr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(100)
  titleEn?: string;

  @IsOptional()
  @IsString()
  @MaxLength(160)
  subtitleAr?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(160)
  subtitleEn?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(64)
  iconName?: string;

  @IsOptional()
  @IsString()
  @MaxLength(1000)
  imageUrl?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  imageStorageKey?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(20)
  backgroundColor?: string;

  @IsOptional()
  @IsString()
  @MaxLength(20)
  textColor?: string;

  @IsOptional()
  @IsIn(['route', 'category', 'section', 'search', 'external'])
  destinationType?: string;

  @IsOptional()
  @IsString()
  @MaxLength(250)
  destinationRoute?: string;

  @IsOptional()
  @IsString()
  @MaxLength(100)
  destinationSlug?: string | null;

  @IsOptional()
  @IsIn(['small', 'medium', 'large'])
  size?: string;

  @IsOptional()
  @IsInt()
  @Min(0)
  sortOrder?: number;

  @IsOptional()
  @IsBoolean()
  isEnabled?: boolean;

  @IsOptional()
  @IsIn(['all', 'guest', 'buyer', 'seller', 'verified_seller'])
  audience?: string;

  @IsOptional()
  @IsDateString()
  startsAt?: string | null;

  @IsOptional()
  @IsDateString()
  endsAt?: string | null;
}

export class CreateHomeBannerDto {
  @IsString()
  @MaxLength(160)
  titleAr!: string;

  @IsString()
  @MaxLength(160)
  titleEn!: string;

  @IsOptional()
  @IsString()
  descriptionAr?: string | null;

  @IsOptional()
  @IsString()
  descriptionEn?: string | null;

  @IsString()
  @MaxLength(1000)
  imageUrl!: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  imageStorageKey?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  ctaLabelAr?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  ctaLabelEn?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(250)
  ctaRoute?: string;

  @IsOptional()
  @IsString()
  @MaxLength(100)
  ctaCategorySlug?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(20)
  backgroundColor?: string;

  @IsOptional()
  @IsObject()
  styleConfig?: Record<string, unknown>;

  @IsOptional()
  @IsInt()
  @Min(0)
  sortOrder?: number;

  @IsOptional()
  @IsBoolean()
  isEnabled?: boolean;

  @IsOptional()
  @IsDateString()
  startsAt?: string | null;

  @IsOptional()
  @IsDateString()
  endsAt?: string | null;
}

export class UpdateHomeBannerDto {
  @IsOptional()
  @IsString()
  @MaxLength(160)
  titleAr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(160)
  titleEn?: string;

  @IsOptional()
  @IsString()
  descriptionAr?: string | null;

  @IsOptional()
  @IsString()
  descriptionEn?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(1000)
  imageUrl?: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  imageStorageKey?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  ctaLabelAr?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  ctaLabelEn?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(250)
  ctaRoute?: string;

  @IsOptional()
  @IsString()
  @MaxLength(100)
  ctaCategorySlug?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(20)
  backgroundColor?: string;

  @IsOptional()
  @IsObject()
  styleConfig?: Record<string, unknown>;

  @IsOptional()
  @IsInt()
  @Min(0)
  sortOrder?: number;

  @IsOptional()
  @IsBoolean()
  isEnabled?: boolean;

  @IsOptional()
  @IsDateString()
  startsAt?: string | null;

  @IsOptional()
  @IsDateString()
  endsAt?: string | null;
}

export class UpdateBannerSectionSettingsDto {
  @IsOptional()
  @IsIn(['carousel', 'single', 'compact_strip', 'grid_2col'])
  layout?: string;

  @IsOptional()
  @IsBoolean()
  isEnabled?: boolean;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(20)
  itemLimit?: number;

  @IsOptional()
  @IsObject()
  settings?: Record<string, unknown>;
}
