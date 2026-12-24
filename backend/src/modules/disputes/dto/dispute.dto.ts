import {
  IsBoolean,
  IsIn,
  IsNotEmpty,
  IsOptional,
  IsString,
  IsUUID,
  MaxLength,
  MinLength,
} from 'class-validator';

export class OpenDisputeDto {
  @IsIn(['NON_DELIVERY', 'QUALITY', 'PAYMENT', 'CANCELLATION', 'OTHER'])
  category!: 'NON_DELIVERY' | 'QUALITY' | 'PAYMENT' | 'CANCELLATION' | 'OTHER';

  @IsString()
  @IsNotEmpty()
  @MinLength(10)
  reason!: string;
}

export class AddDisputeEvidenceDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(300)
  mediaKey!: string;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  mimeType?: string;

  @IsOptional()
  @IsString()
  description?: string;
}

export class AddDisputeMessageDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(4000)
  body!: string;
}

export class AssignDisputeDto {
  @IsUUID()
  staffId!: string;
}

export class ResolveDisputeDto {
  @IsIn(['FAVOR_BUYER', 'FAVOR_SELLER', 'SPLIT', 'NO_ACTION'])
  decision!: 'FAVOR_BUYER' | 'FAVOR_SELLER' | 'SPLIT' | 'NO_ACTION';

  @IsString()
  @IsNotEmpty()
  @MinLength(10)
  resolutionNotes!: string;

  @IsOptional()
  @IsBoolean()
  refundRecommended?: boolean;
}
