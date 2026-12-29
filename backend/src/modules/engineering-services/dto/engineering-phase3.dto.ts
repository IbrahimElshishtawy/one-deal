import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  IsArray,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
} from 'class-validator';

export class ListEngineeringTransactionsQueryDto {
  @ApiPropertyOptional({
    enum: [
      'all',
      'pending',
      'quoted',
      'negotiating',
      'awaiting_agreement',
      'in_progress',
      'completed',
      'cancelled',
      'disputed',
    ],
    default: 'all',
  })
  @IsOptional()
  @IsIn([
    'all',
    'pending',
    'quoted',
    'negotiating',
    'awaiting_agreement',
    'in_progress',
    'completed',
    'cancelled',
    'disputed',
  ])
  statusBucket?: string = 'all';

  @ApiPropertyOptional({ default: 1, minimum: 1 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  page?: number = 1;

  @ApiPropertyOptional({ default: 20, minimum: 1, maximum: 50 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(50)
  limit?: number = 20;
}

export class ListEngineeringDocumentsQueryDto {
  @ApiPropertyOptional({
    enum: ['all', 'agreement', 'quote', 'payment'],
    default: 'all',
  })
  @IsOptional()
  @IsIn(['all', 'agreement', 'quote', 'payment'])
  category?: 'all' | 'agreement' | 'quote' | 'payment' = 'all';

  @ApiPropertyOptional({ maxLength: 100 })
  @IsOptional()
  @IsString()
  @MaxLength(100)
  search?: string;

  @ApiPropertyOptional({ default: 1, minimum: 1 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  page?: number = 1;

  @ApiPropertyOptional({ default: 20, minimum: 1, maximum: 50 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(50)
  limit?: number = 20;
}

export class EngineeringCompareDto {
  @ApiProperty({ enum: ['services', 'providers', 'offers'] })
  @IsIn(['services', 'providers', 'offers'])
  targetType!: 'services' | 'providers' | 'offers';

  @ApiProperty({ type: [String], minItems: 2, maxItems: 4 })
  @IsArray()
  @ArrayMinSize(2)
  @ArrayMaxSize(4)
  @IsUUID('4', { each: true })
  ids!: string[];
}

export class SubmitEngineeringReviewDto {
  @ApiProperty({ format: 'uuid' })
  @IsUUID('4')
  transactionId!: string;

  @ApiProperty({ minimum: 1, maximum: 5 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(5)
  rating!: number;

  @ApiPropertyOptional({ maxLength: 1500 })
  @IsOptional()
  @IsString()
  @MaxLength(1500)
  comment?: string;
}
