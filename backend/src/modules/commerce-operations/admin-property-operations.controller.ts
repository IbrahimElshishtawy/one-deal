import {
  Body,
  Controller,
  ForbiddenException,
  Get,
  Headers,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  CurrentStaff,
  Permissions,
} from '../admin-auth/decorators/permissions.decorator';
import { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';
import {
  AdminPropertyListQueryDto,
  AdminSuspendPropertyDto,
} from './dto/property-operations.dto';
import { PropertyOperationsService } from './property-operations.service';

@Controller('admin/property-operations')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
export class AdminPropertyOperationsController {
  constructor(private readonly service: PropertyOperationsService) {}

  @Get('listings')
  @Permissions('listings.read')
  listProperties(@Query() query: AdminPropertyListQueryDto) {
    return this.service.listProperties(query);
  }

  @Get('bi')
  @Permissions('listings.read')
  getBusinessIntelligence() {
    return this.service.getBusinessIntelligence();
  }

  @Get('listings/:id')
  @Permissions('listings.read')
  getPropertyDetails(@Param('id', ParseUUIDPipe) id: string) {
    return this.service.getPropertyDetails(id);
  }

  @Get('listings/:id/timeline')
  @Permissions('listings.read')
  getPropertyTimeline(@Param('id', ParseUUIDPipe) id: string) {
    return this.service.getPropertyTimeline(id);
  }

  @Post('listings/:id/suspend')
  @Permissions('listings.moderate')
  suspendProperty(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AdminSuspendPropertyDto,
    @Headers('x-request-id') requestId?: string,
  ) {
    if (!staff?.staffId) {
      throw new ForbiddenException('Authenticated staff identity is required');
    }
    return this.service.suspendProperty(staff.staffId, id, dto, requestId);
  }

  @Post('listings/:id/unsuspend')
  @Permissions('listings.moderate')
  unsuspendProperty(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AdminSuspendPropertyDto,
    @Headers('x-request-id') requestId?: string,
  ) {
    if (!staff?.staffId) {
      throw new ForbiddenException('Authenticated staff identity is required');
    }
    return this.service.unsuspendProperty(
      staff.staffId,
      id,
      dto.reason,
      requestId,
    );
  }
}
