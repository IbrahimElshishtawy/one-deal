import {
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Query,
  UseGuards,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOperation,
  ApiParam,
  ApiTags,
} from '@nestjs/swagger';
import { AdminJwtAuthGuard } from '../../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../../admin-auth/guards/permissions.guard';
import { Permissions } from '../../admin-auth/decorators/permissions.decorator';
import { AdminIntelligenceService } from '../services/admin-intelligence.service';
import {
  AudienceInsightsQueryDto,
  IntelligenceBaseQueryDto,
  MarketOverviewQueryDto,
  ProductIntelligenceQueryDto,
} from '../dto/admin-intelligence-query.dto';

@ApiTags('Admin — Deal One Intelligence')
@ApiBearerAuth('BearerAuth')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
@Controller('admin/intelligence')
export class AdminIntelligenceController {
  constructor(
    private readonly intelligenceService: AdminIntelligenceService,
  ) {}

  @Get('market-overview')
  @Permissions('analytics.read')
  @ApiOperation({
    summary:
      'Get real aggregated Deal One Market Overview intelligence (7d/30d/90d)',
  })
  async getMarketOverview(@Query() query: MarketOverviewQueryDto) {
    return this.intelligenceService.getMarketOverview(query);
  }

  @Get('products')
  @Permissions('analytics.read')
  @ApiOperation({
    summary: 'Get paginated Product Intelligence rankings and metrics',
  })
  async getProducts(@Query() query: ProductIntelligenceQueryDto) {
    return this.intelligenceService.getProductsIntelligence(query);
  }

  @Get('products/:listingId')
  @Permissions('analytics.read')
  @ApiParam({ name: 'listingId', format: 'uuid' })
  @ApiOperation({
    summary: 'Get detailed Product Intelligence metrics for a single listing',
  })
  async getProductDetail(
    @Param('listingId', new ParseUUIDPipe()) listingId: string,
    @Query() query: IntelligenceBaseQueryDto,
  ) {
    return this.intelligenceService.getProductDetailIntelligence(
      listingId,
      query.timeframe ?? '30d',
    );
  }

  @Get('audience')
  @Permissions('analytics.read')
  @ApiOperation({
    summary:
      'Get privacy-safe aggregated Audience Insights (age cohorts explicitly unavailable)',
  })
  async getAudienceInsights(@Query() query: AudienceInsightsQueryDto) {
    return this.intelligenceService.getAudienceInsights(query);
  }
}
