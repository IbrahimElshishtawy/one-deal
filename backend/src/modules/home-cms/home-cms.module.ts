import { Module } from '@nestjs/common';
import { SecurityAuditService } from '../../core/security/security-audit.service';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { HomeCmsController } from './home-cms.controller';
import { HomeCmsService } from './home-cms.service';

@Module({
  imports: [AdminAuthModule],
  controllers: [HomeCmsController],
  providers: [HomeCmsService, SecurityAuditService],
  exports: [HomeCmsService],
})
export class HomeCmsModule {}
