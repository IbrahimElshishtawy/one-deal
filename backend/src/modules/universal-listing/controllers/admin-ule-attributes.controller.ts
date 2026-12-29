import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Patch,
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
  CreateUleAttributeDefinitionDto,
  CreateUleAttributeGroupDto,
  CreateUleListingTypeDto,
  QueryUleAttributesDto,
  UpdateUleAttributeDefinitionDto,
  ValidateUleAttributesDto,
} from '../dto/ule-attributes.dto';
import { UpsertUleActionPolicyDto } from '../dto/ule-action-execution.dto';
import { UleActionExecutionService } from '../services/action-execution.service';
import { UleAttributeEngineService } from '../services/attribute-engine.service';

@Controller('admin/ule')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
export class AdminUleAttributesController {
  constructor(
    private readonly attributeEngine: UleAttributeEngineService,
    private readonly actionExecution: UleActionExecutionService,
  ) {}

  // ---------------------------------------------------------------------------
  // Listing Types
  // ---------------------------------------------------------------------------

  @Get('listing-types')
  @AnyPermissions('listing_attributes.manage', 'listing_templates.view', 'listings.details_config.read')
  listListingTypes(@Query('sectionSlug') sectionSlug?: string) {
    return this.attributeEngine.listListingTypes(sectionSlug);
  }

  @Post('listing-types')
  @Permissions('listing_attributes.manage')
  createListingType(@Body() dto: CreateUleListingTypeDto) {
    return this.attributeEngine.createListingType(dto);
  }

  // ---------------------------------------------------------------------------
  // Attribute Groups
  // ---------------------------------------------------------------------------

  @Get('attribute-groups')
  @AnyPermissions('listing_attributes.manage', 'listing_templates.view', 'listings.details_config.read')
  listAttributeGroups(
    @Query('sectionSlug') sectionSlug?: string,
    @Query('includeShared') includeShared?: string,
  ) {
    return this.attributeEngine.listAttributeGroups(
      sectionSlug,
      includeShared !== 'false',
    );
  }

  @Post('attribute-groups')
  @Permissions('listing_attributes.manage')
  createAttributeGroup(@Body() dto: CreateUleAttributeGroupDto) {
    return this.attributeEngine.createAttributeGroup(dto);
  }

  // ---------------------------------------------------------------------------
  // Attribute Definitions
  // ---------------------------------------------------------------------------

  @Get('attributes')
  @AnyPermissions('listing_attributes.manage', 'listing_templates.view', 'listings.details_config.read')
  queryAttributes(@Query() query: QueryUleAttributesDto) {
    return this.attributeEngine.queryAttributeDefinitions(query);
  }

  @Post('attributes')
  @Permissions('listing_attributes.manage')
  createAttribute(
    @Body() dto: CreateUleAttributeDefinitionDto,
    @CurrentStaff() staff?: { id?: string },
  ) {
    return this.attributeEngine.createAttributeDefinition(dto, staff?.id);
  }

  @Patch('attributes/:id')
  @Permissions('listing_attributes.manage')
  updateAttribute(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateUleAttributeDefinitionDto,
    @CurrentStaff() staff?: { id?: string },
  ) {
    return this.attributeEngine.updateAttributeDefinition(id, dto, staff?.id);
  }

  @Post('attributes/validate')
  @AnyPermissions('listing_attributes.manage', 'listing_templates.view')
  validateAttributes(@Body() dto: ValidateUleAttributesDto) {
    return this.attributeEngine.validateListingAttributes(dto);
  }

  // ---------------------------------------------------------------------------
  // Action Policies (Phase 5 minimal admin management)
  // ---------------------------------------------------------------------------

  @Get('action-policies')
  @AnyPermissions('listing_actions.manage', 'listing_templates.view')
  listActionPolicies(@Query('sectionSlug') sectionSlug?: string) {
    return this.actionExecution.listActionPolicies(sectionSlug);
  }

  @Put('action-policies')
  @Permissions('listing_actions.manage')
  upsertActionPolicy(
    @Body() dto: UpsertUleActionPolicyDto,
    @CurrentStaff() staff: { id: string },
  ) {
    return this.actionExecution.upsertActionPolicy(dto, staff.id);
  }
}
