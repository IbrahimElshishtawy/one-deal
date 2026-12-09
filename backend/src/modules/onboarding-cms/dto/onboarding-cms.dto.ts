import {
  ArrayMinSize,
  IsArray,
  IsBoolean,
  IsDateString,
  IsIn,
  IsInt,
  IsNumber,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
} from 'class-validator';

export class CreateOnboardingSlideDto {
  @IsString()
  @MaxLength(200)
  titleAr!: string;

  @IsString()
  @MaxLength(200)
  titleEn!: string;

  @IsString()
  descriptionAr!: string;

  @IsString()
  descriptionEn!: string;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  ctaLabelAr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  ctaLabelEn?: string;

  @IsOptional()
  @IsIn(['next', 'get_started', 'route', 'sign_up', 'login', 'home'])
  ctaAction?: string;

  @IsOptional()
  @IsString()
  @MaxLength(200)
  ctaRoute?: string | null;

  @IsOptional()
  @IsBoolean()
  showSkip?: boolean;

  @IsString()
  @MaxLength(1000)
  imageUrl!: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  imageStorageKey?: string | null;

  @IsOptional()
  @IsIn(['cover', 'contain', 'fill'])
  imageFit?: string;

  @IsOptional()
  @IsIn(['top', 'center', 'bottom'])
  imageAlignment?: string;

  @IsOptional()
  @IsString()
  @MaxLength(20)
  overlayColor?: string;

  @IsOptional()
  @IsNumber()
  @Min(0)
  @Max(0.95)
  overlayOpacity?: number;

  @IsOptional()
  @IsBoolean()
  isEnabled?: boolean;

  @IsOptional()
  @IsInt()
  @Min(0)
  sortOrder?: number;

  @IsOptional()
  @IsDateString()
  startsAt?: string | null;

  @IsOptional()
  @IsDateString()
  endsAt?: string | null;
}

export class UpdateOnboardingSlideDto {
  @IsOptional()
  @IsString()
  @MaxLength(200)
  titleAr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(200)
  titleEn?: string;

  @IsOptional()
  @IsString()
  descriptionAr?: string;

  @IsOptional()
  @IsString()
  descriptionEn?: string;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  ctaLabelAr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  ctaLabelEn?: string;

  @IsOptional()
  @IsIn(['next', 'get_started', 'route', 'sign_up', 'login', 'home'])
  ctaAction?: string;

  @IsOptional()
  @IsString()
  @MaxLength(200)
  ctaRoute?: string | null;

  @IsOptional()
  @IsBoolean()
  showSkip?: boolean;

  @IsOptional()
  @IsString()
  @MaxLength(1000)
  imageUrl?: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  imageStorageKey?: string | null;

  @IsOptional()
  @IsIn(['cover', 'contain', 'fill'])
  imageFit?: string;

  @IsOptional()
  @IsIn(['top', 'center', 'bottom'])
  imageAlignment?: string;

  @IsOptional()
  @IsString()
  @MaxLength(20)
  overlayColor?: string;

  @IsOptional()
  @IsNumber()
  @Min(0)
  @Max(0.95)
  overlayOpacity?: number;

  @IsOptional()
  @IsBoolean()
  isEnabled?: boolean;

  @IsOptional()
  @IsInt()
  @Min(0)
  sortOrder?: number;

  @IsOptional()
  @IsDateString()
  startsAt?: string | null;

  @IsOptional()
  @IsDateString()
  endsAt?: string | null;
}

export class ReorderOnboardingSlidesDto {
  @IsArray()
  @ArrayMinSize(1)
  @IsUUID('4', { each: true })
  slideIds!: string[];
}

export class PublishOnboardingDto {
  @IsOptional()
  @IsString()
  @MaxLength(500)
  changeNote?: string;
}
