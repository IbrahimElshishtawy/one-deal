import {
  Body,
  Controller,
  Delete,
  Get,
  Headers,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOperation,
  ApiResponse,
  ApiTags,
} from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { SellerAuthorizationGuard } from '../accounts/guards/seller-authorization.guard';
import { RequireSellerCapability } from '../accounts/decorators/require-seller-capability.decorator';
import { SellerCapability } from '../../core/enums/domain.enums';
import { SellerCenterService } from './seller-center.service';
import { PropertyWorkspaceService } from './property-workspace.service';
import {
  BulkUpdatePricingDto,
  ElectronicsDecorSellerService,
  UpdateProductPricingStockDto,
} from './electronics-decor-seller.service';
import { ListingsService } from '../listings/listings.service';
import {
  ClosePropertyDealDto,
  PropertyInterestedQueryDto,
  PropertyOutreachDto,
} from './dto/property-workspace.dto';
import { UpdateListingDto } from '../listings/dto/update-listing.dto';
import { UpdateListingStatusDto } from '../listings/dto/update-listing-status.dto';
import { UpdateAvailabilityDto } from '../listings/dto/update-availability.dto';
import {
  BulkListingsActionDto,
  CreateSellerDealDto,
  SellerAnalyticsQueryDto,
  SellerConversationsQueryDto,
  SellerDealsQueryDto,
  SellerDepartmentQueryDto,
  SellerInteractionsQueryDto,
  SellerListingsQueryDto,
  UpdateSellerDealDto,
} from './dto/seller-center.dto';

@ApiTags('Seller Center')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard, SellerAuthorizationGuard)
@RequireSellerCapability(SellerCapability.CAN_ACCESS_SELLER_DASHBOARD)
@Controller('seller-center')
export class SellerCenterController {
  constructor(
    private readonly sellerCenterService: SellerCenterService,
    private readonly propertyWorkspaceService: PropertyWorkspaceService,
    private readonly electronicsDecorSellerService: ElectronicsDecorSellerService,
    private readonly listingsService: ListingsService,
  ) {}

  @Get('dashboard')
  @ApiOperation({
    summary: 'Get Seller Center dashboard KPIs and recent activity (department-scoped when categorySlug/section is provided)',
  })
  @ApiResponse({ status: 200, description: 'Dashboard data returned' })
  @ApiResponse({ status: 403, description: 'Approved seller status or department permission required' })
  async getDashboard(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: SellerDepartmentQueryDto,
  ) {
    return this.sellerCenterService.getDashboard(user.id, query);
  }

  @Get('listings')
  @ApiOperation({
    summary: 'List seller advertisements with status, search, sort & pagination',
  })
  async getListings(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: SellerListingsQueryDto,
  ) {
    return this.sellerCenterService.getSellerListings(user.id, query);
  }

  @Get('listings/stats')
  @ApiOperation({
    summary: 'Get real server-side advertisement counts per status for the seller (department-scoped when categorySlug/section is provided)',
  })
  async getListingsStats(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: SellerDepartmentQueryDto,
  ) {
    return this.sellerCenterService.getSellerListingsStats(user.id, query);
  }

