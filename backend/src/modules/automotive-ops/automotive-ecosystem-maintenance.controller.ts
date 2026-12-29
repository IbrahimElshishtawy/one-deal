import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import {
  MaintenanceInvoiceStatus,
  VehicleWarrantyClaimStatus,
  VehicleWarrantyType,
} from '@prisma/client';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { CurrentUser, AuthenticatedUser } from '../auth/decorators/current-user.decorator';
import { AutomotiveEcosystemMaintenanceService } from './automotive-ecosystem-maintenance.service';

@ApiTags('Automotive Invoices, Warranties & Repair History')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('automotive')
export class AutomotiveEcosystemMaintenanceController {
  constructor(private readonly service: AutomotiveEcosystemMaintenanceService) {}

  @Get('invoices')
  @ApiOperation({ summary: 'List user maintenance invoices' })
  listInvoices(
    @CurrentUser() user: AuthenticatedUser,
    @Query('vehicleId') vehicleId?: string,
    @Query('status') status?: MaintenanceInvoiceStatus,
    @Query('page') page?: number,
    @Query('limit') limit?: number,
  ) {
    return this.service.listInvoices(user.id, { vehicleId, status, page, limit });
  }

  @Get('invoices/:id')
  @ApiOperation({ summary: 'Get maintenance invoice details' })
  getInvoice(@CurrentUser() user: AuthenticatedUser, @Param('id', ParseUUIDPipe) id: string) {
    return this.service.getInvoice(user.id, id);
  }

  @Post('invoices/from-work-order/:workOrderId')
  @ApiOperation({ summary: 'Generate itemized invoice from a work order (idempotent)' })
  createInvoiceFromWorkOrder(
    @CurrentUser() user: AuthenticatedUser,
    @Param('workOrderId', ParseUUIDPipe) workOrderId: string,
  ) {
    return this.service.createInvoiceFromWorkOrder(user.id, workOrderId);
  }

  @Get('warranties')
  @ApiOperation({ summary: 'List vehicle warranties with expiry alerts and claims' })
  listWarranties(
    @CurrentUser() user: AuthenticatedUser,
    @Query('vehicleId') vehicleId?: string,
  ) {
    return this.service.listWarranties(user.id, vehicleId);
  }

  @Post('warranties')
  @ApiOperation({ summary: 'Register a vehicle, spare parts, or maintenance warranty' })
  createWarranty(
    @CurrentUser() user: AuthenticatedUser,
    @Body()
    body: {
      vehicleId: string;
      warrantyType: VehicleWarrantyType;
      providerName: string;
      providerAccountId?: string;
      title: string;
      startsAt: string;
      expiresAt: string;
      coverageScope: string;
      exclusions?: string;
      claimConditions?: string;
      documentUrls?: string[];
    },
  ) {
    return this.service.createWarranty(user.id, body);
  }

  @Get('warranty-claims')
  @ApiOperation({ summary: 'List user warranty claims' })
  listWarrantyClaims(
    @CurrentUser() user: AuthenticatedUser,
    @Query('status') status?: VehicleWarrantyClaimStatus,
  ) {
    return this.service.listWarrantyClaims(user.id, status);
  }

  @Post('warranty-claims')
  @ApiOperation({ summary: 'Submit a new warranty claim' })
  createWarrantyClaim(
    @CurrentUser() user: AuthenticatedUser,
    @Body()
    body: {
      warrantyId: string;
      issueSummary: string;
      issueDescription: string;
      claimedAmount?: number;
      attachmentUrls?: string[];
    },
  ) {
    return this.service.createWarrantyClaim(user.id, body);
  }

  @Get('repair-history')
  @ApiOperation({ summary: 'List separated repair history (paid & warranty-covered repairs)' })
  listRepairHistory(
    @CurrentUser() user: AuthenticatedUser,
    @Query('vehicleId') vehicleId?: string,
  ) {
    return this.service.listRepairHistory(user.id, vehicleId);
  }
}
