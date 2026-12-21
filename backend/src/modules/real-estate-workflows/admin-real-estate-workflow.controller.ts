import {
  Body,
  Controller,
  ForbiddenException,
  Get,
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
  ListWorkflowsQueryDto,
  TransitionWorkflowDto,
} from './dto/real-estate-workflow.dto';
import { RealEstateWorkflowService } from './real-estate-workflow.service';

@Controller('admin/real-estate/workflows')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
export class AdminRealEstateWorkflowController {
  constructor(private readonly service: RealEstateWorkflowService) {}

  @Get('stats')
  @Permissions('orders.read')
  getStats() {
    return this.service.getAdminDashboardStats();
  }

  @Get()
  @Permissions('orders.read')
  list(@Query() query: ListWorkflowsQueryDto) {
    return this.service.listAdminOperations(query);
  }

  @Get(':id')
  @Permissions('orders.read')
  getById(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    if (!staff?.staffId) {
      throw new ForbiddenException('Authenticated staff identity is required');
    }
    return this.service.getByIdForUser(staff.staffId, id, true);
  }

  @Post(':id/transition')
  @Permissions('orders.hold')
  adminTransition(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: TransitionWorkflowDto,
  ) {
    if (!staff?.staffId) {
      throw new ForbiddenException('Authenticated staff identity is required');
    }
    return this.service.transitionWorkflow(staff.staffId, id, dto, true);
  }
}
