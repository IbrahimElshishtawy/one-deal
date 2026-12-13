import { Global, Module } from '@nestjs/common';
import { SecurityAuditService } from '../../core/security/security-audit.service';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { AuthPolicyController } from './auth-policy.controller';
import { AuthPolicyService } from './auth-policy.service';

@Global()
@Module({
  imports: [AdminAuthModule],
  controllers: [AuthPolicyController],
  providers: [AuthPolicyService, SecurityAuditService],
  exports: [AuthPolicyService],
})
export class AuthPolicyModule {}
