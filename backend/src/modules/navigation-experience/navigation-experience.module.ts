import { Module } from '@nestjs/common';
import { NavigationExperienceController } from './navigation-experience.controller';
import { NavigationExperienceService } from './navigation-experience.service';

@Module({
  controllers: [NavigationExperienceController],
  providers: [NavigationExperienceService],
  exports: [NavigationExperienceService],
})
export class NavigationExperienceModule {}
