import {
  IsArray,
  IsIn,
  IsNotEmpty,
  IsNumber,
  IsOptional,
  IsString,
  IsUrl,
  MaxLength,
  Min,
  MinLength,
} from 'class-validator';

export class CreatePaymentIntentDto {
  @IsOptional()
  @IsIn(['IN_APP', 'EXTERNAL'])
  paymentMode?: 'IN_APP' | 'EXTERNAL';

  @IsOptional()
  @IsString()
  @MaxLength(40)
  provider?: string;

  @IsOptional()
  @IsArray()
  @IsIn(['CARD', 'WALLET'], { each: true })
  methods?: ('CARD' | 'WALLET')[];

  @IsOptional()
  @IsIn(['CARD', 'WALLET'])
  paymentMethod?: 'CARD' | 'WALLET';

  @IsOptional()
  @IsUrl({ require_tld: false })
  notificationUrl?: string;

  @IsOptional()
  @IsUrl({ require_tld: false })
  redirectionUrl?: string;
}

export class RequestRefundDto {
  @IsOptional()
  @IsNumber()
  @Min(0.01)
  amount?: number;

  @IsString()
  @IsNotEmpty()
  @MinLength(5)
  reason!: string;
}

export class TransactionPaymentWebhookDto {
  @IsString()
  @IsNotEmpty()
  providerEventId!: string;

  @IsString()
  @IsNotEmpty()
  providerIntentId!: string;

  @IsIn(['SUCCEEDED', 'FAILED', 'EXPIRED', 'PROCESSING'])
  outcome!: 'SUCCEEDED' | 'FAILED' | 'EXPIRED' | 'PROCESSING';

  @IsString()
  @IsNotEmpty()
  amount!: string;

  @IsString()
  @IsNotEmpty()
  currency!: string;

  @IsOptional()
  @IsString()
  failureReason?: string;
}

export interface TransactionPaymentWebhookPayload {
  providerEventId?: string;
  providerIntentId?: string;
  outcome?: 'SUCCEEDED' | 'FAILED' | 'EXPIRED' | 'PROCESSING';
  amount?: string;
  currency?: string;
  failureReason?: string;
  type?: string;
  obj?: Record<string, any>;
}
