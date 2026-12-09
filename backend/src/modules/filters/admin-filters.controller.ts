import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseIntPipe,
  ParseUUIDPipe,
  Patch,
  Post,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  CurrentStaff,
  Permissions,
} from '../admin-auth/decorators/permissions.decorator';
import { FiltersService } from './filters.service';
import {
  CreateFilterDefinitionDto,
  CreateFilterGroupDto,
  PublishFilterConfigDto,
  ReorderFilterDefinitionsDto,
  UpdateFilterDefinitionDto,
  UpdateFilterGroupDto,
} from './dto/filter-admin.dto';

@ApiTags('Admin Filters')
@ApiBearerAuth('BearerAuth')
@Controller('admin/filters')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
export class AdminFiltersController {
  constructor(private readonly filtersService: FiltersService) {}

  @Get('categories/:categoryId')
  @Permissions('categories.read')
  @ApiOperation({ summary: 'Get all filter groups, definitions, options, conditions and versions for a category' })
  async getCategoryFilters(@Param('categoryId', ParseUUIDPipe) categoryId: string) {
    return this.filtersService.getAdminCategoryFilters(categoryId);
  }

  @Post('categories/:categoryId/groups')
  @Permissions('categories.update')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Create a filter group in a category' })
  async createGroup(
    @Param('categoryId', ParseUUIDPipe) categoryId: string,
    @Body() dto: CreateFilterGroupDto,
  ) {
    return this.filtersService.createFilterGroup(categoryId, dto);
  }

  @Patch('groups/:groupId')
  @Permissions('categories.update')
  @ApiOperation({ summary: 'Update a filter group' })
  async updateGroup(
    @Param('groupId', ParseUUIDPipe) groupId: string,
    @Body() dto: UpdateFilterGroupDto,
  ) {
    return this.filtersService.updateFilterGroup(groupId, dto);
  }

  @Delete('groups/:groupId')
  @Permissions('categories.delete')
  @ApiOperation({ summary: 'Delete a filter group' })
  async deleteGroup(@Param('groupId', ParseUUIDPipe) groupId: string) {
    return this.filtersService.deleteFilterGroup(groupId);
  }

  @Post('categories/:categoryId/definitions')
  @Permissions('categories.update')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Create a new filter definition with options and conditions' })
  async createDefinition(
    @Param('categoryId', ParseUUIDPipe) categoryId: string,
    @Body() dto: CreateFilterDefinitionDto,
  ) {
    return this.filtersService.createFilterDefinition(categoryId, dto);
  }

  @Patch('definitions/:id')
  @Permissions('categories.update')
  @ApiOperation({ summary: 'Update an existing filter definition, options, and conditions' })
  async updateDefinition(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateFilterDefinitionDto,
  ) {
    return this.filtersService.updateFilterDefinition(id, dto);
  }

  @Delete('definitions/:id')
  @Permissions('categories.delete')
  @ApiOperation({ summary: 'Delete a filter definition' })
  async deleteDefinition(@Param('id', ParseUUIDPipe) id: string) {
    return this.filtersService.deleteFilterDefinition(id);
  }

  @Patch('categories/:categoryId/reorder')
  @Permissions('categories.update')
  @ApiOperation({ summary: 'Reorder filter definitions within a category' })
  async reorderDefinitions(
    @Param('categoryId', ParseUUIDPipe) categoryId: string,
    @Body() dto: ReorderFilterDefinitionsDto,
  ) {
    return this.filtersService.reorderFilterDefinitions(categoryId, dto);
  }

  @Get('categories/:categoryId/preview')
  @Permissions('categories.read')
  @ApiOperation({ summary: 'Preview unpublished filter configuration for a category' })
  async previewConfig(@Param('categoryId', ParseUUIDPipe) categoryId: string) {
    return this.filtersService.previewFilterConfig(categoryId);
  }

  @Post('categories/:categoryId/publish')
  @Permissions('categories.update')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Publish current filter configuration as a new immutable version and invalidate caches' })
  async publishConfig(
    @Param('categoryId', ParseUUIDPipe) categoryId: string,
    @CurrentStaff() staff: { id?: string } | undefined,
    @Body() dto: PublishFilterConfigDto,
  ) {
    return this.filtersService.publishFilterConfig(categoryId, staff?.id, dto);
  }

  @Get('categories/:categoryId/versions')
  @Permissions('categories.read')
  @ApiOperation({ summary: 'List published and archived filter configuration versions' })
  async listVersions(@Param('categoryId', ParseUUIDPipe) categoryId: string) {
    return this.filtersService.listVersions(categoryId);
  }

  @Post('categories/:categoryId/rollback/:versionNumber')
  @Permissions('categories.update')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Roll back a category filter configuration to a previous version' })
  async rollbackConfig(
    @Param('categoryId', ParseUUIDPipe) categoryId: string,
    @Param('versionNumber', ParseIntPipe) versionNumber: number,
    @CurrentStaff() staff: { id?: string } | undefined,
  ) {
    return this.filtersService.rollbackFilterConfig(
      categoryId,
      versionNumber,
      staff?.id,
    );
  }
}
