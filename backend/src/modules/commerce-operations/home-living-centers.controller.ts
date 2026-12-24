import {
  Controller,
  Get,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import { AnyPermissions } from '../admin-auth/decorators/permissions.decorator';
import { HomeLivingCentersService } from './home-living-centers.service';

@ApiTags('Home & Living — Buyer & Seller Centers')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller('marketplace/electronics-decor')
export class HomeLivingCentersController {
  constructor(private readonly centersService: HomeLivingCentersService) {}

  @Get('buyer-center/summary')
  @ApiOperation({ summary: 'Get real Home & Living summary for authenticated buyer' })
  getBuyerSummary(@CurrentUser() user: AuthenticatedUser) {
    return this.centersService.getBuyerCenterSummary(user.id);
  }

  @Get('seller-center/summary')
  @ApiOperation({
    summary: 'Get real Home & Living summary scoped to an owned Business ID',
  })
  getSellerSummary(
    @CurrentUser() user: AuthenticatedUser,
    @Query('businessId') businessId: string,
  ) {
    return this.centersService.getSellerBusinessSummary(user.id, businessId);
  }
}

@ApiTags('Admin — Home & Living Ecosystem Overview')
@Controller('admin/marketplace/electronics-decor')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
export class AdminEcosystemOverviewController {
  constructor(private readonly centersService: HomeLivingCentersService) {}

  @Get('ecosystem-overview')
  @AnyPermissions('home_living.read', 'home_living.analytics.read', 'home_living.manage')
  getEcosystemOverview() {
    return this.centersService.getAdminEcosystemOverview();
  }
}
