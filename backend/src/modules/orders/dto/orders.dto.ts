import {
  IsArray,
  IsEnum,
  IsIn,
  IsNotEmpty,
  IsNumber,
  IsOptional,
  IsString,
  IsUUID,
  MaxLength,
  Min,
  ValidateNested,
} from 'class-validator';
import { Type } from 'class-transformer';
import {
  OrderPaymentMethod,
  OrderStatus,
  ShipmentStatus,
  ShippingOwner,
  ShippingPricingStrategy,
} from '@prisma/client';

export class CheckoutAddressDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(150)
  recipientName!: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(30)
  recipientPhone!: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(100)
  governorate!: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(100)
  city!: string;

  @IsOptional()
  @IsString()
  @MaxLength(100)
  area?: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(300)
  streetAddress!: string;

  @IsOptional()
  @IsString()
  @MaxLength(50)
  building?: string;

  @IsOptional()
  @IsString()
  @MaxLength(30)
  floor?: string;

  @IsOptional()
  @IsString()
  @MaxLength(30)
  apartment?: string;

  @IsOptional()
  @IsString()
  @MaxLength(20)
  postalCode?: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  notes?: string;
}

export class CreateCheckoutDto {
  @IsUUID()
  sellerAccountId!: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(128)
  idempotencyKey!: string;

  @IsEnum(OrderPaymentMethod)
  paymentMethod!: OrderPaymentMethod;

  @IsOptional()
  @IsEnum(ShippingOwner)
  shippingOwner?: ShippingOwner;

  @IsOptional()
  @IsEnum(ShippingPricingStrategy)
  shippingStrategy?: ShippingPricingStrategy;

  @ValidateNested()
  @Type(() => CheckoutAddressDto)
  address!: CheckoutAddressDto;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  notes?: string;
}

export class TransitionOrderStatusDto {
  @IsEnum(OrderStatus)
  toStatus!: OrderStatus;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  reason?: string;
}

export class RequestOrderCancellationDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(500)
  reason!: string;
}

export class SubmitTransferProofDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(500)
  transferProofStorageKey!: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  transferReference?: string;
}

export class ReviewTransferPaymentDto {
  @IsEnum(['APPROVE', 'REJECT'] as const)
  decision!: 'APPROVE' | 'REJECT';

  @IsOptional()
  @IsString()
  @MaxLength(500)
  note?: string;
}

export class AdminHoldOrderDto {
  @IsNotEmpty()
  isHeld!: boolean;

  @IsString()
  @IsNotEmpty()
  @MaxLength(500)
  reason!: string;
}

export class AdminCancelOrderDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(500)
  reason!: string;
}

export class CalculateShippingQuoteDto {
  @IsEnum(ShippingOwner)
  shippingOwner!: ShippingOwner;

  @IsEnum(ShippingPricingStrategy)
  pricingStrategy!: ShippingPricingStrategy;

  @IsString()
  @IsNotEmpty()
  @MaxLength(100)
  governorate!: string;

  @IsOptional()
  @IsNumber()
  @Min(0)
  weightKg?: number;

  @IsOptional()
  @IsNumber()
  @Min(0)
  baseFixedFee?: number;
}

export class AddShipmentEventDto {
  @IsEnum(ShipmentStatus)
  status!: ShipmentStatus;

  @IsString()
  @IsNotEmpty()
  @MaxLength(500)
  description!: string;

  @IsOptional()
  @IsString()
  @MaxLength(150)
  location?: string;

  @IsOptional()
  @IsString()
  @MaxLength(100)
  carrierName?: string;

  @IsOptional()
  @IsString()
  @MaxLength(120)
  trackingNumber?: string;
}

export class AdminRefundPaymentDto {
  @IsNumber()
  @Min(0.01)
  amount!: number;

  @IsString()
  @IsNotEmpty()
  @MaxLength(500)
  reason!: string;

  @IsOptional()
  @IsString()
  @MaxLength(128)
  idempotencyKey?: string;

  @IsOptional()
  @IsString()
  @MaxLength(3)
  currency?: string;
}

export class ConfirmCodCollectionDto {
  @IsOptional()
  @IsString()
  @MaxLength(500)
  note?: string;
}

export class DecideCancellationRequestDto {
  @IsEnum(['APPROVE', 'REJECT'] as const)
  decision!: 'APPROVE' | 'REJECT';

  @IsOptional()
  @IsString()
  @MaxLength(500)
  note?: string;
}

export class InitiateOrderGatewayPaymentDto {
  @IsOptional()
  @IsArray()
  @IsIn(['CARD', 'WALLET'], { each: true })
  methods?: ('CARD' | 'WALLET')[];

  @IsOptional()
  @IsIn(['CARD', 'WALLET'])
  paymentMethod?: 'CARD' | 'WALLET';

  @IsOptional()
  @IsString()
  @MaxLength(500)
  notificationUrl?: string;

  @IsOptional()
  @IsString()
  @MaxLength(500)
  redirectionUrl?: string;
}
