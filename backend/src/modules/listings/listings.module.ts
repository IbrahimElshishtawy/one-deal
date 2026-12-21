import { Module } from '@nestjs/common';
import { ListingsController } from './listings.controller';
import { ListingFeedbackController } from './listing-feedback.controller';
import { ListingsService } from './listings.service';
import { ListingsCacheService } from './services/listings-cache.service';
import { ListingFeedbackService } from './services/listing-feedback.service';
import { AuthModule } from '../auth/auth.module';
import { AccountsModule } from '../accounts/accounts.module';
import { ViewingsModule } from '../viewings/viewings.module';
import { FiltersModule } from '../filters/filters.module';
import { SearchModule } from '../search/search.module';

@Module({
  imports: [
    AuthModule,
    AccountsModule,
    ViewingsModule,
    FiltersModule,
    SearchModule,
  ],
  controllers: [ListingsController, ListingFeedbackController],
  providers: [ListingsService, ListingsCacheService, ListingFeedbackService],
  exports: [ListingsService, ListingsCacheService, ListingFeedbackService],
})
export class ListingsModule {}
