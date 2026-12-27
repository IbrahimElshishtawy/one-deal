import { Type } from 'class-transformer';
import {
  IsBoolean,
  IsDateString,
  IsEnum,
  IsInt,
  IsNumber,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import {
  RealEstateOfferType,
  RealEstatePaymentFrequency,
  RealEstatePaymentMethod,
  RealEstateRentalPeriodType,
} from '@prisma/client';

export class SubmitPurchaseOfferDto {
  @IsUUID()
  listingId!: string;

  @Type(() => Number)
  @IsNumber()
  @Min(1)
  proposedPrice!: number;

  @IsOptional()
  @IsString()
  @MaxLength(3)
  currency?: string;

  @IsOptional()
  @IsDateString()
  expiresAt?: string;

  @IsEnum(RealEstatePaymentMethod)
  paymentMethod!: RealEstatePaymentMethod;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  downPayment?: number;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  remainingAmount?: number;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(600)
  installmentCount?: number;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(1)
  installmentAmount?: number;

  @IsOptional()
  @IsEnum(RealEstatePaymentFrequency)
  paymentFrequency?: RealEstatePaymentFrequency;

  @IsOptional()
  @IsDateString()
  paymentStartDate?: string;

  @IsOptional()
  @IsDateString()
  handoverDate?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  inspectionTerms?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  specialTerms?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  buyerNotes?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  idempotencyKey?: string;
}

export class CounterPurchaseOfferDto {
  @Type(() => Number)
  @IsNumber()
  @Min(1)
  proposedPrice!: number;

  @IsOptional()
  @IsDateString()
  expiresAt?: string;

  @IsEnum(RealEstatePaymentMethod)
  paymentMethod!: RealEstatePaymentMethod;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  downPayment?: number;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  remainingAmount?: number;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(600)
  installmentCount?: number;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(1)
  installmentAmount?: number;

  @IsOptional()
  @IsEnum(RealEstatePaymentFrequency)
  paymentFrequency?: RealEstatePaymentFrequency;

  @IsOptional()
  @IsDateString()
  paymentStartDate?: string;

  @IsOptional()
  @IsDateString()
  handoverDate?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  inspectionTerms?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  specialTerms?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  buyerNotes?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  idempotencyKey?: string;
}

export class SubmitRentalOfferDto {
  @IsUUID()
  listingId!: string;

  @IsEnum(RealEstateRentalPeriodType)
  rentalPeriodType!: RealEstateRentalPeriodType;

  @Type(() => Number)
  @IsNumber()
  @Min(1)
  proposedRent!: number;

  @IsOptional()
  @IsString()
  @MaxLength(3)
  currency?: string;

  @Type(() => Number)
  @IsNumber()
  @Min(0)
  securityDeposit!: number;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  advancePayment?: number;

  @IsEnum(RealEstatePaymentFrequency)
  paymentFrequency!: RealEstatePaymentFrequency;

  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(240)
  leaseDurationMonths!: number;

  @IsDateString()
  leaseStartDate!: string;

  @IsOptional()
  @IsDateString()
  leaseEndDate?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  renewalTerms?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  rentEscalationTerms?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  terminationTerms?: string;

  @IsOptional()
  @IsDateString()
  handoverDate?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  maintenanceResponsibility?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  utilitiesResponsibility?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  specialTerms?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  notes?: string;

  @IsOptional()
  @IsDateString()
  expiresAt?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  idempotencyKey?: string;
}

export class CounterRentalOfferDto {
  @IsEnum(RealEstateRentalPeriodType)
  rentalPeriodType!: RealEstateRentalPeriodType;

  @Type(() => Number)
  @IsNumber()
  @Min(1)
  proposedRent!: number;

  @Type(() => Number)
  @IsNumber()
  @Min(0)
  securityDeposit!: number;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  advancePayment?: number;

  @IsEnum(RealEstatePaymentFrequency)
  paymentFrequency!: RealEstatePaymentFrequency;

  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(240)
  leaseDurationMonths!: number;

  @IsDateString()
  leaseStartDate!: string;

  @IsOptional()
  @IsDateString()
  leaseEndDate?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  renewalTerms?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  rentEscalationTerms?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  terminationTerms?: string;

  @IsOptional()
  @IsDateString()
  handoverDate?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  maintenanceResponsibility?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  utilitiesResponsibility?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  specialTerms?: string;

  @IsOptional()
  @IsString()
  @MaxLength(2000)
  notes?: string;

  @IsOptional()
  @IsDateString()
  expiresAt?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  idempotencyKey?: string;
}

export class RejectRealEstateOfferDto {
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  reason?: string;
}

export class WithdrawRealEstateOfferDto {
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  reason?: string;
}

export class ListRealEstateOffersQueryDto {
  @IsOptional()
  @IsEnum(RealEstateOfferType)
  offerType?: RealEstateOfferType;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  status?: string;

  @IsOptional()
  @IsUUID()
  listingId?: string;

  @IsOptional()
  @IsUUID()
  userId?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  search?: string;

  @IsOptional()
  @Type(() => Boolean)
  @IsBoolean()
  expiredOnly?: boolean;

  @IsOptional()
  @Type(() => Boolean)
  @IsBoolean()
  disputedOnly?: boolean;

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

export class UpdateRealEstateOfferPolicyDto {
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(720)
  defaultExpiryHours?: number;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(168)
  minExpiryHours?: number;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(12)
  @Max(2160)
  maxExpiryHours?: number;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(50)
  maxCounterRounds?: number;

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(200)
  maxActiveOffersPerListing?: number;

  @IsOptional()
  @Type(() => Boolean)
  @IsBoolean()
  allowSimultaneousOffers?: boolean;
}
