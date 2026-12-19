import {
  IsDateString,
  IsEnum,
  IsInt,
  IsNumber,
  IsOptional,
  IsPositive,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import { Type } from 'class-transformer';
import {
  RealEstatePaymentMethod,
  RealEstateWorkflowType,
} from '@prisma/client';

export class SubmitOfferDto {
  @IsUUID()
  listingId!: string;

  @Type(() => Number)
  @IsNumber()
  @IsPositive()
  proposedPrice!: number;

  @IsEnum(RealEstatePaymentMethod)
  paymentMethod!: RealEstatePaymentMethod;

  @IsOptional()
  @IsString()
  @MaxLength(3)
  currency?: string;

  @IsOptional()
  @IsString()
  @MaxLength(1000)
  notes?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  idempotencyKey?: string;
}

export class CounterOfferDto {
  @Type(() => Number)
  @IsNumber()
  @IsPositive()
  proposedPrice!: number;

  @IsOptional()
  @IsEnum(RealEstatePaymentMethod)
  paymentMethod?: RealEstatePaymentMethod;

  @IsOptional()
  @IsString()
  @MaxLength(1000)
  notes?: string;
}

export class CreateRentalRequestDto {
  @IsUUID()
  listingId!: string;

  @IsDateString()
  moveInDate!: string;

  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(120)
  leaseDurationMonths!: number;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @IsPositive()
  rentalAmount?: number;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  securityDeposit?: number;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  paymentTerms?: string;

  @IsOptional()
  @IsString()
  @MaxLength(1000)
  notes?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  idempotencyKey?: string;
}

export class CreateProjectInquiryDto {
  @IsUUID()
  listingId!: string;

  @IsString()
  inquiryType!: 'PAYMENT_PLAN_INQUIRY' | 'VIEWING_REQUEST' | 'UNIT_RESERVATION';

  @IsOptional()
  @IsUUID()
  projectId?: string;

  @IsOptional()
  @IsString()
  @MaxLength(60)
  unitCode?: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  preferredPlan?: string;

  @IsOptional()
  @IsString()
  @MaxLength(1000)
  notes?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  idempotencyKey?: string;
}

export class TransitionWorkflowDto {
  @IsString()
  @MaxLength(40)
  toStatus!: string;

  @IsOptional()
  @IsString()
  @MaxLength(1000)
  reason?: string;

  @IsOptional()
  @IsString()
  @MaxLength(1000)
  developerResponse?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  correlationId?: string;
}

export class ListWorkflowsQueryDto {
  @IsOptional()
  @IsEnum(RealEstateWorkflowType)
  workflowType?: RealEstateWorkflowType;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  status?: string;

  @IsOptional()
  @IsUUID()
  listingId?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  search?: string;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  page?: number;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(100)
  limit?: number;
}
