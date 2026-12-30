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
import { AutomotiveActivityService } from './automotive-activity.service';
import { AutomotiveActivityController } from './automotive-activity.controller';
import { AutomotivePurchaseService } from './automotive-purchase.service';
import { AutomotivePurchaseController } from './automotive-purchase.controller';
import { AutomotiveEcosystemMaintenanceService } from './automotive-ecosystem-maintenance.service';
import { AutomotiveEcosystemMaintenanceController } from './automotive-ecosystem-maintenance.controller';
import { AdminAutomotiveEcosystemService } from './admin-automotive-ecosystem.service';
import { AdminAutomotiveEcosystemController } from './admin-automotive-ecosystem.controller';
import { AutomotiveMaintenanceCenterService } from './automotive-maintenance-center.service';
import { AutomotiveMaintenanceCenterController } from './automotive-maintenance-center.controller';
import { AdminMaintenanceCenterController } from './admin-maintenance-center.controller';
import { AutomotiveMaintenancePaymentService } from './automotive-maintenance-payment.service';
import { AutomotiveMaintenanceChatService } from './automotive-maintenance-chat.service';

@Module({
  imports: [PrismaModule],
  controllers: [
    AutomotiveOpsController,
    AdminAutomotiveOpsController,
    AutomotiveGarageController,
    AutomotiveWorkspaceController,
    AutomotiveMaintenanceController,
    AutomotiveActivityController,
    AutomotivePurchaseController,
    AutomotiveEcosystemMaintenanceController,
    AdminAutomotiveEcosystemController,
    AutomotiveMaintenanceCenterController,
    AdminMaintenanceCenterController,
  ],
  providers: [
    AutomotiveOpsService,
    AutomotiveGarageService,
    AutomotiveWorkspaceService,
    AutomotiveMaintenanceService,
    AutomotiveActivityService,
    AutomotivePurchaseService,
    AutomotiveEcosystemMaintenanceService,
    AdminAutomotiveEcosystemService,
    AutomotiveMaintenanceCenterService,
    AutomotiveMaintenancePaymentService,
    AutomotiveMaintenanceChatService,
  ],
  exports: [
    AutomotiveOpsService,
    AutomotiveGarageService,
    AutomotiveWorkspaceService,
    AutomotiveMaintenanceService,
    AutomotiveActivityService,
    AutomotivePurchaseService,
    AutomotiveEcosystemMaintenanceService,
    AdminAutomotiveEcosystemService,
    AutomotiveMaintenanceCenterService,
    AutomotiveMaintenancePaymentService,
    AutomotiveMaintenanceChatService,
  ],
})
export class AutomotiveOpsModule {}
