import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { AutomotiveOpsService } from './automotive-ops.service';
import { AutomotiveOpsController } from './automotive-ops.controller';
import { AdminAutomotiveOpsController } from './admin-automotive-ops.controller';
import { AutomotiveGarageService } from './automotive-garage.service';
import { AutomotiveGarageController } from './automotive-garage.controller';
import { AutomotiveWorkspaceService } from './automotive-workspace.service';
import { AutomotiveWorkspaceController } from './automotive-workspace.controller';
import { AutomotiveMaintenanceService } from './automotive-maintenance.service';
import { AutomotiveMaintenanceController } from './automotive-maintenance.controller';

@Module({
  imports: [PrismaModule],
  controllers: [
    AutomotiveOpsController,
    AdminAutomotiveOpsController,
    AutomotiveGarageController,
    AutomotiveWorkspaceController,
    AutomotiveMaintenanceController,
  ],
  providers: [
    AutomotiveOpsService,
    AutomotiveGarageService,
    AutomotiveWorkspaceService,
    AutomotiveMaintenanceService,
  ],
  exports: [
    AutomotiveOpsService,
    AutomotiveGarageService,
    AutomotiveWorkspaceService,
    AutomotiveMaintenanceService,
  ],
})
export class AutomotiveOpsModule {}
