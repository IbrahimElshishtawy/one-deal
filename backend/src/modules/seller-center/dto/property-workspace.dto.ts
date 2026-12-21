import {
  IsBoolean,
  IsIn,
  IsInt,
  IsNumber,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
  MinLength,
} from 'class-validator';
import { Type } from 'class-transformer';

export class PropertyInterestedQueryDto {
  @IsOptional()
  @IsIn(['all', 'favorites', 'inquiries', 'viewings'])
  section?: 'all' | 'favorites' | 'inquiries' | 'viewings' = 'all';

  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(50)
  limit?: number = 20;

  @IsOptional()
  @IsString()
  cursor?: string;
}

export class PropertyOutreachDto {
  @IsUUID()
  buyerUserId!: string;

  @IsString()
  @MinLength(5)
  @MaxLength(1000)
  message!: string;

  @IsOptional()
  @Type(() => Number)
  @IsNumber()
  @Min(0)
  offerPrice?: number;

  @IsOptional()
  @IsString()
  @MaxLength(100)
  idempotencyKey?: string;
}

export class ClosePropertyDealDto {
  @IsIn(['sale', 'rent'])
  dealType!: 'sale' | 'rent';

  @IsBoolean()
  viaDealOne!: boolean;

  @Type(() => Number)
  @IsNumber()
  @Min(0)
  finalPrice!: number;

  @IsOptional()
  @IsUUID()
  buyerUserId?: string;

  @IsOptional()
  @IsString()
  @MaxLength(150)
  buyerName?: string;

  @IsOptional()
  @IsString()
  @MaxLength(1000)
  notes?: string;

  @IsOptional()
  @IsString()
  @MaxLength(100)
  idempotencyKey?: string;
}
