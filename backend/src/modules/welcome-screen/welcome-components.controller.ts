import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  CurrentStaff,
  Permissions,
} from '../admin-auth/decorators/permissions.decorator';
import {
  AttachComponentMediaDto,
  CreateWelcomeComponentDto,
  ReorderWelcomeComponentsDto,
  UpdateWelcomeComponentDto,
} from './dto/welcome-screen.dto';
import { WelcomeComponentsService } from './welcome-components.service';

@ApiTags('Admin Welcome Screen Components')
@Controller('admin/welcome-screen/components')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
@ApiBearerAuth('BearerAuth')
export class WelcomeComponentsController {
  constructor(private readonly componentsService: WelcomeComponentsService) {}

  @Post()
  @Permissions('mobile_config.update')
  @ApiOperation({ summary: 'Create a new Welcome Screen component in draft' })
  async create(
    @Body() dto: CreateWelcomeComponentDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.componentsService.createComponent(dto, staffId);
  }

  @Patch('reorder')
  @Permissions('mobile_config.update')
  @ApiOperation({ summary: 'Atomically reorder Welcome Screen components' })
  async reorder(
    @Body() dto: ReorderWelcomeComponentsDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.componentsService.reorderComponents(dto, staffId);
  }

  @Get(':componentId')
  @Permissions('mobile_config.read')
  @ApiOperation({ summary: 'Get a single Welcome Screen component by ID' })
  async getOne(
    @Param('componentId', ParseUUIDPipe) componentId: string,
    @Query('tenantId') tenantId?: string,
  ) {
    return this.componentsService.getComponentById(
      componentId,
      tenantId !== undefined ? tenantId || null : undefined,
    );
  }

  @Patch(':componentId')
  @Permissions('mobile_config.update')
  @ApiOperation({ summary: 'Update a single Welcome Screen component in draft' })
  async update(
    @Param('componentId', ParseUUIDPipe) componentId: string,
    @Body() dto: UpdateWelcomeComponentDto,
    @CurrentStaff('id') staffId: string,
    @Query('tenantId') tenantId?: string,
  ) {
    return this.componentsService.updateComponent(
      componentId,
      dto,
      staffId,
      tenantId !== undefined ? tenantId || null : undefined,
    );
  }

  @Delete(':componentId')
  @Permissions('mobile_config.update')
  @ApiOperation({ summary: 'Delete a Welcome Screen component from draft' })
  async remove(
    @Param('componentId', ParseUUIDPipe) componentId: string,
    @CurrentStaff('id') staffId: string,
    @Query('tenantId') tenantId?: string,
  ) {
    return this.componentsService.deleteComponent(
      componentId,
      staffId,
      tenantId !== undefined ? tenantId || null : undefined,
    );
  }

  @Post(':componentId/media')
  @Permissions('mobile_config.update')
  @ApiOperation({ summary: 'Attach or replace media on a draft component' })
  async attachMedia(
    @Param('componentId', ParseUUIDPipe) componentId: string,
    @Body() dto: AttachComponentMediaDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.componentsService.attachMedia(componentId, dto, staffId);
  }

  @Delete(':componentId/media/:mediaId')
  @Permissions('mobile_config.update')
  @ApiOperation({ summary: 'Remove a media item from a draft component' })
  async removeMedia(
    @Param('componentId', ParseUUIDPipe) componentId: string,
    @Param('mediaId', ParseUUIDPipe) mediaId: string,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.componentsService.removeMedia(componentId, mediaId, staffId);
  }
}
