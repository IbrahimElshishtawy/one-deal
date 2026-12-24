import { Controller, Get, Param, ParseUUIDPipe, Query } from '@nestjs/common';
import { GetActiveWorkflowQueryDto } from './dto/workflow.dto';
import { WorkflowsService } from './workflows.service';

@Controller('workflows')
export class WorkflowsController {
  constructor(private readonly service: WorkflowsService) {}

  @Get('active')
  getActiveWorkflow(@Query() query: GetActiveWorkflowQueryDto) {
    return this.service.getActiveWorkflow(
      query.sectionSlug,
      query.transactionType,
    );
  }

  @Get('versions/:id')
  getVersionDetails(@Param('id', ParseUUIDPipe) id: string) {
    return this.service.getVersionDetails(id);
  }

  @Get('statuses')
  listStatuses() {
    return this.service.listStatusConfigs();
  }
}
