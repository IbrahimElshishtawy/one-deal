import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { EngineeringBuyerController } from './engineering-buyer.controller';
import { EngineeringFavoritesService } from './engineering-favorites.service';
import { EngineeringLocationsService } from './engineering-locations.service';

@Module({
  imports: [PrismaModule],
  controllers: [EngineeringBuyerController],
  providers: [EngineeringLocationsService, EngineeringFavoritesService],
  exports: [EngineeringLocationsService, EngineeringFavoritesService],
})
export class EngineeringServicesModule {}
