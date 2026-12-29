import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { EngineeringBuyerController } from './engineering-buyer.controller';
import { EngineeringCommerceService } from './engineering-commerce.service';
import { EngineeringFavoritesService } from './engineering-favorites.service';
import { EngineeringLocationsService } from './engineering-locations.service';

@Module({
  imports: [PrismaModule],
  controllers: [EngineeringBuyerController],
  providers: [
    EngineeringLocationsService,
    EngineeringFavoritesService,
    EngineeringCommerceService,
  ],
  exports: [
    EngineeringLocationsService,
    EngineeringFavoritesService,
    EngineeringCommerceService,
  ],
})
export class EngineeringServicesModule {}
