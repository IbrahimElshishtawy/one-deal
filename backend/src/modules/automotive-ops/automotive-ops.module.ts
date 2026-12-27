import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { AutomotiveOpsService } from './automotive-ops.service';
import { AutomotiveOpsController } from './automotive-ops.controller';
import { AdminAutomotiveOpsController } from './admin-automotive-ops.controller';

@Module({
  imports: [PrismaModule],
  controllers: [AutomotiveOpsController, AdminAutomotiveOpsController],
  providers: [AutomotiveOpsService],
  exports: [AutomotiveOpsService],
})
export class AutomotiveOpsModule {}
