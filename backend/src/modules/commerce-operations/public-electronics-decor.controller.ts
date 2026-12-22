import { Controller, Get, Param, Query } from '@nestjs/common';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import { ElectronicsDecorConfigService } from './electronics-decor-config.service';
import { ShopTheLookService } from './shop-the-look.service';

@ApiTags('Marketplace — Electronics & Home Decor')
@Controller('marketplace/electronics-decor')
export class PublicElectronicsDecorController {
  constructor(
    private readonly configService: ElectronicsDecorConfigService,
    private readonly shopTheLookService: ShopTheLookService,
  ) {}

  @Get('config')
  @ApiOperation({
    summary:
      'Get active Electronics & Home Decor marketplace configuration (quick categories, home sections, policies, commercial settings, feature flags)',
  })
  getPublicConfig() {
    return this.configService.getConfig();
  }

  @Get('looks')
  @ApiOperation({
    summary: 'List published Shop The Look designs with live product availability',
  })
  listPublishedLooks(
    @Query('roomSlug') roomSlug?: string,
    @Query('limit') limit?: string,
  ) {
    return this.shopTheLookService.listPublishedLooks({
      roomSlug,
      limit: limit ? Number(limit) : undefined,
    });
  }

  @Get('looks/:id')
  @ApiOperation({
    summary: 'Get a single published Shop The Look design by ID',
  })
  getPublishedLook(@Param('id') id: string) {
    return this.shopTheLookService.getPublishedLookById(id);
  }
}
