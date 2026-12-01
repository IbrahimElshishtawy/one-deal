import {
  Body,
  Controller,
  Get,
  Headers,
  HttpCode,
  HttpStatus,
  Param,
  ParseIntPipe,
  Post,
  Query,
  Req,
  Res,
  UseGuards,
} from '@nestjs/common';
import type { FastifyReply, FastifyRequest } from 'fastify';
import { RateLimit, RateLimitGuard } from '../../core/guards/rate-limit.guard';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  CurrentStaff,
  Permissions,
} from '../admin-auth/decorators/permissions.decorator';
import type { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';
import { MobileConfigService } from './mobile-config.service';
import {
  PreviewConfigDto,
  PublishConfigDto,
  RollbackConfigDto,
  SaveDraftConfigDto,
} from './dto/mobile-config.dto';

@Controller()
export class MobileConfigController {
  constructor(private readonly mobileConfigService: MobileConfigService) {}

  /**
   * Public & Authenticated Flutter client configuration endpoint.
   * Supports ETag / If-None-Match for efficient bandwidth caching.
   */
  @Get('app-config')
  @UseGuards(RateLimitGuard)
  @RateLimit(120, 60)
  async getClientConfig(
    @Headers('if-none-match') ifNoneMatch: string | undefined,
    @Headers('x-app-version') headerAppVersion: string | undefined,
    @Headers('x-platform') headerPlatform: string | undefined,
    @Headers('x-account-type') headerAccountType: string | undefined,
    @Headers('x-seller-status') headerSellerStatus: string | undefined,
    @Query('appVersion') queryAppVersion: string | undefined,
    @Query('platform') queryPlatform: string | undefined,
    @Query('accountType') queryAccountType: string | undefined,
    @Query('sellerStatus') querySellerStatus: string | undefined,
    @Query('environment') environment: string | undefined,
    @Req() req: FastifyRequest & { user?: { id?: string } },
    @Res({ passthrough: true }) reply: FastifyReply,
  ) {
    const config = await this.mobileConfigService.getClientConfig({
      appVersion: queryAppVersion || headerAppVersion,
      platform: queryPlatform || headerPlatform,
      accountType: queryAccountType || headerAccountType,
      sellerStatus: querySellerStatus || headerSellerStatus,
      environment: environment || 'production',
      userId: req.user?.id,
    });

    const quotedEtag = `"${config.etag}"`;
    reply.header('ETag', quotedEtag);
    reply.header('Cache-Control', 'public, max-age=30, must-revalidate');

    if (ifNoneMatch && ifNoneMatch.replace(/^W\//, '') === quotedEtag) {
      reply.code(HttpStatus.NOT_MODIFIED);
      return;
    }

    return config;
  }

  // -------------------------------------------------------------
  // ADMIN MOBILE APP & NAVIGATION CONFIGURATION ENDPOINTS
  // -------------------------------------------------------------

  @Get('admin/mobile-config')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.read')
  getAdminOverview(@Query('environment') environment?: string) {
    return this.mobileConfigService.getAdminOverview(environment || 'production');
  }

  @Post('admin/mobile-config/draft')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.update')
  saveDraft(
    @Body() dto: SaveDraftConfigDto,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Req() req: FastifyRequest,
  ) {
    return this.mobileConfigService.saveDraft(dto, staff.id, req.ip);
  }

  @Post('admin/mobile-config/preview')
  @HttpCode(HttpStatus.OK)
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.read')
  preview(@Body() dto: PreviewConfigDto) {
    return this.mobileConfigService.previewSnapshot(dto);
  }

  @Post('admin/mobile-config/:id/publish')
  @HttpCode(HttpStatus.OK)
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.publish')
  publish(
    @Param('id') id: string,
    @Body() dto: PublishConfigDto,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Req() req: FastifyRequest,
  ) {
    return this.mobileConfigService.publishSnapshot(id, dto, staff.id, req.ip);
  }

  @Post('admin/mobile-config/rollback/:version')
  @HttpCode(HttpStatus.OK)
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.rollback')
  rollback(
    @Param('version', ParseIntPipe) version: number,
    @Body() dto: RollbackConfigDto,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Req() req: FastifyRequest,
  ) {
    return this.mobileConfigService.rollbackToVersion(
      version,
      dto,
      staff.id,
      req.ip,
    );
  }
}
