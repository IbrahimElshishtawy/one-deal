import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  ArrayMinSize,
  IsArray,
  IsEnum,
  IsNotEmpty,
  IsOptional,
  IsString,
  IsUUID,
  MaxLength,
} from 'class-validator';
import {
  MarketplaceSection,
  SellerCategoryPermissionStatus,
} from '../../../core/enums/domain.enums';

export class RequestCategoryPermissionsDto {
  @ApiProperty({
    enum: MarketplaceSection,
    isArray: true,
    example: [MarketplaceSection.REAL_ESTATE, MarketplaceSection.CARS],
  })
  @IsArray()
  @ArrayMinSize(1)
  @IsEnum(MarketplaceSection, { each: true })
  categories!: MarketplaceSection[];

  @ApiPropertyOptional({
    example: 'Expanding our real-estate brokerage to automotive listings',
  })
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  notes?: string;
}

export class AdminCategoryPermissionDecisionDto {
  @ApiPropertyOptional({
    example: 'Documents verified for Real Estate section',
  })
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  notes?: string;
}

export class AdminRejectOrSuspendCategoryPermissionDto {
  @ApiProperty({
    example: 'Missing required commercial license for building materials',
  })
  @IsNotEmpty()
  @IsString()
  @MaxLength(1000)
  reason!: string;

  @ApiPropertyOptional({ example: 'Internal moderation note' })
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  notes?: string;
}

export class AdminListCategoryPermissionsQueryDto {
  @ApiPropertyOptional({ enum: SellerCategoryPermissionStatus })
  @IsOptional()
  @IsEnum(SellerCategoryPermissionStatus)
  status?: SellerCategoryPermissionStatus;

  @ApiPropertyOptional({ enum: MarketplaceSection })
  @IsOptional()
  @IsEnum(MarketplaceSection)
  categorySlug?: MarketplaceSection;

  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID()
  accountId?: string;
}
