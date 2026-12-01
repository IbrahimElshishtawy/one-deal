import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { AdPlacementsController } from './ad-placements.controller';
import { AdPlacementsService } from './ad-placements.service';

@Module({
  imports: [PrismaModule, AdminAuthModule],
  controllers: [AdPlacementsController],
  providers: [AdPlacementsService],
  exports: [AdPlacementsService],
})
export class AdPlacementsModule {}
