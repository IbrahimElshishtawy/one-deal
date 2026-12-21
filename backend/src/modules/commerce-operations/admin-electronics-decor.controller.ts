import {
  Body,
  Controller,
  ForbiddenException,
  Get,
  Headers,
  Put,
  UseGuards,
} from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  CurrentStaff,
  Permissions,
} from '../admin-auth/decorators/permissions.decorator';
import { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';
import { ElectronicsDecorConfigService } from './electronics-decor-config.service';
import { ElectronicsDecorConfig } from './electronics-decor-config.types';

@ApiTags('Admin — Electronics & Home Decor')
@Controller('admin/marketplace/electronics-decor')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
export class AdminElectronicsDecorController {
  constructor(
    private readonly configService: ElectronicsDecorConfigService,
  ) {}

  @Get('config')
  @Permissions('settings.read')
  getConfig() {
    return this.configService.getAdminConfigWithHistory();
  }

  @Put('config')
  @Permissions('settings.update')
  updateConfig(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Body() body: Partial<ElectronicsDecorConfig>,
    @Headers('x-request-id') requestId?: string,
  ) {
    if (!staff?.staffId) {
      throw new ForbiddenException('Authenticated staff identity is required');
    }
    return this.configService.updateConfig(staff.staffId, body, requestId);
  }

  @Get('overview')
  @Permissions('settings.read')
  getOverview() {
    return this.configService.getAdminOverview();
  }
}
