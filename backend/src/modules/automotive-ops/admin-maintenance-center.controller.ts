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
  Put,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { MaintenancePaymentStatus } from '@prisma/client';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import { Permissions } from '../admin-auth/decorators/permissions.decorator';
import { AutomotiveMaintenanceCenterService } from './automotive-maintenance-center.service';
import { AutomotiveMaintenancePaymentService } from './automotive-maintenance-payment.service';
import {
  AdjustStockDto,
  CreateSparePartDto,
  TransitionWorkflowStageDto,
  UpdateMaintenanceSettingsDto,
  UpsertMaintenanceCategoryDto,
  UpsertTechnicianDto,
} from './dto/maintenance-center.dto';

interface AdminReq {
  user: { id: string };
}

@ApiTags('Admin Automotive Maintenance Center')
@ApiBearerAuth()
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
@Controller('admin/automotive/maintenance')
export class AdminMaintenanceCenterController {
  constructor(
    private readonly service: AutomotiveMaintenanceCenterService,
    private readonly paymentService: AutomotiveMaintenancePaymentService,
  ) {}

  @Get('overview')
  @Permissions('automotive.reports.read')
  @ApiOperation({ summary: 'Admin Maintenance Center overview KPIs' })
  getOverview() {
    return this.service.getAdminDashboardOverview();
  }

  @Get('settings')
  @Permissions('automotive.maintenance.read')
  getSettings() {
    return this.service.getMaintenanceSettings();
  }

  @Put('settings')
  @Permissions('automotive.settings.manage')
  updateSettings(
    @Req() req: AdminReq,
    @Body() dto: UpdateMaintenanceSettingsDto,
  ) {
    return this.service.updateMaintenanceSettings(req.user.id, dto);
  }

  @Get('categories')
  @Permissions('automotive.maintenance.read')
  listCategories() {
    return this.service.listCategories(true);
  }

  @Post('categories')
  @Permissions('automotive.settings.manage')
  @HttpCode(HttpStatus.CREATED)
  upsertCategory(
    @Req() req: AdminReq,
    @Body() dto: UpsertMaintenanceCategoryDto,
  ) {
    return this.service.upsertCategory(req.user.id, dto);
  }

  @Post('requests/:requestId/transition')
  @Permissions('automotive.repairs.approve')
  transitionRequest(
    @Req() req: AdminReq,
    @Param('requestId', ParseUUIDPipe) requestId: string,
    @Body() dto: TransitionWorkflowStageDto,
  ) {
    return this.service.transitionRequestStage(
      requestId,
      req.user.id,
      'ADMIN',
      dto,
    );
  }

  @Get('requests/:requestId/timeline')
  @Permissions('automotive.maintenance.read')
  getRequestTimeline(
    @Req() req: AdminReq,
    @Param('requestId', ParseUUIDPipe) requestId: string,
  ) {
    return this.service.getRequestTimeline(requestId, req.user.id, true);
  }

  @Get('technicians')
  @Permissions('automotive.maintenance.read')
  listTechnicians(@Query('providerAccountId') providerAccountId?: string) {
    return this.service.listTechnicians(providerAccountId);
  }

  @Post('technicians')
  @Permissions('automotive.repairs.approve')
  @HttpCode(HttpStatus.CREATED)
  createTechnician(@Body() dto: UpsertTechnicianDto) {
    return this.service.upsertTechnician(dto);
  }

  @Patch('technicians/:id')
  @Permissions('automotive.repairs.approve')
  updateTechnician(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpsertTechnicianDto,
  ) {
    return this.service.upsertTechnician(dto, id);
  }

  @Get('work-orders')
  @Permissions('automotive.maintenance.read')
  listWorkOrders(@Query('page') page?: number, @Query('limit') limit?: number) {
    return this.service.listAdminWorkOrders(Number(page) || 1, Number(limit) || 20);
  }

  @Get('spare-parts')
  @Permissions('automotive.maintenance.read')
  listSpareParts(@Query('providerAccountId') providerAccountId?: string) {
    return this.service.listSpareParts(providerAccountId);
  }

  @Post('spare-parts')
  @Permissions('automotive.estimates.manage')
  @HttpCode(HttpStatus.CREATED)
  createSparePart(@Req() req: AdminReq, @Body() dto: CreateSparePartDto) {
    return this.service.createSparePart(req.user.id, dto, true);
  }

  @Post('spare-parts/:partId/adjust')
  @Permissions('automotive.estimates.manage')
  adjustStock(
    @Req() req: AdminReq,
    @Param('partId', ParseUUIDPipe) partId: string,
    @Body() dto: AdjustStockDto,
  ) {
    return this.service.adjustPartStock(partId, req.user.id, dto, true);
  }

  @Get('payments')
  @Permissions('automotive.maintenance.read')
  listPayments(
    @Query('status') status?: MaintenancePaymentStatus,
    @Query('page') page?: number,
    @Query('limit') limit?: number,
  ) {
    return this.paymentService.listAdminPayments(
      status,
      Number(page) || 1,
      Number(limit) || 20,
    );
  }

  @Post('payments/reconcile-expired')
  @Permissions('automotive.settings.manage')
  reconcileExpired(@Req() req: AdminReq) {
    return this.paymentService.reconcileExpiredPayments(req.user.id);
  }
}
