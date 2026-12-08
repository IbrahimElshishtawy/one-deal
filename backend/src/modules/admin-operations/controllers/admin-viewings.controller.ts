import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Patch,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { IsBoolean, IsIn, IsOptional, IsString, MaxLength, MinLength } from 'class-validator';
import {
  AnyPermissions,
  CurrentStaff,
} from '../../admin-auth/decorators/permissions.decorator';
import { AdminJwtAuthGuard } from '../../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../../admin-auth/guards/permissions.guard';
import { AuthenticatedStaff } from '../../admin-auth/types/authenticated-staff.type';
import { AdminViewingsService } from '../services/admin-viewings.service';

class SuspendViewingDto {
  @IsString()
  @MinLength(3)
  @MaxLength(500)
  reason!: string;
}

class ResolveViewingReportDto {
  @IsIn(['RESOLVED', 'DISMISSED'])
  decision!: 'RESOLVED' | 'DISMISSED';

  @IsOptional()
  @IsString()
  @MaxLength(500)
  resolutionNotes?: string;

  @IsOptional()
  @IsBoolean()
  suspendViewing?: boolean;
}

@ApiTags('Admin / Live Property Viewings')
@ApiBearerAuth('BearerAuth')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
@Controller('admin/viewings')
export class AdminViewingsController {
  constructor(private readonly service: AdminViewingsService) {}

  @Get('stats')
  @AnyPermissions('viewings.read', 'listings.read', 'analytics.read')
  @ApiOperation({ summary: 'Get aggregated live property viewings statistics' })
  getStats() {
    return this.service.getStats();
  }

  @Get('reports')
  @AnyPermissions('viewings.read', 'reports.read', 'listings.read')
  @ApiOperation({ summary: 'List viewing moderation reports' })
  listReports(
    @Query('page') page?: number,
    @Query('limit') limit?: number,
    @Query('status') status?: string,
  ) {
    return this.service.listReports({ page, limit, status });
  }

  @Patch('reports/:reportId/resolve')
  @AnyPermissions('viewings.manage', 'reports.resolve', 'listings.hide')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Resolve or dismiss a viewing report' })
  resolveReport(
    @Param('reportId', new ParseUUIDPipe()) reportId: string,
    @Body() dto: ResolveViewingReportDto,
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.service.resolveReport(
      reportId,
      staff.id,
      dto.decision,
      dto.resolutionNotes,
      dto.suspendViewing === true,
    );
  }

  @Get()
  @AnyPermissions('viewings.read', 'listings.read')
  @ApiOperation({ summary: 'List all property viewings for admin oversight' })
  listViewings(
    @Query('page') page?: number,
    @Query('limit') limit?: number,
    @Query('q') q?: string,
    @Query('status') status?: string,
    @Query('viewingType') viewingType?: string,
  ) {
    return this.service.listViewings({ page, limit, q, status, viewingType });
  }

  @Get(':id')
  @AnyPermissions('viewings.read', 'listings.read')
  @ApiOperation({ summary: 'Get viewing detail with bookings and reports' })
  getViewingDetail(@Param('id', new ParseUUIDPipe()) id: string) {
    return this.service.getViewingDetail(id);
  }

  @Patch(':id/suspend')
  @AnyPermissions('viewings.manage', 'listings.hide')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Suspend a violating property viewing' })
  suspendViewing(
    @Param('id', new ParseUUIDPipe()) id: string,
    @Body() dto: SuspendViewingDto,
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.service.suspendViewing(id, staff.id, dto.reason);
  }
}
