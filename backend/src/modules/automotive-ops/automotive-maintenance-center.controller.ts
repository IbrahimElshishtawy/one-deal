import {
  Body,
  Controller,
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
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { AutomotiveMaintenanceCenterService } from './automotive-maintenance-center.service';
import {
  AutomotiveMaintenancePaymentService,
  InitiateMaintenancePaymentDto,
  MaintenanceWebhookPayload,
} from './automotive-maintenance-payment.service';
import { AutomotiveMaintenanceChatService } from './automotive-maintenance-chat.service';
import {
  AdjustStockDto,
  AssignWorkOrderTechnicianDto,
  CreateExtendedMaintenanceRequestDto,
  CreateSparePartDto,
  PauseWorkOrderDto,
  ReservePartDto,
  TransitionWorkflowStageDto,
  UpsertTechnicianDto,
} from './dto/maintenance-center.dto';

@ApiTags('Automotive Maintenance Center Ecosystem')
@Controller('automotive/maintenance')
export class AutomotiveMaintenanceCenterController {
  constructor(
    private readonly service: AutomotiveMaintenanceCenterService,
    private readonly paymentService: AutomotiveMaintenancePaymentService,
    private readonly chatService: AutomotiveMaintenanceChatService,
  ) {}

  @Get('settings')
  @ApiOperation({ summary: 'Get public maintenance center settings including dynamic hotline' })
  getSettings() {
    return this.service.getMaintenanceSettings();
  }

  @Get('categories')
  @ApiOperation({ summary: 'List active maintenance service categories' })
  listCategories() {
    return this.service.listCategories(false);
  }

  @Get('home')
  @ApiOperation({ summary: 'Get aggregated Maintenance Home screen payload' })
  getHome(
    @Query('search') search?: string,
    @Query('city') city?: string,
  ) {
    return this.service.getMaintenanceHome({ search, city });
  }

  @Get('home/me')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Get personalized Maintenance Home screen payload for authenticated buyer' })
  getMyHome(
    @CurrentUser() user: AuthenticatedUser,
    @Query('search') search?: string,
    @Query('city') city?: string,
  ) {
    return this.service.getMaintenanceHome({
      userId: user.id,
      search,
      city,
    });
  }

  @Post('requests')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Create extended maintenance request (supports inline vehicle or saved garage vehicle)' })
  createRequest(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateExtendedMaintenanceRequestDto,
  ) {
    return this.service.createExtendedMaintenanceRequest(user.id, dto);
  }

  @Get('requests/:requestId/timeline')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Get ownership-verified full maintenance request timeline' })
  getRequestTimeline(
    @CurrentUser() user: AuthenticatedUser,
    @Param('requestId', ParseUUIDPipe) requestId: string,
  ) {
    return this.service.getRequestTimeline(requestId, user.id, false);
  }

  @Post('requests/:requestId/transition')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Transition maintenance request workflow stage with strict role & transition rules' })
  async transitionRequest(
    @CurrentUser() user: AuthenticatedUser,
    @Param('requestId', ParseUUIDPipe) requestId: string,
    @Body() dto: TransitionWorkflowStageDto,
  ) {
    const resolvedRole = await this.service.resolveActorRoleForRequest(
      requestId,
      user.id,
    );
    return this.service.transitionRequestStage(
      requestId,
      user.id,
      resolvedRole,
      dto,
    );
  }

  // ---- Technicians & Workshop ----

  @Get('technicians')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'List maintenance technicians' })
  async listTechnicians(
    @CurrentUser() user: AuthenticatedUser,
    @Query('providerAccountId') providerAccountId?: string,
  ) {
    if (providerAccountId) {
      await this.service.assertProviderAccountAccess(user.id, providerAccountId);
    }
    return this.service.listTechnicians(providerAccountId);
  }

  @Post('technicians')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Create a maintenance technician or supervisor' })
  createTechnician(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: UpsertTechnicianDto,
  ) {
    return this.service.upsertTechnician(dto, undefined, user.id);
  }

  @Get('technicians/me/work-orders')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'List work orders assigned to current technician (financial data stripped)' })
  myTechnicianWorkOrders(@CurrentUser() user: AuthenticatedUser) {
    return this.service.getTechnicianWorkOrders(user.id);
  }

  @Patch('work-orders/:workOrderId/assign-technician')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Assign technician & supervisor to a work order' })
  assignTechnician(
    @CurrentUser() user: AuthenticatedUser,
    @Param('workOrderId', ParseUUIDPipe) workOrderId: string,
    @Body() dto: AssignWorkOrderTechnicianDto,
  ) {
    return this.service.assignWorkOrderTechnician(workOrderId, dto, user.id);
  }

  @Patch('work-orders/:workOrderId/pause')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Pause work order with reason or waiting for parts' })
  pauseWorkOrder(
    @CurrentUser() user: AuthenticatedUser,
    @Param('workOrderId', ParseUUIDPipe) workOrderId: string,
    @Body() dto: PauseWorkOrderDto,
  ) {
    return this.service.pauseWorkOrder(workOrderId, user.id, dto);
  }

  // ---- Spare Parts Inventory ----

  @Get('spare-parts')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'List spare parts inventory' })
  listSpareParts(@Query('providerAccountId') providerAccountId?: string) {
    return this.service.listSpareParts(providerAccountId);
  }

  @Post('spare-parts')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Add spare part item to inventory' })
  createSparePart(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateSparePartDto,
  ) {
    return this.service.createSparePart(user.id, dto);
  }

  @Post('work-orders/:workOrderId/reserve-part')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Atomically reserve spare part for a work order' })
  reservePart(
    @CurrentUser() user: AuthenticatedUser,
    @Param('workOrderId', ParseUUIDPipe) workOrderId: string,
    @Body() dto: ReservePartDto,
  ) {
    return this.service.reservePartForWorkOrder(workOrderId, user.id, dto);
  }

  @Post('allocations/:allocationId/issue')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Issue a reserved spare part allocation to work order' })
  issueAllocation(
    @CurrentUser() user: AuthenticatedUser,
    @Param('allocationId', ParseUUIDPipe) allocationId: string,
  ) {
    return this.service.issueReservedPart(allocationId, user.id);
  }

  @Post('allocations/:allocationId/return')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Return an unused reserved spare part allocation back to stock' })
  returnAllocation(
    @CurrentUser() user: AuthenticatedUser,
    @Param('allocationId', ParseUUIDPipe) allocationId: string,
  ) {
    return this.service.returnReservedPart(allocationId, user.id);
  }

  @Post('spare-parts/:partId/adjust')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Adjust spare part stock atomically with movement log' })
  adjustStock(
    @CurrentUser() user: AuthenticatedUser,
    @Param('partId', ParseUUIDPipe) partId: string,
    @Body() dto: AdjustStockDto,
  ) {
    return this.service.adjustPartStock(partId, user.id, dto);
  }

  // ---- Invoice Payments & Verified Webhooks ----

  @Post('invoices/:invoiceId/pay')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Buyer initiates payment attempt for a maintenance invoice' })
  initiateInvoicePayment(
    @CurrentUser() user: AuthenticatedUser,
    @Param('invoiceId', ParseUUIDPipe) invoiceId: string,
    @Body() dto: InitiateMaintenancePaymentDto,
  ) {
    return this.paymentService.initiateInvoicePayment(user.id, invoiceId, dto);
  }

  @Get('invoices/:invoiceId/payments')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'List payment attempts for an owned maintenance invoice' })
  listInvoicePayments(
    @CurrentUser() user: AuthenticatedUser,
    @Param('invoiceId', ParseUUIDPipe) invoiceId: string,
  ) {
    return this.paymentService.listInvoicePayments(user.id, invoiceId);
  }

  @Post('payments/webhooks/:provider')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Verified payment provider webhook callback for maintenance invoices' })
  handlePaymentWebhook(
    @Param('provider') provider: string,
    @Body() payload: MaintenanceWebhookPayload,
    @Query('hmac') queryHmac?: string,
    @Headers('x-paymob-hmac') paymobHmac?: string,
    @Headers('x-webhook-signature') genericSignature?: string,
    @Headers('x-webhook-timestamp') webhookTimestamp?: string,
  ) {
    return this.paymentService.handleMaintenancePaymentWebhook(
      provider,
      payload,
      queryHmac ?? paymobHmac ?? genericSignature,
      webhookTimestamp,
    );
  }

  // ---- Maintenance Request Chat ----

  @Post('requests/:requestId/conversation')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Get or create conversation scoped to a maintenance request' })
  getOrCreateConversation(
    @CurrentUser() user: AuthenticatedUser,
    @Param('requestId', ParseUUIDPipe) requestId: string,
  ) {
    return this.chatService.getOrCreateRequestConversation(user.id, requestId);
  }

  @Get('requests/:requestId/messages')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'List maintenance request conversation messages (RBAC & technician financial isolation)' })
  listMessages(
    @CurrentUser() user: AuthenticatedUser,
    @Param('requestId', ParseUUIDPipe) requestId: string,
    @Query('limit') limit?: string,
  ) {
    return this.chatService.listMaintenanceMessages(
      user.id,
      requestId,
      limit ? Number(limit) : 50,
    );
  }

  @Post('requests/:requestId/messages')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth()
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Send idempotent message in maintenance request conversation' })
  sendMessage(
    @CurrentUser() user: AuthenticatedUser,
    @Param('requestId', ParseUUIDPipe) requestId: string,
    @Body() body: { body: string; clientMessageId?: string; messageType?: string },
  ) {
    return this.chatService.sendMaintenanceMessage(user.id, requestId, body);
  }
}
