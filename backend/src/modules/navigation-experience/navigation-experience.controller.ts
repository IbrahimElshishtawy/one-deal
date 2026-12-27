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
  Put,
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
import { NavigationExperienceService } from './navigation-experience.service';
import {
  MaintenanceRulePayload,
  NavRole,
  NavigationDestinationItem,
} from './navigation-experience.types';

@Controller()
export class NavigationExperienceController {
  constructor(private readonly service: NavigationExperienceService) {}

  // -------------------------------------------------------------
  // PUBLIC / CLIENT ENDPOINTS
  // -------------------------------------------------------------

  @Get('navigation-experience/config')
  @UseGuards(RateLimitGuard)
  @RateLimit(120, 60)
  async getClientConfig(
    @Headers('if-none-match') ifNoneMatch: string | undefined,
    @Query('environment') environment: string | undefined,
    @Query('section') section: string | undefined,
    @Query('role') role: string | undefined,
    @Res({ passthrough: true }) reply: FastifyReply,
  ) {
    const config = await this.service.getClientConfig({
      environment,
      section,
      role,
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

  @Post('navigation-experience/diagnostics')
  @HttpCode(HttpStatus.ACCEPTED)
  @UseGuards(RateLimitGuard)
  @RateLimit(30, 60)
  recordDiagnostic(
    @Body()
    body: {
      code: string;
      message: string;
      sectionSlug?: string;
      route?: string;
      appVersion?: string;
      metadata?: Record<string, unknown>;
    },
    @Req() req: FastifyRequest,
  ) {
    return this.service.recordDiagnostic(body, req.ip);
  }

  // -------------------------------------------------------------
  // ADMIN DASHBOARD ENDPOINTS (Granular navigation.* RBAC)
  // -------------------------------------------------------------

  @Get('admin/navigation-experience/overview')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('navigation.view')
  getOverview(@Query('environment') environment?: string) {
    return this.service.getAdminOverview(environment || 'production');
  }

  @Put('admin/navigation-experience/global')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('navigation.manage')
  updateGlobal(
    @Body()
    body: {
      items: NavigationDestinationItem[];
      environment?: string;
      changeNote?: string;
    },
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.service.updateGlobalNavigation(
      body.items,
      staff.id,
      body.environment || 'production',
      body.changeNote,
    );
  }

  @Put('admin/navigation-experience/sections/:section/:role')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('navigation.manage')
  updateSection(
    @Param('section') section: string,
    @Param('role') role: NavRole,
    @Body()
    body: {
      drawerItems?: NavigationDestinationItem[];
      bottomNavItems?: NavigationDestinationItem[];
      environment?: string;
      changeNote?: string;
    },
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.service.updateSectionNavigation(
      section,
      role,
      body,
      staff.id,
      body.environment || 'production',
    );
  }

  @Put('admin/navigation-experience/maintenance')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('navigation.maintenance')
  updateMaintenance(
    @Body()
    body: {
      rules: MaintenanceRulePayload[];
      environment?: string;
      changeNote?: string;
    },
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.service.updateMaintenanceRules(
      body.rules,
      staff.id,
      body.environment || 'production',
      body.changeNote,
    );
  }

  @Post('admin/navigation-experience/publish')
  @HttpCode(HttpStatus.OK)
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('navigation.publish')
  publish(
    @Body() body: { environment?: string; changeNote?: string },
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.service.publishDraft(
      staff.id,
      body?.environment || 'production',
      body?.changeNote,
    );
  }

  @Get('admin/navigation-experience/diagnostics')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('navigation.diagnostics')
  getDiagnostics(
    @Query('code') code?: string,
    @Query('sectionSlug') sectionSlug?: string,
    @Query('search') search?: string,
    @Query('limit') limit?: string,
  ) {
    return this.service.getDiagnostics({
      code,
      sectionSlug,
      search,
      limit: limit ? parseInt(limit, 10) : 50,
    });
  }

  @Get('admin/navigation-experience/history')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('navigation.history')
  getHistory(@Query('environment') environment?: string) {
    return this.service.getHistory(environment || 'production');
  }

  @Post('admin/navigation-experience/rollback/:version')
  @HttpCode(HttpStatus.OK)
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('navigation.history')
  rollback(
    @Param('version', ParseIntPipe) version: number,
    @Body() body: { environment?: string; reason?: string },
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.service.rollbackToVersion(
      version,
      staff.id,
      body?.environment || 'production',
      body?.reason,
    );
  }

  @Get('admin/navigation-experience/health')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('navigation.view')
  getHealth(@Query('environment') environment?: string) {
    return this.service.getHealthStatus(environment || 'production');
  }
}
