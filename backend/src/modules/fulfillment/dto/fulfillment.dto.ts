import {
  IsArray,
  IsDateString,
  IsEnum,
  IsIn,
  IsNotEmpty,
  IsNumber,
  IsObject,
  IsOptional,
  IsString,
  MaxLength,
  Min,
  ValidateNested,
} from 'class-validator';
import { Type } from 'class-transformer';
import { TransactionFulfillmentStatus } from '@prisma/client';

export class CreateFulfillmentDto {
  @IsOptional()
  @IsIn(['SHIPPING', 'PICKUP', 'SERVICE_HANDOVER', 'PARTIAL_SUPPLY'])
  fulfillmentType?: 'SHIPPING' | 'PICKUP' | 'SERVICE_HANDOVER' | 'PARTIAL_SUPPLY';

  @IsOptional()
  @IsObject()
  shippingAddressSnapshot?: Record<string, unknown>;

  @IsOptional()
  @IsDateString()
  estimatedDeliveryDate?: string;

  @IsOptional()
  @IsString()
  notes?: string;
}

export class ShipmentItemInputDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(200)
  name!: string;

  @IsNumber()
  @Min(0.001)
  quantity!: number;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  unit?: string;
}

export class CreateShipmentDto {
  @IsOptional()
  @IsString()
  @MaxLength(100)
  carrierName?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  trackingNumber?: string;

  @IsOptional()
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => ShipmentItemInputDto)
  items?: ShipmentItemInputDto[];
}

export class UpdateShipmentStatusDto {
  @IsEnum(TransactionFulfillmentStatus)
  status!: TransactionFulfillmentStatus;

  @IsOptional()
  @IsString()
  @MaxLength(200)
  location?: string;

  @IsOptional()
  @IsString()
  description?: string;

  @IsOptional()
  @IsString()
  @MaxLength(140)
  externalEventId?: string;
}
