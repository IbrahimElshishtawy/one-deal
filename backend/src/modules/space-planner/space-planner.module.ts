import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { SpacePlannerController } from './space-planner.controller';
import { SpacePlannerService } from './space-planner.service';

@Module({
  imports: [PrismaModule],
  controllers: [SpacePlannerController],
  providers: [SpacePlannerService],
  exports: [SpacePlannerService],
})
export class SpacePlannerModule {}
