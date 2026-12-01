import {
  Body,
  Controller,
  Get,
  Header,
  Param,
  Put,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOperation,
  ApiResponse,
  ApiTags,
} from '@nestjs/swagger';
import { FastifyRequest } from 'fastify';
import { RateLimit, RateLimitGuard } from '../../core/guards/rate-limit.guard';
import {
  CurrentStaff,
  Permissions,
} from '../admin-auth/decorators/permissions.decorator';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';
import { AppUpdateService } from './app-update.service';
import {
  GetAppUpdatePolicyQueryDto,
  UpsertAppUpdatePolicyDto,
} from './dto/app-update-policy.dto';

@ApiTags('App Update (Public)')
@Controller('app-update')
export class AppUpdatePublicController {
  constructor(private readonly appUpdateService: AppUpdateService) {}

  @Get('policy')
  @UseGuards(RateLimitGuard)
  @RateLimit(60, 60, {
    anonymousLimit: 60,
    bucketKey: 'app-update:policy',
  })
  @Header('Cache-Control', 'no-store')
  @ApiOperation({
    summary: 'Get platform-specific app update policy (public, pre-auth)',
  })
  @ApiResponse({ status: 200, description: 'App update policy returned' })
  @ApiResponse({ status: 400, description: 'Invalid platform or version query' })
  @ApiResponse({ status: 429, description: 'Rate limit exceeded' })
  async getPolicy(@Query() query: GetAppUpdatePolicyQueryDto) {
    return this.appUpdateService.getPublicPolicy(
      query.platform,
      query.version,
      query.buildNumber,
    );
  }
}

@ApiTags('Admin / App Updates')
@ApiBearerAuth('BearerAuth')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
@Controller('admin/app-updates')
export class AppUpdateAdminController {
  constructor(private readonly appUpdateService: AppUpdateService) {}

  @Get()
  @Permissions('settings.read')
  @ApiOperation({ summary: 'Get Android and iOS app update policies' })
  @ApiResponse({ status: 200, description: 'Policies returned' })
  async getAllPolicies() {
    return this.appUpdateService.getAdminPolicies();
  }

  @Put(':platform')
  @Permissions('settings.update')
  @ApiOperation({ summary: 'Update app update policy for a platform' })
  @ApiResponse({ status: 200, description: 'Policy saved and published' })
  @ApiResponse({ status: 400, description: 'Invalid policy configuration' })
  async upsertPolicy(
    @Param('platform') platform: string,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Body() dto: UpsertAppUpdatePolicyDto,
    @Req() req: FastifyRequest,
  ) {
    return this.appUpdateService.upsertPolicy(
      platform,
      staff.id,
      dto,
      req.ip,
      req.headers['user-agent'] as string | undefined,
      staff.staffId,
    );
  }
}
