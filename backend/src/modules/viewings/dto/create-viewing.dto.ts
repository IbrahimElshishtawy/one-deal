import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsEnum,
  IsInt,
  IsOptional,
  IsString,
  IsUrl,
  IsUUID,
  Matches,
  Max,
  MaxLength,
  Min,
  MinLength,
} from 'class-validator';
import { PropertyViewingType } from '../viewings.enums';

export class CreateViewingDto {
  @ApiProperty({ format: 'uuid', description: 'Published real estate listing ID' })
  @IsUUID()
  propertyId!: string;

  @ApiProperty({ example: 'معاينة مفتوحة لشقة بالتجمع الخامس', maxLength: 200 })
  @IsString()
  @MinLength(3)
  @MaxLength(200)
  title!: string;

  @ApiPropertyOptional({ maxLength: 2000 })
  @IsOptional()
  @IsString()
  @MaxLength(2000)
  description?: string;

  @ApiProperty({ enum: PropertyViewingType, example: PropertyViewingType.PHYSICAL })
  @IsEnum(PropertyViewingType)
  viewingType!: PropertyViewingType;

  @ApiProperty({ example: '2026-12-20', description: 'YYYY-MM-DD' })
  @IsString()
  @Matches(/^\d{4}-\d{2}-\d{2}$/, {
    message: 'scheduledDate must be in YYYY-MM-DD format',
  })
  scheduledDate!: string;

  @ApiProperty({ example: '14:00', description: 'HH:mm (24h)' })
  @IsString()
  @Matches(/^([01]\d|2[0-3]):[0-5]\d$/, {
    message: 'startTime must be in HH:mm 24-hour format',
  })
  startTime!: string;

  @ApiProperty({ example: '15:30', description: 'HH:mm (24h)' })
  @IsString()
  @Matches(/^([01]\d|2[0-3]):[0-5]\d$/, {
    message: 'endTime must be in HH:mm 24-hour format',
  })
  endTime!: string;

  @ApiPropertyOptional({
    example: 'التجمع الخامس - شارع التسعين الجنوبي',
    maxLength: 300,
  })
  @IsOptional()
  @IsString()
  @MaxLength(300)
  location?: string;

  @ApiPropertyOptional({
    description: 'External meeting or virtual tour HTTPS URL (for LIVE_VIDEO / VIRTUAL_TOUR)',
    maxLength: 500,
  })
  @IsOptional()
  @IsUrl({ protocols: ['https'], require_protocol: true })
  @MaxLength(500)
  meetingUrl?: string;

  @ApiPropertyOptional({ maxLength: 1000 })
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  meetingInstructions?: string;

  @ApiProperty({ example: 10, minimum: 1, maximum: 200 })
  @IsInt()
  @Min(1)
  @Max(200)
  capacity!: number;
}
