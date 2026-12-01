import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  IsUUID,
  Matches,
  Max,
  MaxLength,
  Min,
  MinLength,
} from 'class-validator';
import { SEMVER_REGEX } from '../../app-update/utils/semver.util';

export const OTA_PLATFORMS = ['ANDROID', 'IOS'] as const;
export type OtaPlatformInput = (typeof OTA_PLATFORMS)[number];

export const OTA_TRACKS = ['STABLE', 'STAGING', 'BETA'] as const;
export type OtaTrackInput = (typeof OTA_TRACKS)[number];

export const OTA_ENVIRONMENTS = ['production', 'staging'] as const;
export type OtaEnvironmentInput = (typeof OTA_ENVIRONMENTS)[number];

export const OTA_STATUSES = [
  'DRAFT',
  'PENDING_APPROVAL',
  'APPROVED',
  'QUEUED',
  'BUILDING',
  'UPLOADING',
  'PUBLISHED',
  'FAILED',
  'ROLLING_BACK',
  'ROLLED_BACK',
  'CANCELLED',
] as const;
export type OtaStatusInput = (typeof OTA_STATUSES)[number];

const COMMIT_SHA_REGEX = /^[0-9a-f]{7,64}$/i;

export class CreateOtaReleaseDto {
  @ApiProperty({ enum: OTA_PLATFORMS })
  @IsIn(OTA_PLATFORMS)
  platform!: OtaPlatformInput;

  @ApiProperty({ example: '1.0.0' })
  @IsString()
  @Matches(SEMVER_REGEX, {
    message: 'version must follow semantic versioning (MAJOR.MINOR.PATCH)',
  })
  version!: string;

  @ApiProperty({ example: 1 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(2147483647)
  buildNumber!: number;

  @ApiProperty({ example: 'shorebird-rel-android-1.0.0-1' })
  @IsString()
  @MinLength(1)
  @MaxLength(120)
  shorebirdReleaseId!: string;

  @ApiProperty({ example: '00000000-0000-0000-0000-000000000000' })
  @IsString()
  @MinLength(1)
  @MaxLength(120)
  shorebirdAppId!: string;

  @ApiPropertyOptional({ enum: OTA_ENVIRONMENTS, default: 'production' })
  @IsOptional()
  @IsIn(OTA_ENVIRONMENTS)
  channel?: OtaEnvironmentInput;

  @ApiProperty({ example: 'a1b2c3d4e5f67890' })
  @IsString()
  @Matches(COMMIT_SHA_REGEX, {
    message: 'gitCommitSha must be a valid 7-64 char hex Git SHA',
  })
  gitCommitSha!: string;
}

export class DeployOtaPatchDto {
  @ApiProperty()
  @IsUUID()
  releaseId!: string;

  @ApiProperty({ enum: OTA_PLATFORMS })
  @IsIn(OTA_PLATFORMS)
  platform!: OtaPlatformInput;

  @ApiPropertyOptional({ enum: OTA_TRACKS, default: 'STABLE' })
  @IsOptional()
  @IsIn(OTA_TRACKS)
  track?: OtaTrackInput;

  @ApiPropertyOptional({ enum: OTA_ENVIRONMENTS, default: 'production' })
  @IsOptional()
  @IsIn(OTA_ENVIRONMENTS)
  environment?: OtaEnvironmentInput;

  @ApiProperty({ example: 'Fix checkout price formatting on Arabic RTL' })
  @IsString()
  @MinLength(3)
  @MaxLength(500)
  description!: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(2000)
  releaseNotes?: string;

  @ApiProperty({ example: 'main' })
  @IsString()
  @MinLength(1)
  @MaxLength(120)
  sourceBranch!: string;

  @ApiProperty({ example: 'a1b2c3d4e5f67890' })
  @IsString()
  @Matches(COMMIT_SHA_REGEX, {
    message: 'gitCommitSha must be a valid 7-64 char hex Git SHA',
  })
  gitCommitSha!: string;

  @ApiPropertyOptional({ default: 100 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(100)
  rolloutPercentage?: number;

  @ApiProperty({ example: 'deploy-android-1.0.0-1733050000' })
  @IsString()
  @MinLength(8)
  @MaxLength(120)
  idempotencyKey!: string;
}

export class RollbackOtaPatchDto {
  @ApiProperty({ example: 'Regression in listing filter sheet' })
  @IsString()
  @MinLength(3)
  @MaxLength(500)
  reason!: string;
}

export class OtaCicdCallbackDto {
  @ApiProperty()
  @IsUUID()
  patchId!: string;

  @ApiProperty({ enum: OTA_STATUSES })
  @IsIn(OTA_STATUSES)
  status!: OtaStatusInput;

  @ApiPropertyOptional({ enum: ['patch', 'rollback'], default: 'patch' })
  @IsOptional()
  @IsIn(['patch', 'rollback'])
  action?: 'patch' | 'rollback';

  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  patchNumber?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(120)
  cicdRunId?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(500)
  cicdWorkflowUrl?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(50000)
  logs?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(2000)
  errorMessage?: string;
}

export class OtaTelemetryEventDto {
  @ApiProperty({ enum: OTA_PLATFORMS })
  @IsIn(OTA_PLATFORMS)
  platform!: OtaPlatformInput;

  @ApiProperty({ example: '1.0.0' })
  @IsString()
  @Matches(SEMVER_REGEX)
  appVersion!: string;

  @ApiProperty({ example: 1 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  buildNumber!: number;

  @ApiPropertyOptional()
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  patchNumber?: number;

  @ApiProperty({
    enum: [
      'check',
      'download_started',
      'download_completed',
      'download_failed',
      'patch_applied',
    ],
  })
  @IsIn([
    'check',
    'download_started',
    'download_completed',
    'download_failed',
    'patch_applied',
  ])
  eventType!: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(64)
  deviceHash?: string;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  @MaxLength(500)
  errorMessage?: string;
}
