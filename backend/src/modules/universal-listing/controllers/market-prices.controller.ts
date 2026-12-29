import { Body, Controller, Get, Put, Query, UseGuards } from '@nestjs/common';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import {
  IsArray,
  IsNumber,
  IsOptional,
  IsString,
  MaxLength,
  Min,
  ValidateNested,
} from 'class-validator';
import { Type } from 'class-transformer';
import { AdminJwtAuthGuard } from '../../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../../admin-auth/guards/permissions.guard';
import {
  CurrentStaff,
  Permissions,
} from '../../admin-auth/decorators/permissions.decorator';
import { MarketPricesService } from '../services/market-prices.service';

export class MarketPriceItemDto {
  @IsString()
  @MaxLength(64)
  key!: string;

  @IsString()
  @MaxLength(120)
  nameAr!: string;

  @IsString()
  @MaxLength(120)
  nameEn!: string;

  @IsNumber()
  @Min(0)
  price!: number;

  @IsString()
  @MaxLength(40)
  unitAr!: string;

  @IsString()
  @MaxLength(40)
  unitEn!: string;

  @IsOptional()
  @IsString()
  @MaxLength(8)
  currency?: string;

  @IsOptional()
  @IsNumber()
  changePercent?: number;
}

export class UpdateMarketPricesDto {
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => MarketPriceItemDto)
  items!: MarketPriceItemDto[];
}

@ApiTags('Market Prices')
@Controller()
export class MarketPricesController {
  constructor(private readonly marketPrices: MarketPricesService) {}

  @Get('market-prices/building-materials')
  @ApiOperation({ summary: 'Get live daily building materials market prices' })
  getBuildingMaterialsPrices() {
    return this.marketPrices.getBuildingMaterialsPrices();
  }

  @Get('market-prices/building-materials/history')
  @ApiOperation({
    summary: 'Get historical snapshots of building materials market prices',
  })
  getBuildingMaterialsPriceHistory(@Query('key') key?: string) {
    return this.marketPrices.getBuildingMaterialsPriceHistory(key);
  }

  @Put('admin/market-prices/building-materials')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('listing_configuration.manage')
  @ApiOperation({
    summary:
      'Update daily building materials market prices and sync linked variable-priced listings',
  })
  updateBuildingMaterialsPrices(
    @Body() dto: UpdateMarketPricesDto,
    @CurrentStaff() staff: { id: string },
  ) {
    return this.marketPrices.updateBuildingMaterialsPrices(dto.items, staff.id);
  }
}
