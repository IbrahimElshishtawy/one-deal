import {
  IsArray,
  IsInt,
  IsObject,
  IsOptional,
  IsString,
  Matches,
  MaxLength,
  Min,
} from 'class-validator';

const SEMVER_REGEX = /^\d+\.\d+\.\d+$/;

export class SaveDraftConfigDto {
  @IsOptional()
  @IsString()
  @MaxLength(32)
  environment?: string;

  @IsOptional()
  @IsString()
  @Matches(SEMVER_REGEX, { message: 'minAppVersion must be semver (e.g. 1.0.0)' })
  minAppVersion?: string;

  @IsOptional()
  @IsString()
  @Matches(SEMVER_REGEX, { message: 'maxAppVersion must be semver (e.g. 2.0.0)' })
  maxAppVersion?: string | null;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  changeNote?: string;

  @IsOptional()
  @IsObject()
  navigationConfig?: Record<string, unknown>;

  @IsOptional()
  @IsObject()
  screenLayouts?: Record<string, unknown>;

  @IsOptional()
  @IsArray()
  pagesConfig?: Record<string, unknown>[];

  @IsOptional()
  @IsObject()
  homeConfig?: Record<string, unknown>;

  @IsOptional()
  @IsObject()
  themeTokens?: Record<string, unknown>;

  @IsOptional()
  @IsObject()
  textsConfig?: Record<string, unknown>;

  @IsOptional()
  @IsObject()
  mediaLimits?: Record<string, unknown>;

  @IsOptional()
  @IsObject()
  emergencySwitches?: Record<string, unknown>;
}

export class PublishConfigDto {
  @IsOptional()
  @IsString()
  @MaxLength(500)
  reason?: string;
}

export class RollbackConfigDto {
  @IsString()
  @MaxLength(500)
  reason!: string;
}

export class PreviewConfigDto {
  @IsOptional()
  @IsString()
  snapshotId?: string;

  @IsOptional()
  @IsString()
  appVersion?: string;

  @IsOptional()
  @IsString()
  accountType?: string;

  @IsOptional()
  @IsString()
  sellerStatus?: string;

  @IsOptional()
  @IsString()
  userId?: string;
}

export class HistoryQueryDto {
  @IsOptional()
  @IsInt()
  @Min(1)
  limit?: number;
}
