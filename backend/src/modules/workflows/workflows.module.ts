import { Module } from '@nestjs/common';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { WorkflowsService } from './workflows.service';
import { WorkflowsController } from './workflows.controller';
import { AdminWorkflowsController } from './admin-workflows.controller';

@Module({
  imports: [AdminAuthModule],
  controllers: [WorkflowsController, AdminWorkflowsController],
  providers: [WorkflowsService],
  exports: [WorkflowsService],
})
export class WorkflowsModule {}
