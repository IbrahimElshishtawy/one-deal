import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Patch,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiParam, ApiTags } from '@nestjs/swagger';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  CurrentStaff,
  AnyPermissions,
} from '../admin-auth/decorators/permissions.decorator';
import { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';
import { SupportService } from './support.service';
import { GetSupportTicketsQueryDto } from './dto/get-support-tickets-query.dto';
import { AdminUpdateSupportTicketDto } from './dto/support-ticket-actions.dto';

@ApiTags('Admin / Support & Complaints')
@ApiBearerAuth('BearerAuth')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
@Controller('admin/support/tickets')
export class AdminSupportController {
  constructor(private readonly supportService: SupportService) {}

  @Get()
  @AnyPermissions('moderation.read', 'support.read', 'reports.read')
  @ApiOperation({ summary: 'List all user support tickets, complaints, and technical reports' })
  listTickets(@Query() query: GetSupportTicketsQueryDto) {
    return this.supportService.listTicketsForAdmin(query);
  }

  @Get(':id')
  @AnyPermissions('moderation.read', 'support.read', 'reports.read')
  @ApiParam({ name: 'id', format: 'uuid' })
  @ApiOperation({ summary: 'Get full details of a support ticket for administration' })
  getTicket(@Param('id', new ParseUUIDPipe()) id: string) {
    return this.supportService.getTicketForAdmin(id);
  }

  @Patch(':id')
  @AnyPermissions('moderation.write', 'support.write', 'reports.write')
  @ApiParam({ name: 'id', format: 'uuid' })
  @ApiOperation({ summary: 'Update status, internal notes, or post a support response' })
  updateTicket(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', new ParseUUIDPipe()) id: string,
    @Body() dto: AdminUpdateSupportTicketDto,
  ) {
    return this.supportService.updateTicketByAdmin(
      staff.id,
      staff.fullName,
      id,
      dto,
    );
  }
}
