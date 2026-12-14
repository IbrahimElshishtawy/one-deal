import {
  Body,
  Controller,
  Get,
  Headers,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  Res,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { FastifyReply } from 'fastify';
import { RateLimit, RateLimitGuard } from '../../core/guards/rate-limit.guard';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  CurrentStaff,
  Permissions,
} from '../admin-auth/decorators/permissions.decorator';
import {
  PublishWelcomeScreenDto,
  WelcomeScreenQueryDto,
} from './dto/welcome-screen.dto';
import { WelcomeScreenService } from './welcome-screen.service';

@ApiTags('Welcome Screen')
@Controller()
export class WelcomeScreenController {
  constructor(private readonly welcomeScreenService: WelcomeScreenService) {}

  @Get('welcome-screen')
  @UseGuards(RateLimitGuard)
  @RateLimit(120, 60)
  @ApiOperation({
    summary: 'Get published Welcome Screen configuration (public, ETag-cached)',
  })
  async getPublished(
    @Query() query: WelcomeScreenQueryDto,
    @Headers('if-none-match') ifNoneMatch: string | undefined,
    @Res({ passthrough: true }) reply: FastifyReply,
  ) {
    const data = await this.welcomeScreenService.getPublishedScreen(query);
    const etag = `"${data.etag}"`;
    reply.header('ETag', etag);
    reply.header('Cache-Control', 'public, max-age=60');
    if (ifNoneMatch && ifNoneMatch.replace(/^W\//, '') === etag) {
      reply.code(304);
      return;
    }
    return data;
  }

  @Get('welcome-screen/components/:componentId')
  @UseGuards(RateLimitGuard)
  @RateLimit(120, 60)
  @ApiOperation({
    summary: 'Get a single published Welcome Screen component by ID or key',
  })
  async getPublishedComponent(
    @Param('componentId') componentId: string,
    @Query() query: WelcomeScreenQueryDto,
  ) {
    return this.welcomeScreenService.getPublishedComponent(componentId, query);
  }

  @Get('admin/welcome-screen')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.read')
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({
    summary: 'Get Welcome Screen draft, components, and publication status',
  })
  async getAdminScreen(
    @Query() query: WelcomeScreenQueryDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.welcomeScreenService.getAdminScreen(query, staffId);
  }

  @Get('admin/welcome-screen/preview')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.read')
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({
    summary: 'Preview unpublished Welcome Screen draft in public response format',
  })
  async previewDraft(
    @Query() query: WelcomeScreenQueryDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.welcomeScreenService.getAdminPreview(query, staffId);
  }

  @Get('admin/welcome-screen/versions')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.read')
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({ summary: 'List Welcome Screen version history' })
  async listVersions(@Query() query: WelcomeScreenQueryDto) {
    return this.welcomeScreenService.listVersions(query);
  }

  @Post('admin/welcome-screen/publish')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.publish')
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({ summary: 'Atomically publish current Welcome Screen draft' })
  async publishDraft(
    @Body() dto: PublishWelcomeScreenDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.welcomeScreenService.publishDraft(dto, staffId);
  }

  @Post('admin/welcome-screen/versions/:versionId/rollback')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.publish')
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({
    summary: 'Atomically roll back Welcome Screen to a previous version',
  })
  async rollbackVersion(
    @Param('versionId', ParseUUIDPipe) versionId: string,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.welcomeScreenService.rollbackToVersion(versionId, staffId);
  }
}
