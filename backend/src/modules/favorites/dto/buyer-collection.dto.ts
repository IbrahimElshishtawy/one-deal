import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsInt,
  IsOptional,
  IsString,
  IsUUID,
  Matches,
  Max,
  MaxLength,
  Min,
  MinLength,
  ValidateIf,
} from 'class-validator';

export class GetCollectionsQueryDto {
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

export class CreateCollectionDto {
  @ApiProperty({
    description: 'Collection display name (1-100 chars)',
    example: 'شقق التجمع الخامس',
  })
  @IsString()
  @MinLength(1)
  @MaxLength(100)
  name!: string;

  @ApiPropertyOptional({
    description: 'Optional collection description',
    maxLength: 240,
  })
  @IsOptional()
  @IsString()
  @MaxLength(240)
  description?: string;

  @ApiPropertyOptional({
    description: 'Optional accent color hex (e.g. #2563EB)',
    example: '#2563EB',
  })
  @IsOptional()
  @IsString()
  @MaxLength(16)
  @Matches(/^#[0-9A-Fa-f]{6}$/, {
    message: 'colorHex must be a valid 6-digit hex color (e.g. #2563EB)',
  })
  colorHex?: string;
}

export class UpdateCollectionDto {
  @ApiPropertyOptional({
    description: 'Updated collection display name (1-100 chars)',
  })
  @IsOptional()
  @IsString()
  @MinLength(1)
  @MaxLength(100)
  name?: string;

  @ApiPropertyOptional({
    description: 'Updated description (or null to clear)',
    nullable: true,
    maxLength: 240,
  })
  @IsOptional()
  @ValidateIf((_, value) => value !== null)
  @IsString()
  @MaxLength(240)
  description?: string | null;

  @ApiPropertyOptional({
    description: 'Updated accent color hex (or null to clear)',
    nullable: true,
  })
  @IsOptional()
  @ValidateIf((_, value) => value !== null)
  @IsString()
  @MaxLength(16)
  @Matches(/^#[0-9A-Fa-f]{6}$/, {
    message: 'colorHex must be a valid 6-digit hex color (e.g. #2563EB)',
  })
  colorHex?: string | null;
}

export class CollectionItemDto {
  @ApiProperty({
    description: 'UUID of the listing to add to the collection',
  })
  @IsUUID()
  listingId!: string;
}
