import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import {
  CarInquiryStatus,
  VehicleAppointmentStatus,
  VehicleInspectionStatus,
} from '@prisma/client';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { CurrentUser, AuthenticatedUser } from '../auth/decorators/current-user.decorator';
import { AutomotivePurchaseService } from './automotive-purchase.service';

@ApiTags('Automotive Purchase Journey')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('automotive')
export class AutomotivePurchaseController {
  constructor(private readonly service: AutomotivePurchaseService) {}

  // ── Page 5: Car Inquiries ─────────────────────────────────────────────────

  @Get('inquiries')
  @ApiOperation({ summary: 'List user car inquiries' })
  listInquiries(
    @CurrentUser() user: AuthenticatedUser,
    @Query('status') status?: CarInquiryStatus,
    @Query('page') page?: number,
    @Query('limit') limit?: number,
  ) {
    return this.service.listInquiries(user.id, { status, page, limit });
  }

  @Post('inquiries')
  @ApiOperation({ summary: 'Create a car inquiry linked to Unified Chat' })
  createInquiry(
    @CurrentUser() user: AuthenticatedUser,
    @Body()
    body: {
      listingId: string;
      subject: string;
      question: string;
      offeredPrice?: number;
      idempotencyKey?: string;
    },
  ) {
    return this.service.createInquiry(user.id, body);
  }

  @Get('inquiries/:id')
  @ApiOperation({ summary: 'Get car inquiry details' })
  getInquiry(@CurrentUser() user: AuthenticatedUser, @Param('id', ParseUUIDPipe) id: string) {
    return this.service.getInquiry(user.id, id);
  }

  @Patch('inquiries/:id/status')
  @ApiOperation({ summary: 'Update car inquiry status or reply summary' })
  updateInquiryStatus(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body()
    body: {
      status: CarInquiryStatus;
      replySummary?: string;
      offeredPrice?: number;
      cancellationReason?: string;
    },
  ) {
    return this.service.updateInquiryStatus(user.id, id, body);
  }

  @Post('inquiries/:id/convert')
  @ApiOperation({ summary: 'Idempotently convert car inquiry to Transaction Center BuyerRequest' })
  convertInquiry(@CurrentUser() user: AuthenticatedUser, @Param('id', ParseUUIDPipe) id: string) {
    return this.service.convertInquiryToTransaction(user.id, id);
  }

  // ── Page 6: Vehicle Inspection Reports ────────────────────────────────────

  @Get('inspections')
  @ApiOperation({ summary: 'List vehicle inspection requests & reports' })
  listInspections(
    @CurrentUser() user: AuthenticatedUser,
    @Query('status') status?: VehicleInspectionStatus,
    @Query('page') page?: number,
    @Query('limit') limit?: number,
  ) {
    return this.service.listInspections(user.id, { status, page, limit });
  }

  @Post('inspections')
  @ApiOperation({ summary: 'Request a new vehicle inspection' })
  createInspection(
    @CurrentUser() user: AuthenticatedUser,
    @Body()
    body: {
      listingId?: string;
      vehicleId?: string;
      centerAccountId?: string;
      centerName?: string;
      inspectionType?: string;
      scheduledAt?: string;
      locationAddress?: string;
      notes?: string;
      idempotencyKey?: string;
    },
  ) {
    return this.service.createInspectionRequest(user.id, body);
  }

  @Get('inspections/:id')
  @ApiOperation({ summary: 'Get inspection request and report details' })
  getInspection(@CurrentUser() user: AuthenticatedUser, @Param('id', ParseUUIDPipe) id: string) {
    return this.service.getInspection(user.id, id);
  }

  @Patch('inspections/:id/cancel')
  @ApiOperation({ summary: 'Cancel a non-completed inspection request' })
  cancelInspection(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body('reason') reason?: string,
  ) {
    return this.service.cancelInspection(user.id, id, reason);
  }

  // ── Page 7: Vehicle Viewing Appointments ──────────────────────────────────

  @Get('appointments')
  @ApiOperation({ summary: 'List vehicle viewing appointments' })
  listAppointments(
    @CurrentUser() user: AuthenticatedUser,
    @Query('status') status?: VehicleAppointmentStatus,
    @Query('page') page?: number,
    @Query('limit') limit?: number,
  ) {
    return this.service.listAppointments(user.id, { status, page, limit });
  }

  @Post('appointments')
  @ApiOperation({ summary: 'Book a vehicle viewing appointment' })
  createAppointment(
    @CurrentUser() user: AuthenticatedUser,
    @Body()
    body: {
      listingId: string;
      scheduledAt: string;
      locationAddress?: string;
      latitude?: number;
      longitude?: number;
      buyerNotes?: string;
      idempotencyKey?: string;
    },
  ) {
    return this.service.createAppointment(user.id, body);
  }

  @Patch('appointments/:id/reschedule')
  @ApiOperation({ summary: 'Reschedule an upcoming viewing appointment' })
  rescheduleAppointment(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body('scheduledAt') scheduledAt: string,
  ) {
    return this.service.rescheduleAppointment(user.id, id, scheduledAt);
  }

  @Patch('appointments/:id/cancel')
  @ApiOperation({ summary: 'Cancel an upcoming viewing appointment' })
  cancelAppointment(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body('reason') reason?: string,
  ) {
    return this.service.cancelAppointment(user.id, id, reason);
  }

  @Patch('appointments/:id/complete')
  @ApiOperation({ summary: 'Complete viewing appointment with notes, rating, and attachments' })
  completeAppointment(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() body: { postViewingNotes?: string; experienceRating?: number; attachmentUrls?: string[] },
  ) {
    return this.service.completeAppointment(user.id, id, body);
  }

  // ── Page 8: Vehicle Documents Vault ───────────────────────────────────────

  @Get('documents')
  @ApiOperation({ summary: 'List all user vehicle documents with expiry alerts' })
  listDocuments(
    @CurrentUser() user: AuthenticatedUser,
    @Query('vehicleId') vehicleId?: string,
    @Query('documentType') documentType?: string,
  ) {
    return this.service.listVaultDocuments(user.id, { vehicleId, documentType });
  }

  @Post('documents/:id/signed-url')
  @ApiOperation({ summary: 'Issue time-limited signed URL for private vehicle document' })
  issueSignedUrl(@CurrentUser() user: AuthenticatedUser, @Param('id', ParseUUIDPipe) id: string) {
    return this.service.issueSignedDocumentUrl(user.id, id);
  }

  @Patch('documents/:id/share')
  @ApiOperation({ summary: 'Toggle explicit shareability for a vehicle document' })
  toggleShare(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body('isShareable') isShareable: boolean,
  ) {
    return this.service.toggleDocumentShareable(user.id, id, Boolean(isShareable));
  }

  @Get('documents/:id/audit-logs')
  @ApiOperation({ summary: 'List access & share audit logs for a vehicle document' })
  getDocumentAuditLogs(@CurrentUser() user: AuthenticatedUser, @Param('id', ParseUUIDPipe) id: string) {
    return this.service.getDocumentAuditLogs(user.id, id);
  }
}
