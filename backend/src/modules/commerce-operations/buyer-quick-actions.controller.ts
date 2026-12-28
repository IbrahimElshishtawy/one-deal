import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import { AnyPermissions } from '../admin-auth/decorators/permissions.decorator';
import { BuyerQuickActionsService } from './buyer-quick-actions.service';
import {
  ClaimWarrantyDto,
  CreateAppliancesSupportTicketDto,
  CreateReturnRequestDto,
  ReplySupportTicketDto,
  TrackRecentlyViewedDto,
  TransitionReturnDto,
} from './dto/buyer-quick-actions.dto';

@ApiTags('Home Appliances — Buyer Quick Actions (Modules 5–8)')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller('home-appliances')
export class BuyerQuickActionsController {
  constructor(private readonly service: BuyerQuickActionsService) {}

  // --- Module 05: Invoices & Warranties ---

  @Get('invoices')
  @ApiOperation({ summary: 'List authenticated buyer invoices' })
  listInvoices(
    @CurrentUser() user: AuthenticatedUser,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.service.listBuyerInvoices(
      user.id,
      page ? Number(page) : 1,
      limit ? Number(limit) : 20,
    );
  }

  @Get('invoices/:id')
  @ApiOperation({ summary: 'Get a single owned invoice' })
  getInvoice(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.getBuyerInvoiceById(user.id, id);
  }

  @Get('warranties')
  @ApiOperation({ summary: 'List authenticated buyer warranties with live status' })
  listWarranties(
    @CurrentUser() user: AuthenticatedUser,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.service.listBuyerWarranties(
      user.id,
      page ? Number(page) : 1,
      limit ? Number(limit) : 20,
    );
  }

  @Post('warranties/:id/claim')
  @ApiOperation({ summary: 'Start a warranty claim linked to a support ticket' })
  claimWarranty(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: ClaimWarrantyDto,
  ) {
    return this.service.claimWarranty(user.id, id, dto);
  }

  // --- Module 06: Returns & Refunds ---

  @Get('returns')
  @ApiOperation({ summary: 'List buyer return requests and workflow history' })
  listReturns(
    @CurrentUser() user: AuthenticatedUser,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.service.listBuyerReturns(
      user.id,
      page ? Number(page) : 1,
      limit ? Number(limit) : 20,
    );
  }

  @Post('returns')
  @ApiOperation({ summary: 'Create an idempotent return request for an order item' })
  createReturn(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateReturnRequestDto,
  ) {
    return this.service.createReturnRequest(user.id, dto);
  }

  @Post('returns/:id/cancel')
  @ApiOperation({ summary: 'Cancel an eligible return request' })
  cancelReturn(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.cancelBuyerReturn(user.id, id);
  }

  // --- Module 07: Recently Viewed ---

  @Post('recently-viewed')
  @ApiOperation({ summary: 'Record a product view with deduplication' })
  trackRecentlyViewed(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: TrackRecentlyViewedDto,
  ) {
    return this.service.trackRecentlyViewed(user.id, dto.listingId);
  }

  @Get('recently-viewed')
  @ApiOperation({ summary: 'List recently viewed products (newest first)' })
  listRecentlyViewed(
    @CurrentUser() user: AuthenticatedUser,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.service.listRecentlyViewed(
      user.id,
      page ? Number(page) : 1,
      limit ? Number(limit) : 20,
    );
  }

  @Delete('recently-viewed/:listingId')
  @ApiOperation({ summary: 'Remove one product from recently viewed history' })
  deleteRecentlyViewedItem(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
  ) {
    return this.service.deleteRecentlyViewedItem(user.id, listingId);
  }

  @Delete('recently-viewed')
  @ApiOperation({ summary: 'Clear all recently viewed products for this section' })
  clearRecentlyViewed(@CurrentUser() user: AuthenticatedUser) {
    return this.service.clearRecentlyViewed(user.id);
  }

  // --- Module 08: Technical Support ---

  @Get('support/tickets')
  @ApiOperation({ summary: 'List buyer home-appliances support tickets' })
  listTickets(
    @CurrentUser() user: AuthenticatedUser,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.service.listBuyerSupportTickets(
      user.id,
      page ? Number(page) : 1,
      limit ? Number(limit) : 20,
    );
  }

  @Post('support/tickets')
  @ApiOperation({ summary: 'Create a routed support ticket linked to order/warranty' })
  createTicket(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateAppliancesSupportTicketDto,
  ) {
    return this.service.createAppliancesSupportTicket(user.id, dto);
  }

  @Post('support/tickets/:id/reply')
  @ApiOperation({ summary: 'Reply to an open owned support ticket' })
  replyTicket(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: ReplySupportTicketDto,
  ) {
    return this.service.replySupportTicket(user.id, id, dto);
  }

  @Post('support/tickets/:id/close')
  @ApiOperation({ summary: 'Close an owned support ticket' })
  closeTicket(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.closeSupportTicket(user.id, id);
  }
}

@ApiTags('Admin — Home Appliances Buyer Quick Actions')
@ApiBearerAuth('BearerAuth')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
@Controller('admin/home-appliances')
export class AdminBuyerQuickActionsController {
  constructor(private readonly service: BuyerQuickActionsService) {}

  @Get('returns')
  @AnyPermissions('home_living.manage', 'orders.read', 'disputes.read')
  @ApiOperation({ summary: 'List home-appliances return requests for admin review' })
  listAdminReturns(
    @Query('status') status?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.service.listAdminReturns(
      status,
      page ? Number(page) : 1,
      limit ? Number(limit) : 20,
    );
  }

  @Post('returns/:id/transition')
  @AnyPermissions('home_living.manage', 'orders.manage', 'disputes.manage')
  @ApiOperation({ summary: 'Transition a return request status with RBAC & audit' })
  transitionReturn(
    @Req() req: any,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: TransitionReturnDto,
  ) {
    const adminId: string = req.user?.id ?? req.admin?.id ?? 'system-admin';
    return this.service.transitionReturnStatus(id, dto, 'ADMIN', adminId);
  }

  @Get('support/tickets')
  @AnyPermissions('support.read', 'home_living.manage')
  @ApiOperation({ summary: 'List home-appliances support tickets for admin' })
  listAdminTickets(
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.service.listAdminSupportTickets(
      page ? Number(page) : 1,
      limit ? Number(limit) : 20,
    );
  }
}
