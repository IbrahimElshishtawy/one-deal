import { Controller, Get } from '@nestjs/common';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import { ElectronicsDecorConfigService } from './electronics-decor-config.service';

@ApiTags('Marketplace — Electronics & Home Decor')
@Controller('marketplace/electronics-decor')
export class PublicElectronicsDecorController {
  constructor(
    private readonly configService: ElectronicsDecorConfigService,
  ) {}

  @Get('config')
  @ApiOperation({
    summary:
      'Get active Electronics & Home Decor marketplace configuration (quick categories, home sections, policies, commercial settings, feature flags)',
  })
  getPublicConfig() {
    return this.configService.getConfig();
  }
}
