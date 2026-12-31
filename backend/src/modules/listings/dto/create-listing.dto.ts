import {
  IsNotEmpty,
  IsString,
  Matches,
  MinLength,
  MaxLength,
  IsNumber,
  Min,
  IsUUID,
  IsInt,
  IsEnum,
  IsOptional,
  IsObject,
  IsArray,
  IsBoolean,
  ArrayMaxSize,
  Max,
} from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  ListingCondition,
  ListingKind,
} from '../../../core/enums/domain.enums';

export class CreateListingDto {
  @ApiProperty({ example: 'cat-uuid-here' })
  @IsNotEmpty()
  @IsUUID()
  categoryId!: string;

  @ApiProperty({ example: 1 })
  @IsNotEmpty()
  @IsInt()
  cityId!: number;

  @ApiProperty({ example: 'هيونداي إلنترا 2021 بحالة الزيرو فابريكا بالكامل' })
  @IsNotEmpty()
  @IsString()
  @MinLength(10, { message: 'Title must be at least 10 characters' })
  @MaxLength(180, { message: 'Title cannot exceed 180 characters' })
  title!: string;

  @ApiProperty({
    example:
      'سيارة هيونداي إلنترا موديل 2021 فئة تانية عداد 45000 كم بدون أي دهانات...',
  })
  @IsNotEmpty()
  @IsString()
  @MinLength(20, { message: 'Description must be at least 20 characters' })
  @MaxLength(4000, { message: 'Description cannot exceed 4000 characters' })
  description!: string;

  @ApiProperty({ example: 750000 })
  @IsNotEmpty()
  @IsNumber()
  @Min(0, { message: 'Price must be greater than or equal to 0' })
  price!: number;

  @ApiPropertyOptional({ example: 1, default: 1 })
  @IsOptional()
  @IsInt()
  @Min(1, { message: 'availableQuantity must be at least 1' })
  @Max(100000)
  availableQuantity?: number;

  @ApiPropertyOptional({
    enum: ListingCondition,
    default: ListingCondition.USED,
  })
  @IsOptional()
  @IsEnum(ListingCondition)
  condition?: ListingCondition;

  @ApiPropertyOptional({
    example: { year: 2021, make: 'Hyundai', transmission: 'Automatic' },
  })
  @IsOptional()
  @IsObject()
  attributes?: Record<string, unknown>;

  @ApiPropertyOptional({
    enum: ListingKind,
    example: ListingKind.SALE,
    description: 'Advertisement type (must be compatible with the selected category)',
  })
  @IsOptional()
  @IsEnum(ListingKind)
  listingKind?: ListingKind;

  @ApiPropertyOptional({
    default: false,
    description:
      'If true, saves the listing as a Draft (unpublished). If false, submits for mandatory administrator review (Pending Review, unpublished).',
  })
  @IsOptional()
  @IsBoolean()
  saveAsDraft?: boolean;

  @ApiPropertyOptional({
    example: [
      'uploads/images/2026-10/user-1/img1.jpg',
      'uploads/images/2026-10/user-1/img2.jpg',
    ],
    description:
      'Array of storage keys returned from media upload endpoint (required when submitting for review; 0-10 items)',
  })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(10, { message: 'Maximum 10 images allowed' })
  @IsString({ each: true })
  mediaKeys?: string[];

  @ApiPropertyOptional({ example: 'stream-uid-here' })
  @IsOptional()
  @IsString()
  @Matches(/^[a-zA-Z0-9_-]{6,128}$/, {
    message: 'videoStreamUid must be a valid Cloudflare Stream UID',
  })
  videoStreamUid?: string;

  // ─── Unified Structured Location Fields ───────────────────────────────────
  @ApiPropertyOptional({ example: 'Egypt' })
  @IsOptional()
  @IsString()
  @MaxLength(80)
  country?: string;

  @ApiPropertyOptional({ example: 'Cairo' })
  @IsOptional()
  @IsString()
  @MaxLength(120)
  governorate?: string;

  @ApiPropertyOptional({ example: 'New Cairo' })
  @IsOptional()
  @IsString()
  @MaxLength(120)
  city?: string;

  @ApiPropertyOptional({ example: 'Fifth Settlement' })
  @IsOptional()
  @IsString()
  @MaxLength(120)
  district?: string;

  @ApiPropertyOptional({ example: '90th Street' })
  @IsOptional()
  @IsString()
  @MaxLength(255)
  street?: string;

  @ApiPropertyOptional({ example: '90th Street, Fifth Settlement, New Cairo, Egypt' })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  fullAddress?: string;

  @ApiPropertyOptional({ example: 30.0292 })
  @IsOptional()
  @IsNumber()
  @Min(-90)
  @Max(90)
  latitude?: number;

  @ApiPropertyOptional({ example: 31.4913 })
  @IsOptional()
  @IsNumber()
  @Min(-180)
  @Max(180)
  longitude?: number;

  @ApiPropertyOptional({ example: 'osm-node-123456' })
  @IsOptional()
  @IsString()
  @MaxLength(200)
  placeId?: string;
}
