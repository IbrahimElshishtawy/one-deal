import { ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { IsIn, IsInt, IsOptional, IsString, Max, MaxLength, Min } from 'class-validator';

export type EngineeringFavoritesTab = 'services' | 'engineers' | 'offices';

export class ListEngineeringFavoritesQueryDto {
  @ApiPropertyOptional({
    enum: ['services', 'engineers', 'offices'],
    default: 'services',
  })
  @IsOptional()
  @IsIn(['services', 'engineers', 'offices'])
  tab?: EngineeringFavoritesTab = 'services';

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
