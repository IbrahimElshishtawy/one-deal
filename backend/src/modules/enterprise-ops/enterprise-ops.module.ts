import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { EnterpriseOpsController } from './enterprise-ops.controller';
import { EnterpriseOpsService } from './enterprise-ops.service';

@Module({
  imports: [PrismaModule, AdminAuthModule],
  controllers: [EnterpriseOpsController],
  providers: [EnterpriseOpsService],
  exports: [EnterpriseOpsService],
})
export class EnterpriseOpsModule {}