  @Post('listings/bulk')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary:
      'Execute safe bulk actions (archive, pause, resume, or delete_drafts) on owned seller listings',
  })
  async bulkListingAction(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: BulkListingsActionDto,
  ) {
    return this.sellerCenterService.bulkListingAction(user.id, dto);
  }

  @Get('listings/:id')
  @ApiOperation({
    summary:
      'Get full seller-owned listing details (works for all statuses including draft/rejected/paused)',
  })
  async getListingDetail(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.sellerCenterService.getSellerListingDetail(user.id, id);
  }

  @Get('listings/:id/workspace')
  @ApiOperation({
    summary:
      'Get unified Seller Property Workspace summary (KPIs, smart alerts, tab counts, lifecycle rules)',
  })
  async getPropertyWorkspace(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.propertyWorkspaceService.getPropertyWorkspace(user.id, id);
  }

  @Get('listings/:id/interested')
  @ApiOperation({
    summary:
      'Get privacy-safe interested buyers (favorites, inquiries, individual & open-house viewings) for an owned property',
  })
  async getPropertyInterested(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Query() query: PropertyInterestedQueryDto,
  ) {
    return this.propertyWorkspaceService.getPropertyInterested(
      user.id,
      id,
      query,
    );
  }

  @Post('listings/:id/outreach')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({
    summary:
      'Initiate single privacy-safe in-app outreach / special offer to a buyer who favorited this property',
  })
  async initiatePropertyOutreach(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: PropertyOutreachDto,
    @Headers('x-request-id') requestId?: string,
  ) {
    return this.propertyWorkspaceService.initiateOutreach(
      user.id,
      id,
      dto,
      requestId,
    );
  }

  @Post('listings/:id/close-deal')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary:
      'Mark an owned property as sold or rented, record CRM deal & transaction UUID, and write AuditLog',
  })
  async closePropertyDeal(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: ClosePropertyDealDto,
    @Headers('x-request-id') requestId?: string,
  ) {
    return this.propertyWorkspaceService.closePropertyDeal(
      user.id,
      id,
      dto,
      requestId,
    );
  }

  @Patch('listings/:id')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Update an owned seller listing (content, price, location, media)',
  })
  async updateListing(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateListingDto,
  ) {
    return this.listingsService.updateListing(id, user.id, dto, user.role);
  }

  @Patch('listings/:id/status')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary:
      'Transition an owned listing publication status (pause/activate/archive) via central state machine',
  })
  async updateListingStatus(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateListingStatusDto,
  ) {
    return this.listingsService.updateListingStatus(
      id,
      user.id,
      dto.status,
      user.role,
    );
  }

  @Patch('listings/:id/availability')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary:
      'Update an owned listing operational availability (available/reserved/sold/rented)',
  })
  async updateListingAvailability(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateAvailabilityDto,
  ) {
    return this.listingsService.updateAvailability(
      id,
      user.id,
      dto.availabilityStatus,
      user.role,
    );
  }

  @Delete('listings/:id')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Soft-delete an owned seller listing while preserving history',
  })
  async deleteListing(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.listingsService.deleteListing(id, user.id, user.role);
  }

  @Get('listings/:id/analytics')
  @ApiOperation({
    summary:
      'Get isolated per-listing analytics (7d/30d views, daily chart, moderation history)',
  })
  async getListingAnalytics(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.sellerCenterService.getListingAnalytics(user.id, id);
  }

  @Post('listings/:id/duplicate')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({
    summary:
      'Copy an owned advertisement into a brand-new Draft with safe fields only',
  })
  async duplicateListing(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.sellerCenterService.duplicateListingAsDraft(user.id, id);
  }

  @Post('listings/:id/renew')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary:
      'Renew an eligible approved/expired advertisement and extend its expiration date',
  })
  async renewListing(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.sellerCenterService.renewListing(user.id, id);
  }

  @Get('interactions')
  @ApiOperation({
    summary: 'List seller interactions (views, favorites, inquiries, bookings)',
  })
  async getInteractions(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: SellerInteractionsQueryDto,
  ) {
    return this.sellerCenterService.getInteractions(user.id, query);
  }

  @Get('conversations')
  @ApiOperation({
    summary: 'List seller inbox conversations with unread & listing filters',
  })
  async getConversations(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: SellerConversationsQueryDto,
  ) {
    return this.sellerCenterService.getSellerConversations(user.id, query);
  }

  @Get('deals')
  @ApiOperation({ summary: 'List seller-managed CRM sales records' })
  async getDeals(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: SellerDealsQueryDto,
  ) {
    return this.sellerCenterService.getDeals(user.id, query);
  }

  @Post('deals')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Create a seller-managed CRM sales record' })
  async createDeal(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateSellerDealDto,
  ) {
    return this.sellerCenterService.createDeal(user.id, dto);
  }

  @Patch('deals/:id')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Update a seller-managed CRM sales record status or notes',
  })
  async updateDeal(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateSellerDealDto,
  ) {
    return this.sellerCenterService.updateDeal(user.id, id, dto);
  }

  @Delete('deals/:id')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Delete a seller-managed CRM sales record' })
  async deleteDeal(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.sellerCenterService.deleteDeal(user.id, id);
  }

  @Get('analytics')
  @ApiOperation({
    summary: 'Get real seller performance analytics by date range',
  })
  async getAnalytics(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: SellerAnalyticsQueryDto,
  ) {
    return this.sellerCenterService.getAnalytics(user.id, query);
  }

  @Get('commerce/dashboard')
  @ApiOperation({
    summary:
      'Get real Electronics & Home Decor seller dashboard KPIs (sales, orders, stock alerts, badges, top products)',
  })
  async getCommerceDashboard(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: SellerDepartmentQueryDto,
  ) {
    return this.electronicsDecorSellerService.getCommerceDashboard(
      user.id,
      query.categorySlug ?? query.section ?? 'home-appliances',
    );
  }

  @Patch('commerce/products/:id/pricing-stock')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary:
      'Update owned product pricing, discount (validated against admin policy), and stock quantity',
  })
  async updateCommerceProductPricingStock(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateProductPricingStockDto,
  ) {
    return this.electronicsDecorSellerService.updateProductPricingAndStock(
      user.id,
      id,
      dto,
    );
  }

  @Get('commerce/pricing-inventory/summary')
  @ApiOperation({
    summary:
      'Get Price & Inventory Management dashboard KPIs, owned products, and recent price updates',
  })
  async getCommercePricingInventorySummary(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: SellerDepartmentQueryDto,
    @Query('search') search?: string,
    @Query('filter') filter?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.electronicsDecorSellerService.getPricingInventorySummary(
      user.id,
      query.categorySlug ?? query.section ?? 'home-appliances',
      {
        search,
        filter,
        page: page ? Number(page) : undefined,
        limit: limit ? Number(limit) : undefined,
      },
    );
  }

  @Post('commerce/products/bulk-pricing')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary:
      'Apply validated bulk price updates across selected owned products with idempotency support',
  })
  async bulkUpdateCommercePricing(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: BulkUpdatePricingDto,
  ) {
    return this.electronicsDecorSellerService.bulkUpdatePricing(user.id, dto);
  }
}
