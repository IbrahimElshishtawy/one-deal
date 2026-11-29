import {
  IsArray,
  IsBoolean,
  IsIn,
  IsInt,
  IsNotEmpty,
  IsObject,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import { Type } from 'class-transformer';
import {
  MembershipStatus,
  MembershipVerificationLevel,
} from '../membership-state-machine';

export class CreateMembershipApplicationDto {
  @IsOptional()
  @IsUUID()
  activityTypeId?: string;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  activityTypeSlug?: string;

  @IsOptional()
  @IsObject()
  applicationData?: Record<string, unknown>;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  idempotencyKey?: string;
}

export class UpdateMembershipApplicationDto {
  @IsOptional()
  @IsUUID()
  activityTypeId?: string;

  @IsOptional()
  @IsObject()
  applicationData?: Record<string, unknown>;
}

export class UploadMembershipDocumentDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(60)
  documentType!: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(255)
  originalFileName!: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(100)
  mimeType!: string;

  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(20 * 1024 * 1024)
  fileSizeBytes!: number;

  @IsString()
  @IsNotEmpty()
  @MaxLength(500)
  fileUrl!: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  storageKey?: string;
}

export class ResubmitMembershipApplicationDto {
  @IsOptional()
  @IsObject()
  applicationData?: Record<string, unknown>;
}

export class AdminListMembershipApplicationsQueryDto {
  @IsOptional()
  @IsString()
  sectionSlug?: string;

  @IsOptional()
  @IsUUID()
  activityTypeId?: string;

  @IsOptional()
  @IsIn(Object.values(MembershipStatus))
  status?: MembershipStatus;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  search?: string;

  @IsOptional()
  @IsIn(['createdAt', 'submittedAt', 'updatedAt'])
  sortBy?: 'createdAt' | 'submittedAt' | 'updatedAt';

  @IsOptional()
  @IsIn(['asc', 'desc'])
  sortOrder?: 'asc' | 'desc';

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
  limit?: number = 20;
}

export class AdminApproveApplicationDto {
  @IsOptional()
  @IsIn(Object.values(MembershipVerificationLevel))
  verificationLevel?: MembershipVerificationLevel;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  adminNotes?: string;
}

export class AdminRejectApplicationDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(1000)
  rejectionReason!: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  adminNotes?: string;
}

export class AdminRequestInfoDto {
  @IsArray()
  @IsString({ each: true })
  requestedInfoFields!: string[];

  @IsString()
  @IsNotEmpty()
  @MaxLength(1000)
  requestedInfoMessage!: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  adminNotes?: string;
}

export class AdminSuspendMembershipDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(1000)
  reason!: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  adminNotes?: string;
}

export class AdminRestoreMembershipDto {
  @IsOptional()
  @IsString()
  @MaxLength(2000)
  adminNotes?: string;
}

export class AdminUpdateSectionConfigDto {
  @IsOptional()
  @IsBoolean()
  isActive?: boolean;

  @IsOptional()
  @IsBoolean()
  onboardingEnabled?: boolean;

  @IsOptional()
  @IsString()
  @MaxLength(180)
  joinCtaAr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(180)
  joinCtaEn?: string;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(0)
  @Max(720)
  resubmissionCooldownHrs?: number;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(0)
  @Max(20)
  maxResubmissions?: number;

  @IsOptional()
  @IsObject()
  configuration?: Record<string, unknown>;
}

export class AdminUpdateActivityTypeDto {
  @IsOptional()
  @IsString()
  @MaxLength(120)
  nameAr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  nameEn?: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  descriptionAr?: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  descriptionEn?: string;

  @IsOptional()
  @IsBoolean()
  isActive?: boolean;

  @IsOptional()
  @IsObject()
  configuration?: Record<string, unknown>;

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  permissionCodes?: string[];
}
