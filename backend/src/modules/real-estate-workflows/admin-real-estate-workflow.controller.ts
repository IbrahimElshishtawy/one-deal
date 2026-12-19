import {
  Body,
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import {
  ListWorkflowsQueryDto,
  TransitionWorkflowDto,
} from './dto/real-estate-workflow.dto';
import { RealEstateWorkflowService } from './real-estate-workflow.service';

@Controller('admin/real-estate/workflows')
@UseGuards(AdminJwtAuthGuard)
export class AdminRealEstateWorkflowController {
  constructor(private readonly service: RealEstateWorkflowService) {}

  @Get('stats')
  getStats() {
    return this.service.getAdminDashboardStats();
  }

  @Get()
  list(@Query() query: ListWorkflowsQueryDto) {
    return this.service.listAdminOperations(query);
  }

  @Get(':id')
  getById(
    @Req() req: { staff?: { id: string }; user?: { id: string } },
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    const actorId = req.staff?.id ?? req.user?.id ?? '';
    return this.service.getByIdForUser(actorId, id, true);
  }

  @Post(':id/transition')
  adminTransition(
    @Req() req: { staff?: { id: string }; user?: { id: string } },
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: TransitionWorkflowDto,
  ) {
    const actorId = req.staff?.id ?? req.user?.id ?? '';
    return this.service.transitionWorkflow(actorId, id, dto, true);
  }
}
