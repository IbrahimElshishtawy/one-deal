import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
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
import {
  CreateOtaReleaseDto,
  DeployOtaPatchDto,
  OtaCicdCallbackDto,
  OtaTelemetryEventDto,
  RollbackOtaPatchDto,
} from './dto/ota-updates.dto';
import { OtaCicdWebhookGuard } from './guards/ota-cicd-webhook.guard';
import { OtaUpdatesService } from './ota-updates.service';

@ApiTags('Admin / OTA Updates (Shorebird)')
@ApiBearerAuth('BearerAuth')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
@Controller('admin/ota')
export class OtaAdminController {
  constructor(private readonly otaService: OtaUpdatesService) {}

  @Get('overview')
  @Permissions('settings.read')
  @ApiOperation({ summary: 'Get Shorebird OTA overview and active patches' })
  async getOverview() {
    return this.otaService.getOverview();
  }

  @Get('releases')
  @Permissions('settings.read')
  @ApiOperation({ summary: 'List Shorebird releases' })
  async listReleases(
    @Query('platform') platform?: string,
    @Query('channel') channel?: string,
  ) {
    return this.otaService.listReleases(platform, channel);
  }

  @Get('releases/:id')
  @Permissions('settings.read')
  @ApiOperation({ summary: 'Get Shorebird release details with patches' })
  async getRelease(@Param('id', ParseUUIDPipe) id: string) {
    return this.otaService.getReleaseById(id);
  }

  @Post('releases')
  @Permissions('settings.update')
  @ApiOperation({ summary: 'Register a Shorebird release' })
  async registerRelease(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Body() dto: CreateOtaReleaseDto,
    @Req() req: FastifyRequest,
  ) {
    return this.otaService.registerRelease(
      staff.id,
      dto,
      req.ip,
      req.headers['user-agent'] as string | undefined,
    );
  }

  @Get('patches')
  @Permissions('settings.read')
  @ApiOperation({ summary: 'List OTA patches and deployment history' })
  async listPatches(
    @Query('platform') platform?: string,
    @Query('releaseId') releaseId?: string,
    @Query('status') status?: string,
  ) {
    return this.otaService.listPatches(platform, releaseId, status);
  }

  @Post('patches/deploy')
  @Permissions('settings.update')
  @ApiOperation({
    summary: 'Trigger a Shorebird OTA patch deployment via CI/CD',
  })
  @ApiResponse({ status: 201, description: 'Deployment queued and dispatched' })
  @ApiResponse({ status: 409, description: 'Deployment lock already held' })
  async deployPatch(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Body() dto: DeployOtaPatchDto,
    @Req() req: FastifyRequest,
  ) {
    return this.otaService.deployPatch(
      staff.id,
      dto,
      req.ip,
      req.headers['user-agent'] as string | undefined,
    );
  }

  @Post('patches/:id/rollback')
  @Permissions('settings.update')
  @ApiOperation({
    summary: 'Trigger Shorebird patch rollback via CI/CD',
  })
  async rollbackPatch(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Body() dto: RollbackOtaPatchDto,
    @Req() req: FastifyRequest,
  ) {
    return this.otaService.rollbackPatch(
      id,
      staff.id,
      dto,
      req.ip,
      req.headers['user-agent'] as string | undefined,
    );
  }

  @Post('patches/:id/cancel')
  @Permissions('settings.update')
  @ApiOperation({ summary: 'Cancel a queued/draft OTA patch deployment' })
  async cancelPatch(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Req() req: FastifyRequest,
  ) {
    return this.otaService.cancelPatch(
      id,
      staff.id,
      req.ip,
      req.headers['user-agent'] as string | undefined,
    );
  }

  @Get('analytics')
  @Permissions('settings.read')
  @ApiOperation({ summary: 'Get OTA telemetry and rollback analytics' })
  async getAnalytics() {
    return this.otaService.getAnalytics();
  }
}

@ApiTags('OTA / CI-CD Webhooks')
@Controller('ota/cicd')
export class OtaCicdController {
  constructor(private readonly otaService: OtaUpdatesService) {}

  @Post('callback')
  @UseGuards(RateLimitGuard, OtaCicdWebhookGuard)
  @RateLimit(120, 60, {
    anonymousLimit: 120,
    bucketKey: 'ota:cicd:callback',
  })
  @ApiOperation({
    summary: 'Authenticated CI/CD deployment status callback (HMAC-SHA256)',
  })
  async handleCallback(@Body() dto: OtaCicdCallbackDto) {
    return this.otaService.handleCicdCallback(dto);
  }
}

@ApiTags('OTA / Telemetry')
@Controller('ota/telemetry')
export class OtaTelemetryController {
  constructor(private readonly otaService: OtaUpdatesService) {}

  @Post()
  @UseGuards(RateLimitGuard)
  @RateLimit(60, 60, {
    anonymousLimit: 60,
    bucketKey: 'ota:telemetry',
  })
  @ApiOperation({ summary: 'Record anonymized client OTA telemetry event' })
  async recordTelemetry(@Body() dto: OtaTelemetryEventDto) {
    return this.otaService.recordTelemetry(dto);
  }
}
