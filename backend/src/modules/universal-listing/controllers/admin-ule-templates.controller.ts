import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
  Put,
  Query,
  UseGuards,
} from '@nestjs/common';
import { AdminJwtAuthGuard } from '../../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../../admin-auth/guards/permissions.guard';
import {
  AnyPermissions,
  CurrentStaff,
  Permissions,
} from '../../admin-auth/decorators/permissions.decorator';
import {
  CreateUleTemplateDto,
  RollbackUleTemplateDto,
  SaveUleTemplateDraftDto,
} from '../dto/ule-templates.dto';
import { UleDiscoveryService } from '../services/ule-discovery.service';
import { UleTemplateBuilderService } from '../services/template-builder.service';

@Controller('admin/ule')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
export class AdminUleTemplatesController {
  constructor(
    private readonly templateBuilder: UleTemplateBuilderService,
    private readonly discoveryService: UleDiscoveryService,
  ) {}

  @Get('discovery-analytics')
  @AnyPermissions('analytics.read', 'listing_templates.view')
  getDiscoveryAnalytics() {
    return this.discoveryService.getDiscoveryAnalytics();
  }

  @Get('overview')
  @AnyPermissions(
    'listing_templates.view',
    'listing_attributes.manage',
    'listing_actions.manage',
  )
  getOverview() {
    return this.templateBuilder.getOverview();
  }

  @Get('templates')
  @AnyPermissions('listing_templates.view', 'listing_templates.update')
  listTemplates(@Query('sectionSlug') sectionSlug?: string) {
    return this.templateBuilder.listTemplates(sectionSlug);
  }

  @Post('templates')
  @Permissions('listing_templates.create')
  createTemplate(
    @Body() dto: CreateUleTemplateDto,
    @CurrentStaff() staff: { id: string },
  ) {
    return this.templateBuilder.createTemplate(dto, staff.id);
  }

  @Put('templates/:id/draft')
  @Permissions('listing_templates.update')
  saveDraft(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: SaveUleTemplateDraftDto,
    @CurrentStaff() staff: { id: string },
  ) {
    return this.templateBuilder.saveDraftVersion(id, dto, staff.id);
  }

  @Post('templates/:id/publish')
  @Permissions('listing_templates.publish')
  publishTemplate(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentStaff() staff: { id: string },
  ) {
    return this.templateBuilder.publishTemplate(id, staff.id);
  }

  @Post('templates/:id/rollback')
  @Permissions('listing_templates.rollback')
  rollbackTemplate(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: RollbackUleTemplateDto,
    @CurrentStaff() staff: { id: string },
  ) {
    return this.templateBuilder.rollbackTemplate(id, dto, staff.id);
  }
}
