import { Type } from 'class-transformer';
import {
  IsDateString,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
  MinLength,
} from 'class-validator';

export class ListCommerceTransactionsQueryDto {
  @IsOptional()
  @IsString()
  @MaxLength(120)
  q?: string;

  @IsOptional()
  @IsUUID()
  transactionId?: string;

  @IsOptional()
  @IsUUID()
  buyerUserId?: string;

  @IsOptional()
  @IsUUID()
  sellerAccountId?: string;

  @IsOptional()
  @IsUUID()
  listingId?: string;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  transactionType?: string;

  @IsOptional()
  @IsString()
  @MaxLength(40)
  status?: string;

  @IsOptional()
  @IsDateString()
  from?: string;

  @IsOptional()
  @IsDateString()
  to?: string;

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

export class AdminCommerceActionDto {
  @IsString()
  @IsIn(['HOLD', 'RELEASE_HOLD', 'MARK_DISPUTED', 'RESOLVE_DISPUTE', 'ADD_NOTE'])
  action!: 'HOLD' | 'RELEASE_HOLD' | 'MARK_DISPUTED' | 'RESOLVE_DISPUTE' | 'ADD_NOTE';

  @IsString()
  @MinLength(5)
  @MaxLength(500)
  reason!: string;
}
