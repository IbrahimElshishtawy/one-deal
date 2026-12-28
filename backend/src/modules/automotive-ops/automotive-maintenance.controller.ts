import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import {
  AutomotiveMaintenanceService,
  CounterOfferDto,
  CreateMaintenanceRequestDto,
  RequestChangeOrderDto,
  SubmitQuotationDto,
} from './automotive-maintenance.service';

@ApiTags('Automotive — Maintenance Quotations & Repair Authorization')
@Controller('automotive')
@UseGuards(JwtAuthGuard)
@ApiBearerAuth()
export class AutomotiveMaintenanceController {
  constructor(private readonly service: AutomotiveMaintenanceService) {}

  // ---- Buyer Maintenance Requests ----

  @Post('maintenance-requests')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Buyer creates a maintenance request for a Garage vehicle' })
  createRequest(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateMaintenanceRequestDto,
  ) {
    return this.service.createMaintenanceRequest(user.id, dto);
  }

  @Get('maintenance-requests/my')
  @ApiOperation({ summary: 'Buyer lists their maintenance requests and quotations' })
  listMyRequests(@CurrentUser() user: AuthenticatedUser) {
    return this.service.listBuyerRequests(user.id);
  }

  @Get('maintenance-requests/:requestId')
  @ApiOperation({ summary: 'Buyer gets maintenance request details with quotations & revisions' })
  getMyRequestDetail(
    @CurrentUser() user: AuthenticatedUser,
    @Param('requestId', ParseUUIDPipe) requestId: string,
  ) {
    return this.service.getBuyerRequestDetail(user.id, requestId);
  }

  // ---- Provider Incoming Requests & Quotations ----

  @Get('provider/maintenance-requests')
  @ApiOperation({ summary: 'Maintenance provider lists open incoming maintenance requests' })
  listProviderRequests(@CurrentUser() user: AuthenticatedUser) {
    return this.service.listProviderIncomingRequests(user.id);
  }

  @Post('maintenance-requests/:requestId/quotations')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Maintenance provider submits a preliminary or final quotation' })
  submitQuotation(
    @CurrentUser() user: AuthenticatedUser,
    @Param('requestId', ParseUUIDPipe) requestId: string,
    @Body() dto: SubmitQuotationDto,
  ) {
    return this.service.submitQuotation(user.id, requestId, dto);
  }

  @Post('quotations/:quotationId/buyer-counter')
  @ApiOperation({ summary: 'Buyer sends a counter-offer on a quotation' })
  buyerCounterOffer(
    @CurrentUser() user: AuthenticatedUser,
    @Param('quotationId', ParseUUIDPipe) quotationId: string,
    @Body() dto: CounterOfferDto,
  ) {
    return this.service.counterOfferQuotation(user.id, 'BUYER', quotationId, dto);
  }

  @Post('quotations/:quotationId/provider-counter')
  @ApiOperation({ summary: 'Provider revises or counter-offers an unapproved quotation' })
  providerCounterOffer(
    @CurrentUser() user: AuthenticatedUser,
    @Param('quotationId', ParseUUIDPipe) quotationId: string,
    @Body() dto: CounterOfferDto,
  ) {
    return this.service.counterOfferQuotation(user.id, 'PROVIDER', quotationId, dto);
  }

  @Post('quotations/:quotationId/accept')
  @ApiOperation({ summary: 'Buyer accepts a quotation and creates an authorized RepairWorkOrder' })
  acceptQuotation(
    @CurrentUser() user: AuthenticatedUser,
    @Param('quotationId', ParseUUIDPipe) quotationId: string,
  ) {
    return this.service.acceptQuotation(user.id, quotationId);
  }

  @Post('quotations/:quotationId/reject')
  @ApiOperation({ summary: 'Buyer rejects a quotation' })
  rejectQuotation(
    @CurrentUser() user: AuthenticatedUser,
    @Param('quotationId', ParseUUIDPipe) quotationId: string,
    @Body() body: { reason?: string },
  ) {
    return this.service.rejectQuotation(user.id, quotationId, body?.reason);
  }

