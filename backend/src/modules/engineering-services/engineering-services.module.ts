import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { AdminEngineeringController } from './admin-engineering.controller';
import { EngineeringAppointmentsService } from './engineering-appointments.service';
import { EngineeringBudgetService } from './engineering-budget.service';
import { EngineeringBuyerController } from './engineering-buyer.controller';
import { EngineeringCommerceService } from './engineering-commerce.service';
import { EngineeringFavoritesService } from './engineering-favorites.service';
import { EngineeringLibraryService } from './engineering-library.service';
import { EngineeringLocationsService } from './engineering-locations.service';
import { EngineeringProjectsService } from './engineering-projects.service';
import { EngineeringSettingsDisputesService } from './engineering-settings-disputes.service';

@Module({
  imports: [PrismaModule],
  controllers: [EngineeringBuyerController, AdminEngineeringController],
  providers: [
    EngineeringLocationsService,
    EngineeringFavoritesService,
    EngineeringCommerceService,
    EngineeringProjectsService,
    EngineeringBudgetService,
    EngineeringLibraryService,
    EngineeringAppointmentsService,
    EngineeringSettingsDisputesService,
  ],
  exports: [
    EngineeringLocationsService,
    EngineeringFavoritesService,
    EngineeringCommerceService,
    EngineeringProjectsService,
    EngineeringBudgetService,
    EngineeringLibraryService,
    EngineeringAppointmentsService,
    EngineeringSettingsDisputesService,
  ],
})
export class EngineeringServicesModule {}
