import { Module } from '@nestjs/common';
import { SecurityAuditService } from '../../core/security/security-audit.service';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { OnboardingCmsController } from './onboarding-cms.controller';
import { OnboardingCmsService } from './onboarding-cms.service';

@Module({
  imports: [AdminAuthModule],
  controllers: [OnboardingCmsController],
  providers: [OnboardingCmsService, SecurityAuditService],
  exports: [OnboardingCmsService],
})
export class OnboardingCmsModule {}
