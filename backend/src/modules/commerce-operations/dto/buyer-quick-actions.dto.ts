import {
  IsArray,
  IsEnum,
  IsInt,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
} from 'class-validator';
import { OrderReturnStatus } from '@prisma/client';

export class ClaimWarrantyDto {
  @IsString()
  @MaxLength(2000)
  issueDescription!: string;

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  attachments?: string[];
}

export class CreateReturnRequestDto {
  @IsUUID()
  orderId!: string;

  @IsUUID()
  orderItemId!: string;

  @IsInt()
  @Min(1)
  @Max(100)
  quantity!: number;

  @IsString()
  @MaxLength(60)
  reasonCode!: string;

  @IsString()
  @MaxLength(2000)
  description!: string;

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  evidenceUrls?: string[];

  @IsOptional()
  @IsString()
  @MaxLength(60)
  pickupMethod?: string;

  @IsString()
  @MaxLength(128)
  idempotencyKey!: string;
}

export class TransitionReturnDto {
  @IsEnum(OrderReturnStatus)
  toStatus!: OrderReturnStatus;

  @IsInt()
  @Min(1)
  expectedVersion!: number;

  @IsOptional()
  @IsString()
  @MaxLength(1000)
  note?: string;
}

export class TrackRecentlyViewedDto {
  @IsUUID()
  listingId!: string;
}

export class CreateAppliancesSupportTicketDto {
  @IsString()
  @MaxLength(200)
  subject!: string;

  @IsString()
  @MaxLength(3000)
  description!: string;

  @IsString()
  @MaxLength(50)
  issueType!: string;

  @IsOptional()
  @IsUUID()
  relatedOrderId?: string;

  @IsOptional()
  @IsUUID()
  relatedListingId?: string;

  @IsOptional()
  @IsUUID()
  relatedWarrantyId?: string;

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  attachments?: string[];
}

export class ReplySupportTicketDto {
  @IsString()
  @MaxLength(2000)
  message!: string;

  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  attachments?: string[];
}
