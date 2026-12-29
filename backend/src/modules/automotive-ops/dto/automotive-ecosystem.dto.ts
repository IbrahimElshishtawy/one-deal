import {
  IsArray,
  IsBoolean,
  IsEnum,
  IsInt,
  IsNumber,
  IsObject,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import {
  CarInquiryStatus,
  VehicleWarrantyClaimStatus,
  VehicleWarrantyType,
} from '@prisma/client';

export class MoveFavoriteToCollectionDto {
  @IsUUID()
  collectionId!: string;
}

export class AddComparisonCarDto {
  @IsUUID()
  listingId!: string;

  @IsOptional()
  @IsUUID()
  replaceListingId?: string;
}

export class RecordSearchHistoryDto {
  @IsOptional()
  @IsString()
  @MaxLength(300)
  queryText?: string;

  @IsOptional()
  @IsObject()
  filtersJson?: Record<string, any>;

  @IsOptional()
  @IsInt()
  @Min(0)
  resultCount?: number;
}

export class CreateCarInquiryDto {
  @IsUUID()
  listingId!: string;

  @IsString()
  @MaxLength(200)
  subject!: string;

  @IsString()
  question!: string;

  @IsOptional()
  @IsNumber()
  @Min(0)
  offeredPrice?: number;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  idempotencyKey?: string;
}

export class UpdateCarInquiryStatusDto {
  @IsEnum(CarInquiryStatus)
  status!: CarInquiryStatus;

  @IsOptional()
  @IsString()
  replySummary?: string;

  @IsOptional()
  @IsNumber()
  @Min(0)
  offeredPrice?: number;

  @IsOptional()
  @IsString()
  cancellationReason?: string;
}

export class CreateInspectionRequestDto {
  @IsOptional()
  @IsUUID()
  listingId?: string;

  @IsOptional()
  @IsUUID()
  vehicleId?: string;

  @IsOptional()
  @IsUUID()
  centerAccountId?: string;

  @IsOptional()
  @IsString()
  @MaxLength(160)
  centerName?: string;

  @IsOptional()
  @IsString()
  @MaxLength(60)
  inspectionType?: string;

  @IsOptional()
  @IsString()
  scheduledAt?: string;

  @IsOptional()
  @IsString()
  @MaxLength(300)
  locationAddress?: string;

  @IsOptional()
  @IsString()
  notes?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  idempotencyKey?: string;
}

export class CancelReasonDto {
  @IsOptional()
  @IsString()
  reason?: string;
}

export class CreateViewingAppointmentDto {
  @IsUUID()
  listingId!: string;

  @IsString()
  scheduledAt!: string;

  @IsOptional()
  @IsString()
  @MaxLength(300)
  locationAddress?: string;

  @IsOptional()
  @IsNumber()
  latitude?: number;

  @IsOptional()
  @IsNumber()
  longitude?: number;

  @IsOptional()
  @IsString()
  buyerNotes?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  idempotencyKey?: string;
}

export class RescheduleAppointmentDto {
  @IsString()
  scheduledAt!: string;
}

export class CompleteAppointmentDto {
  @IsOptional()
  @IsString()
  postViewingNotes?: string;

  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(5)
  experienceRating?: number;

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  attachmentUrls?: string[];
}

export class ToggleDocumentShareDto {
  @IsBoolean()
  isShareable!: boolean;
}

export class CreateWarrantyDto {
  @IsUUID()
  vehicleId!: string;

  @IsEnum(VehicleWarrantyType)
  warrantyType!: VehicleWarrantyType;

  @IsString()
  @MaxLength(160)
  providerName!: string;

  @IsOptional()
  @IsUUID()
  providerAccountId?: string;

  @IsString()
  @MaxLength(200)
  title!: string;

  @IsString()
  startsAt!: string;

  @IsString()
  expiresAt!: string;

  @IsString()
  coverageScope!: string;

  @IsOptional()
  @IsString()
  exclusions?: string;

  @IsOptional()
  @IsString()
  claimConditions?: string;

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  documentUrls?: string[];
}

export class CreateWarrantyClaimDto {
  @IsUUID()
  warrantyId!: string;

  @IsString()
  @MaxLength(250)
  issueSummary!: string;

  @IsString()
  issueDescription!: string;

  @IsOptional()
  @IsNumber()
  @Min(0)
  claimedAmount?: number;

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  attachmentUrls?: string[];
}

export class AdminSubmitInspectionReportDto {
  @IsString()
  @MaxLength(160)
  issuerCenterName!: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  inspectorName?: string;

  @IsOptional()
  @IsInt()
  @Min(0)
  @Max(100)
  overallScore?: number;

  @IsOptional()
  @IsString()
  overallSummary?: string;

  @IsOptional()
  @IsObject()
  engineCondition?: Record<string, any>;

  @IsOptional()
  @IsObject()
  transmissionCondition?: Record<string, any>;

  @IsOptional()
  @IsObject()
  bodyCondition?: Record<string, any>;

  @IsOptional()
  @IsObject()
  suspensionBrakes?: Record<string, any>;

  @IsOptional()
  @IsObject()
  paintAccidents?: Record<string, any>;

  @IsOptional()
  @IsArray()
  defects?: any[];

  @IsOptional()
  @IsString()
  recommendations?: string;

  @IsOptional()
  @IsNumber()
  @Min(0)
  estimatedRepairCost?: number;

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  photoUrls?: string[];

  @IsOptional()
  @IsString()
  @MaxLength(600)
  pdfUrl?: string;

  @IsString()
  auditReason!: string;
}

export class AdminReviewWarrantyClaimDto {
  @IsEnum(VehicleWarrantyClaimStatus)
  status!: VehicleWarrantyClaimStatus;

  @IsOptional()
  @IsNumber()
  @Min(0)
  approvedAmount?: number;

  @IsString()
  reviewerNotes!: string;
}

export class AdminUpdateAutomotiveConfigDto {
  @IsObject()
  config!: Record<string, any>;

  @IsOptional()
  @IsString()
  reason?: string;
}

export class CreateEmergencyRequestDto {
  @IsOptional()
  @IsString()
  serviceTypeSlug?: string;

  @IsOptional()
  @IsUUID()
  serviceTypeId?: string;

  @IsNumber()
  @Min(-90)
  @Max(90)
  latitude!: number;

  @IsNumber()
  @Min(-180)
  @Max(180)
  longitude!: number;

  @IsOptional()
  @IsNumber()
  locationAccuracy?: number;

  @IsOptional()
  @IsString()
  @MaxLength(300)
  locationAddress?: string;

  @IsOptional()
  @IsObject()
  vehicleInfo?: Record<string, unknown>;

  @IsString()
  @MaxLength(120)
  problemType!: string;

  @IsOptional()
  @IsString()
  notes?: string;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  contactPhone?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  contactName?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  idempotencyKey?: string;
}
