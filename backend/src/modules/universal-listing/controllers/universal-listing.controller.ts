import {
  Body,
  Controller,
  Get,
  Param,
  ParseEnumPipe,
  ParseUUIDPipe,
  Post,
  Put,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { UleActionType } from '@prisma/client';
import { JwtAuthGuard } from '../../auth/guards/jwt-auth.guard';
import { ExecuteUleActionDto } from '../dto/ule-action-execution.dto';
import { ValidateUleAttributesDto } from '../dto/ule-attributes.dto';
import { UleActionExecutionService } from '../services/action-execution.service';
import { UleAttributeEngineService } from '../services/attribute-engine.service';
import { UleViewerContext } from '../services/action-policy-evaluator.service';
import { UleSectionRegistryService } from '../services/section-registry.service';
import { UniversalListingDetailsService } from '../services/universal-listing-details.service';

@ApiTags('Universal Listing Experience')
@Controller('universal-listings')
export class UniversalListingController {
  constructor(
    private readonly detailsService: UniversalListingDetailsService,
    private readonly sectionRegistry: UleSectionRegistryService,
    private readonly actionExecution: UleActionExecutionService,
    private readonly attributeEngine: UleAttributeEngineService,
  ) {}

  @Get('sections')
  @ApiOperation({ summary: 'List all 6 canonical ULE sections' })
  getSections() {
    return this.sectionRegistry.getAllSections();
  }

  @Get('sections/:sectionSlug/config')
  @ApiOperation({
    summary:
      'Get published section configuration, page template, listing types, and dynamic attribute schema',
  })
  getSectionConfig(@Param('sectionSlug') sectionSlug: string) {
    return this.detailsService.getSectionConfiguration(sectionSlug);
  }

  @Get(':id/details')
  @ApiOperation({
    summary:
      'Get aggregated Universal Listing Details with section layout, dynamic attributes, seller summary, reviews, related listings, and evaluated actions',
  })
  getListingDetails(
    @Param('id', ParseUUIDPipe) id: string,
    @Req() req: { user?: { id?: string; sub?: string; accountId?: string; isVerified?: boolean; role?: string } },
  ) {
    const viewer = this.extractViewer(req);
    return this.detailsService.getListingDetails(id, viewer);
  }

  @Get(':id/actions')
  @ApiOperation({ summary: 'Evaluate permitted actions for a listing and current viewer' })
  async getListingActions(
    @Param('id', ParseUUIDPipe) id: string,
    @Req() req: { user?: { id?: string; sub?: string; accountId?: string; isVerified?: boolean; role?: string } },
  ) {
    const viewer = this.extractViewer(req);
    const details = await this.detailsService.getListingDetails(id, viewer);
    return {
      listingId: details.id,
      sectionSlug: details.sectionSlug,
      actions: details.actions,
    };
  }

  @Get(':id/related')
  @ApiOperation({ summary: 'Get paginated related listings isolated to the same category/section' })
  async getRelatedListings(
    @Param('id', ParseUUIDPipe) id: string,
    @Query('categoryId', ParseUUIDPipe) categoryId: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.detailsService.getRelatedListings(
      id,
      categoryId,
      page ? Number(page) : 1,
      limit ? Number(limit) : 6,
    );
  }

  @Post(':id/actions/:actionType/execute')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({
    summary:
      'Execute a Backend-permitted ULE action with Idempotency and Transaction Center integration',
  })
  executeListingAction(
    @Param('id', ParseUUIDPipe) id: string,
    @Param('actionType', new ParseEnumPipe(UleActionType))
    actionType: UleActionType,
    @Body() dto: ExecuteUleActionDto,
    @Req()
    req: {
      user?: {
        id?: string;
        sub?: string;
        accountId?: string;
        isVerified?: boolean;
        role?: string;
      };
    },
  ) {
    const viewer = this.extractViewer(req);
    return this.actionExecution.executeAction(id, actionType, dto, viewer);
  }

  @Post('sections/:sectionSlug/validate-attributes')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({
    summary: 'Validate seller dynamic attributes against section ULE definitions',
  })
  validateSellerAttributes(
    @Param('sectionSlug') sectionSlug: string,
    @Body() dto: ValidateUleAttributesDto,
  ) {
    return this.attributeEngine.validateListingAttributes({
      ...dto,
      sectionSlug,
    });
  }

  @Put(':id/attributes')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({
    summary:
      'Validate and save dynamic ULE attributes for a seller-owned listing (ownership enforced)',
  })
  saveSellerListingAttributes(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: ValidateUleAttributesDto,
    @Req()
    req: {
      user?: {
        id?: string;
        sub?: string;
        accountId?: string;
        isVerified?: boolean;
        role?: string;
      };
    },
  ) {
    const viewer = this.extractViewer(req);
    return this.attributeEngine.saveListingAttributes(
      id,
      dto,
      viewer.accountId,
      Boolean(viewer.isAdmin),
    );
  }

  private extractViewer(req?: {
    user?: {
      id?: string;
      sub?: string;
      accountId?: string;
      isVerified?: boolean;
      role?: string;
    };
  }): UleViewerContext {
    const u = req?.user;
    if (!u) return {};
    return {
      userId: u.id ?? u.sub ?? null,
      accountId: u.accountId ?? null,
      isVerifiedUser: Boolean(u.isVerified),
      isAdmin: u.role === 'admin' || u.role === 'super_admin',
    };
  }
}
