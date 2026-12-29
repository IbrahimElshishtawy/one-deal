import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { EngineeringBudgetService } from './engineering-budget.service';
import { EngineeringBuyerController } from './engineering-buyer.controller';
import { EngineeringCommerceService } from './engineering-commerce.service';
import { EngineeringFavoritesService } from './engineering-favorites.service';
import { EngineeringLibraryService } from './engineering-library.service';
import { EngineeringLocationsService } from './engineering-locations.service';
import { EngineeringProjectsService } from './engineering-projects.service';

@Module({
  imports: [PrismaModule],
  controllers: [EngineeringBuyerController],
  providers: [
    EngineeringLocationsService,
    EngineeringFavoritesService,
    EngineeringCommerceService,
    EngineeringProjectsService,
    EngineeringBudgetService,
    EngineeringLibraryService,
  ],
  exports: [
    EngineeringLocationsService,
    EngineeringFavoritesService,
    EngineeringCommerceService,
    EngineeringProjectsService,
    EngineeringBudgetService,
    EngineeringLibraryService,
  ],
})
export class EngineeringServicesModule {}
