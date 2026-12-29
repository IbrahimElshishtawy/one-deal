import { ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  IsArray,
  IsInt,
  IsObject,
  IsOptional,
  IsString,
  Max,
  Min,
} from 'class-validator';

export class UpdateEngineeringPreferencesDto {
  @ApiPropertyOptional({ type: [String] })
  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  preferredSpecialties?: string[];

  @ApiPropertyOptional({ type: [String] })
  @IsOptional()
  @IsArray()
  @IsString({ each: true })
  preferredServiceTypes?: string[];

  @ApiPropertyOptional({ minimum: 1, maximum: 500 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(500)
  searchRadiusKm?: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsObject()
  providerVisibility?: Record<string, any>;

  @ApiPropertyOptional()
  @IsOptional()
  @IsObject()
  contactPrefs?: Record<string, any>;

  @ApiPropertyOptional()
  @IsOptional()
  @IsObject()
  privacyPrefs?: Record<string, any>;

  @ApiPropertyOptional()
  @IsOptional()
  @IsObject()
  notificationPrefs?: Record<string, any>;
}