  // ---- Repair Approval & Work Authorization ----

  @Get('work-orders/my')
  @ApiOperation({ summary: 'Buyer lists their repair work orders' })
  listBuyerWorkOrders(@CurrentUser() user: AuthenticatedUser) {
    return this.service.listBuyerWorkOrders(user.id);
  }

  @Get('provider/work-orders')
  @ApiOperation({ summary: 'Provider lists their assigned repair work orders' })
  listProviderWorkOrders(@CurrentUser() user: AuthenticatedUser) {
    return this.service.listProviderWorkOrders(user.id);
  }

  @Patch('work-orders/:workOrderId/diagnostics')
  @ApiOperation({ summary: 'Provider submits diagnostic report and requests buyer work authorization' })
  submitDiagnostics(
    @CurrentUser() user: AuthenticatedUser,
    @Param('workOrderId', ParseUUIDPipe) workOrderId: string,
    @Body() body: { diagnosticReport: string; diagnosticAttachments?: string[] },
  ) {
    return this.service.submitDiagnostics(
      user.id,
      workOrderId,
      body.diagnosticReport,
      body.diagnosticAttachments,
    );
  }

  @Post('work-orders/:workOrderId/authorize')
  @ApiOperation({ summary: 'Buyer authorizes repair work to begin' })
  authorizeWork(
    @CurrentUser() user: AuthenticatedUser,
    @Param('workOrderId', ParseUUIDPipe) workOrderId: string,
  ) {
    return this.service.approveWorkAuthorization(user.id, workOrderId);
  }

  @Patch('work-orders/:workOrderId/start')
  @ApiOperation({ summary: 'Provider starts authorized repair work' })
  startWork(
    @CurrentUser() user: AuthenticatedUser,
    @Param('workOrderId', ParseUUIDPipe) workOrderId: string,
  ) {
    return this.service.startRepairWork(user.id, workOrderId);
  }

  @Post('work-orders/:workOrderId/change-orders')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Provider requests buyer approval for additional repairs/costs' })
  requestChangeOrder(
    @CurrentUser() user: AuthenticatedUser,
    @Param('workOrderId', ParseUUIDPipe) workOrderId: string,
    @Body() dto: RequestChangeOrderDto,
  ) {
    return this.service.requestChangeOrder(user.id, workOrderId, dto);
  }

  @Post('work-orders/:workOrderId/change-orders/:changeOrderId/decide')
  @ApiOperation({ summary: 'Buyer approves or rejects an additional repair change order' })
  decideChangeOrder(
    @CurrentUser() user: AuthenticatedUser,
    @Param('workOrderId', ParseUUIDPipe) workOrderId: string,
    @Param('changeOrderId', ParseUUIDPipe) changeOrderId: string,
    @Body() body: { approve: boolean; decisionNotes?: string },
  ) {
    return this.service.decideChangeOrder(
      user.id,
      workOrderId,
      changeOrderId,
      body.approve,
      body.decisionNotes,
    );
  }

  @Patch('work-orders/:workOrderId/complete')
  @ApiOperation({ summary: 'Provider completes repair work, records parts used and invoice' })
  completeWork(
    @CurrentUser() user: AuthenticatedUser,
    @Param('workOrderId', ParseUUIDPipe) workOrderId: string,
    @Body()
    body: {
      partsUsed?: Array<Record<string, unknown>>;
      odometerAtServiceKm?: number;
      invoiceReference?: string;
    },
  ) {
    return this.service.completeWorkOrder(user.id, workOrderId, body);
  }

  @Post('work-orders/:workOrderId/confirm-delivery')
  @ApiOperation({
    summary: 'Buyer confirms vehicle delivery and auto-logs repair to Vehicle History',
  })
  confirmDelivery(
    @CurrentUser() user: AuthenticatedUser,
    @Param('workOrderId', ParseUUIDPipe) workOrderId: string,
  ) {
    return this.service.confirmDelivery(user.id, workOrderId);
  }
}
