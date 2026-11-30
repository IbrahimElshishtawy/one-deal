import {
  IsNotEmpty,
  IsString,
  IsOptional,
  IsUUID,
  IsInt,
  IsBoolean,
  Min,
  Matches,
} from 'class-validator';
import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';

export class ConfirmUploadDto {
  @ApiProperty({
    example: 'uploads/images/2026-11/user-id/abc-123.jpg',
    description: 'Storage key returned by presigned upload URL endpoint',
  })
  @IsNotEmpty()
  @IsString()
  storageKey!: string;

  @ApiPropertyOptional({
    example: 'listing-uuid-here',
    description: 'Listing UUID to immediately attach the media to',
  })
  @IsOptional()
  @IsUUID()
  listingId?: string;

  @ApiPropertyOptional({
    example: 0,
    description: 'Sort order of image',
  })
  @IsOptional()
  @IsInt()
  sortOrder?: number;

  @ApiPropertyOptional({
    example: true,
    description: 'Whether this image is primary for the listing',
  })
  @IsOptional()
  @IsBoolean()
  isPrimary?: boolean;

  @ApiPropertyOptional({
    example: 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
    description: 'Optional SHA-256 hex checksum for upload integrity verification',
  })
  @IsOptional()
  @IsString()
  @Matches(/^[a-fA-F0-9]{64}$/, {
    message: 'sha256Checksum must be a 64-character hex SHA-256 digest',
  })
  sha256Checksum?: string;

  @ApiPropertyOptional({
    example: 4200000,
    description: 'Original uncompressed file size in bytes (for analytics)',
  })
  @IsOptional()
  @IsInt()
  @Min(0)
  originalSizeBytes?: number;

  @ApiPropertyOptional({
    example: 320000,
    description: 'Compressed file size in bytes (for analytics)',
  })
  @IsOptional()
  @IsInt()
  @Min(0)
  compressedSizeBytes?: number;
}
