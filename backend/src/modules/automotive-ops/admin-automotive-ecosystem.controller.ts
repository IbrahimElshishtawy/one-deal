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
  Req,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { VehicleWarrantyClaimStatus } from '@prisma/client';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import { Permissions } from '../admin-auth/decorators/permissions.decorator';
import { AdminAutomotiveEcosystemService } from './admin-automotive-ecosystem.service';
import {
  AdminReviewWarrantyClaimDto,
  AdminSubmitInspectionReportDto,
  AdminUpdateAutomotiveConfigDto,
} from './dto/automotive-ecosystem.dto';

interface AdminReq {
  user: { id: string };
}

@ApiTags('Admin Automotive Ecosystem')
@ApiBearerAuth()
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
@Controller('admin/automotive')
export class AdminAutomotiveEcosystemController {
  constructor(private readonly service: AdminAutomotiveEcosystemService) {}

  @Get('overview')
  @Permissions('automotive.reports.read')
  @ApiOperation({ summary: 'Automotive Ecosystem overview KPIs' })
  getOverview() {
    return this.service.getOverview();
  }

  @Get('vehicles')
  @Permissions('automotive.vehicles.read')
  listVehicles(@Query('page') page?: number, @Query('limit') limit?: number) {
    return this.service.listVehicles(Number(page) || 1, Number(limit) || 20);
  }

  @Get('inquiries')
  @Permissions('automotive.vehicles.read')
  listInquiries(@Query('page') page?: number, @Query('limit') limit?: number) {
    return this.service.listInquiries(Number(page) || 1, Number(limit) || 20);
  }

  @Get('inspections')
  @Permissions('automotive.inspections.read')
  listInspections(@Query('page') page?: number, @Query('limit') limit?: number) {
    return this.service.listInspections(Number(page) || 1, Number(limit) || 20);
  }

  @Post('inspections/:id/report')
  @Permissions('automotive.inspections.review')
  submitInspectionReport(
    @Req() req: AdminReq,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() body: AdminSubmitInspectionReportDto,
  ) {
    return this.service.submitInspectionReport(req.user.id, id, body);
  }

  @Get('appointments')
  @Permissions('automotive.appointments.manage')
  listAppointments(@Query('page') page?: number, @Query('limit') limit?: number) {
    return this.service.listAppointments(Number(page) || 1, Number(limit) || 20);
  }

  @Get('maintenance-requests')
  @Permissions('automotive.maintenance.read')
  listMaintenanceRequests(@Query('page') page?: number, @Query('limit') limit?: number) {
    return this.service.listMaintenanceRequests(Number(page) || 1, Number(limit) || 20);
  }

  @Get('invoices')
  @Permissions('automotive.estimates.manage')
  listInvoices(@Query('page') page?: number, @Query('limit') limit?: number) {
    return this.service.listInvoices(Number(page) || 1, Number(limit) || 20);
  }

  @Get('warranties')
  @Permissions('automotive.warranties.manage')
  listWarranties(@Query('page') page?: number, @Query('limit') limit?: number) {
    return this.service.listWarranties(Number(page) || 1, Number(limit) || 20);
  }

  @Get('warranty-claims')
  @Permissions('automotive.claims.review')
  listWarrantyClaims(@Query('page') page?: number, @Query('limit') limit?: number) {
    return this.service.listWarrantyClaims(Number(page) || 1, Number(limit) || 20);
  }

  @Patch('warranty-claims/:id/review')
  @Permissions('automotive.claims.review')
  reviewWarrantyClaim(
    @Req() req: AdminReq,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() body: AdminReviewWarrantyClaimDto,
  ) {
    return this.service.reviewWarrantyClaim(req.user.id, id, body);
  }

  @Get('config')
  @Permissions('automotive.settings.manage')
  getConfig() {
    return this.service.getConfig();
  }

  @Put('config')
  @Permissions('automotive.settings.manage')
  updateConfig(
    @Req() req: AdminReq,
    @Body() body: AdminUpdateAutomotiveConfigDto,
  ) {
    return this.service.updateConfig(req.user.id, body.config, body.reason);
  }

  @Get('rbac-permissions')
  @Permissions('automotive.settings.manage')
  getRbacCatalog() {
    return this.service.getRbacCatalog();
  }

  @Get('analytics')
  @Permissions('automotive.reports.read')
  @ApiOperation({ summary: 'Cars Marketplace analytics & seller performance' })
  getCarsAnalytics() {
    return this.service.getCarsAnalytics();
  }
}
