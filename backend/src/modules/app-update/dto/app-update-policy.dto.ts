import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsBoolean,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  Matches,
  Max,
  MaxLength,
  Min,
  MinLength,
} from 'class-validator';
import { SEMVER_REGEX } from '../utils/semver.util';

export const APP_PLATFORMS = ['android', 'ios'] as const;
export type AppPlatform = (typeof APP_PLATFORMS)[number];

export class GetAppUpdatePolicyQueryDto {
  @ApiProperty({ enum: APP_PLATFORMS, example: 'android' })
  @IsIn(APP_PLATFORMS)
  platform!: AppPlatform;

  @ApiPropertyOptional({ example: '1.0.0' })
  @IsOptional()
  @IsString()
  @Matches(SEMVER_REGEX, {
    message: 'version must follow semantic versioning (MAJOR.MINOR.PATCH)',
  })
  version?: string;

  @ApiPropertyOptional({ example: 1 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(2147483647)
  buildNumber?: number;
}

export class UpsertAppUpdatePolicyDto {
  @ApiProperty({ example: '1.2.0' })
  @IsString()
  @Matches(SEMVER_REGEX, {
    message: 'latestVersion must follow semantic versioning (MAJOR.MINOR.PATCH)',
  })
  latestVersion!: string;

  @ApiProperty({ example: '1.0.0' })
  @IsString()
  @Matches(SEMVER_REGEX, {
    message:
      'minimumRequiredVersion must follow semantic versioning (MAJOR.MINOR.PATCH)',
  })
  minimumRequiredVersion!: string;

  @ApiProperty({ example: 12 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(2147483647)
  latestBuildNumber!: number;

  @ApiProperty({ example: 1 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(2147483647)
  minimumRequiredBuildNumber!: number;

  @ApiProperty({ example: false })
  @IsBoolean()
  forceUpdate!: boolean;

  @ApiProperty({ example: true })
  @IsBoolean()
  updateEnabled!: boolean;

  @ApiProperty({ example: 'New Update Available' })
  @IsString()
  @MinLength(1)
  @MaxLength(120)
  updateTitle!: string;

  @ApiProperty({
    example:
      'A newer version of Deal One is available with performance improvements and bug fixes.',
  })
  @IsString()
  @MinLength(1)
  @MaxLength(1000)
  updateMessage!: string;

  @ApiPropertyOptional({
    example: 'https://play.google.com/store/apps/details?id=com.example.market_space',
  })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  androidStoreUrl?: string;

  @ApiPropertyOptional({
    example: 'https://apps.apple.com/app/id000000000',
  })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  iosStoreUrl?: string;

  @ApiPropertyOptional({ example: '- Faster listing search\n- Bug fixes' })
  @IsOptional()
  @IsString()
  @MaxLength(2000)
  releaseNotes?: string;

  @ApiProperty({ example: false })
  @IsBoolean()
  maintenanceMode!: boolean;

  @ApiPropertyOptional({
    example: 'Deal One is currently undergoing scheduled maintenance. Please check back shortly.',
  })
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  maintenanceMessage?: string;
}
