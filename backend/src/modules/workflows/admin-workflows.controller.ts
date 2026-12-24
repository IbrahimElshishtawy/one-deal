import {
  Body,
  Controller,
  ForbiddenException,
  Get,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Put,
  Query,
  UseGuards,
} from '@nestjs/common';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  CurrentStaff,
  Permissions,
} from '../admin-auth/decorators/permissions.decorator';
import { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';
import {
  CreateWorkflowDefinitionDto,
  CreateWorkflowVersionDto,
  PublishWorkflowVersionDto,
  ToggleWorkflowDto,
  UpsertTransactionStatusConfigDto,
} from './dto/workflow.dto';
import { WorkflowsService } from './workflows.service';

@Controller('admin/transactions')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
export class AdminWorkflowsController {
  constructor(private readonly service: WorkflowsService) {}

  @Get('workflows')
  @Permissions('transactions.workflow.read')
  listDefinitions(@Query('sectionSlug') sectionSlug?: string) {
    return this.service.listDefinitions(sectionSlug);
  }

  @Post('workflows')
  @Permissions('transactions.workflow.manage')
  createDefinition(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Body() dto: CreateWorkflowDefinitionDto,
  ) {
    if (!staff?.staffId) throw new ForbiddenException('Staff identity required');
    return this.service.createDefinition(staff.staffId, dto);
  }

  @Patch('workflows/:id/toggle')
  @Permissions('transactions.workflow.manage')
  toggleDefinition(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: ToggleWorkflowDto,
  ) {
    if (!staff?.staffId) throw new ForbiddenException('Staff identity required');
    return this.service.toggleDefinition(staff.staffId, id, dto);
  }

  @Post('workflows/:id/versions')
  @Permissions('transactions.workflow.manage')
  createDraftVersion(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: CreateWorkflowVersionDto,
  ) {
    if (!staff?.staffId) throw new ForbiddenException('Staff identity required');
    return this.service.createDraftVersion(staff.staffId, id, dto);
  }

  @Get('workflows/versions/:versionId')
  @Permissions('transactions.workflow.read')
  getVersionDetails(@Param('versionId', ParseUUIDPipe) versionId: string) {
    return this.service.getVersionDetails(versionId);
  }

  @Get('workflows/versions/:versionId/preview')
  @Permissions('transactions.workflow.read')
  previewVersion(@Param('versionId', ParseUUIDPipe) versionId: string) {
    return this.service.previewVersion(versionId);
  }

  @Post('workflows/versions/:versionId/publish')
  @Permissions('transactions.workflow.manage')
  publishVersion(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('versionId', ParseUUIDPipe) versionId: string,
    @Body() dto: PublishWorkflowVersionDto,
  ) {
    if (!staff?.staffId) throw new ForbiddenException('Staff identity required');
    return this.service.publishVersion(staff.staffId, versionId, dto);
  }

  @Get('statuses')
  @Permissions('transactions.workflow.read')
  listStatusConfigs() {
    return this.service.listStatusConfigs();
  }

  @Put('statuses')
  @Permissions('transactions.workflow.manage')
  upsertStatusConfig(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Body() dto: UpsertTransactionStatusConfigDto,
  ) {
    if (!staff?.staffId) throw new ForbiddenException('Staff identity required');
    return this.service.upsertStatusConfig(staff.staffId, dto);
  }
}
