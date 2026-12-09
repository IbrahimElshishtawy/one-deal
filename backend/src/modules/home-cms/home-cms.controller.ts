import {
  Body,
  Controller,
  Delete,
  Get,
  Headers,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Put,
  Query,
  Res,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { FastifyReply } from 'fastify';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  Permissions,
  CurrentStaff,
} from '../admin-auth/decorators/permissions.decorator';
import { HomeCmsService } from './home-cms.service';
import {
  CreateHomeBannerDto,
  CreateHomeShortcutDto,
  CreateHomeWidgetDto,
  PublishHomeConfigDto,
  ReorderIdsDto,
  UpdateBannerSectionSettingsDto,
  UpdateHomeBannerDto,
  UpdateHomeShortcutDto,
  UpdateHomeWidgetDto,
} from './dto/home-cms.dto';

@ApiTags('Home CMS & Builder')
@Controller()
export class HomeCmsController {
  constructor(private readonly homeCmsService: HomeCmsService) {}

  // ==================== PUBLIC ENDPOINTS ====================

  @Get('home/config')
  @ApiOperation({
    summary: 'Get published Home widget layout, shortcuts, and banners (ETag-cached)',
  })
  async getPublicHomeConfig(
    @Headers('if-none-match') ifNoneMatch: string | undefined,
    @Res({ passthrough: true }) reply: FastifyReply,
  ) {
    const data = await this.homeCmsService.getPublishedHomeConfig();
    const etag = `"${data.etag}"`;
    reply.header('ETag', etag);
    reply.header('Cache-Control', 'public, max-age=60');
    if (ifNoneMatch && ifNoneMatch.replace(/^W\//, '') === etag) {
      reply.code(304);
      return;
    }
    return data;
  }

  @Get('home/shortcuts')
  @ApiOperation({ summary: 'Get active published Home shortcuts' })
  async getPublicShortcuts() {
    return this.homeCmsService.getPublicShortcuts();
  }

  @Get('home/banners')
  @ApiOperation({ summary: 'Get active published Home promotional banners' })
  async getPublicBanners() {
    return this.homeCmsService.getPublicBanners();
  }

  @Get('home/widgets/:widgetKey')
  @ApiOperation({ summary: 'Get live data for a specific published Home widget' })
  async getPublicWidgetData(
    @Param('widgetKey') widgetKey: string,
    @Query('governorateId') governorateId?: string,
    @Query('cityId') cityId?: string,
    @Query('limit') limit?: string,
  ) {
    const parsedLimit = limit ? parseInt(limit, 10) : undefined;
    return this.homeCmsService.getPublicWidgetData(widgetKey, {
      governorateId,
      cityId,
      limit: Number.isFinite(parsedLimit) ? parsedLimit : undefined,
    });
  }

  // ==================== ADMIN HOME BUILDER ====================

  @Get('admin/home-builder/definitions')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.read')
  @ApiBearerAuth('BearerAuth')
  async listDefinitions() {
    return this.homeCmsService.listWidgetDefinitions();
  }

  @Get('admin/home-builder/versions')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.read')
  @ApiBearerAuth('BearerAuth')
  async listVersions() {
    return this.homeCmsService.listVersions();
  }

  @Get('admin/home-builder/draft')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.read')
  @ApiBearerAuth('BearerAuth')
  async getDraft(@CurrentStaff('id') staffId: string) {
    return this.homeCmsService.getOrCreateDraft(staffId);
  }

  @Get('admin/home-builder/versions/:id')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.read')
  @ApiBearerAuth('BearerAuth')
  async getVersion(@Param('id', ParseUUIDPipe) id: string) {
    return this.homeCmsService.getVersionById(id);
  }

  @Post('admin/home-builder/draft/widgets')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.update')
  @ApiBearerAuth('BearerAuth')
  async addWidget(
    @Body() dto: CreateHomeWidgetDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.homeCmsService.addWidgetToDraft(dto, staffId);
  }

  @Patch('admin/home-builder/draft/widgets/:widgetId')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.update')
  @ApiBearerAuth('BearerAuth')
  async updateWidget(
    @Param('widgetId', ParseUUIDPipe) widgetId: string,
    @Body() dto: UpdateHomeWidgetDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.homeCmsService.updateWidgetInDraft(widgetId, dto, staffId);
  }

  @Delete('admin/home-builder/draft/widgets/:widgetId')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.update')
  @ApiBearerAuth('BearerAuth')
  async removeWidget(
    @Param('widgetId', ParseUUIDPipe) widgetId: string,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.homeCmsService.removeWidgetFromDraft(widgetId, staffId);
  }

  @Put('admin/home-builder/draft/reorder')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.update')
  @ApiBearerAuth('BearerAuth')
  async reorderWidgets(
    @Body() dto: ReorderIdsDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.homeCmsService.reorderDraftWidgets(dto, staffId);
  }

  @Post('admin/home-builder/draft/publish')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.publish')
  @ApiBearerAuth('BearerAuth')
  async publishDraft(
    @Body() dto: PublishHomeConfigDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.homeCmsService.publishDraft(dto, staffId);
  }

  @Post('admin/home-builder/versions/:id/rollback')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.publish')
  @ApiBearerAuth('BearerAuth')
  async rollback(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.homeCmsService.rollbackToVersion(id, staffId);
  }

  // ==================== ADMIN SHORTCUTS ====================

  @Get('admin/home-shortcuts')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.read')
  @ApiBearerAuth('BearerAuth')
  async listShortcuts() {
    return this.homeCmsService.listAdminShortcuts();
  }

  @Post('admin/home-shortcuts')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.update')
  @ApiBearerAuth('BearerAuth')
  async createShortcut(
    @Body() dto: CreateHomeShortcutDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.homeCmsService.createShortcut(dto, staffId);
  }

  @Patch('admin/home-shortcuts/:id')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.update')
  @ApiBearerAuth('BearerAuth')
  async updateShortcut(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateHomeShortcutDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.homeCmsService.updateShortcut(id, dto, staffId);
  }

  @Delete('admin/home-shortcuts/:id')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.update')
  @ApiBearerAuth('BearerAuth')
  async deleteShortcut(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.homeCmsService.deleteShortcut(id, staffId);
  }

  @Put('admin/home-shortcuts/reorder')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.update')
  @ApiBearerAuth('BearerAuth')
  async reorderShortcuts(
    @Body() dto: ReorderIdsDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.homeCmsService.reorderShortcuts(dto, staffId);
  }

  // ==================== ADMIN BANNERS ====================

  @Get('admin/home-banners')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.read')
  @ApiBearerAuth('BearerAuth')
  async listBanners() {
    return this.homeCmsService.listAdminBanners();
  }

  @Post('admin/home-banners')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.update')
  @ApiBearerAuth('BearerAuth')
  async createBanner(
    @Body() dto: CreateHomeBannerDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.homeCmsService.createBanner(dto, staffId);
  }

  @Get('admin/home-banners/section-settings')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.read')
  @ApiBearerAuth('BearerAuth')
  async getBannerSectionSettings() {
    return this.homeCmsService.getBannerSectionSettings();
  }

  @Patch('admin/home-banners/section-settings')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.update')
  @ApiBearerAuth('BearerAuth')
  async updateBannerSectionSettings(
    @Body() dto: UpdateBannerSectionSettingsDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.homeCmsService.updateBannerSectionSettings(dto, staffId);
  }

  @Patch('admin/home-banners/:id')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.update')
  @ApiBearerAuth('BearerAuth')
  async updateBanner(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateHomeBannerDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.homeCmsService.updateBanner(id, dto, staffId);
  }

  @Delete('admin/home-banners/:id')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.update')
  @ApiBearerAuth('BearerAuth')
  async deleteBanner(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.homeCmsService.deleteBanner(id, staffId);
  }

  @Put('admin/home-banners/reorder')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.update')
  @ApiBearerAuth('BearerAuth')
  async reorderBanners(
    @Body() dto: ReorderIdsDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.homeCmsService.reorderBanners(dto, staffId);
  }

  // ==================== UNIFIED CONFIG HISTORY ====================

  @Get('admin/config-history')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.read')
  @ApiBearerAuth('BearerAuth')
  async getConfigHistory() {
    return this.homeCmsService.getUnifiedConfigHistory();
  }
}
