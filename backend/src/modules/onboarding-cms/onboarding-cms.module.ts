import { Module } from '@nestjs/common';
import { OnboardingCmsController } from './onboarding-cms.controller';
import { OnboardingCmsService } from './onboarding-cms.service';

@Module({
  controllers: [OnboardingCmsController],
  providers: [OnboardingCmsService],
  exports: [OnboardingCmsService],
})
export class OnboardingCmsModule {}
