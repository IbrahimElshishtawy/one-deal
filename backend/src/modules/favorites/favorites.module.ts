import { Module } from '@nestjs/common';
import { FavoritesController } from './favorites.controller';
import { FavoritesService } from './favorites.service';
import { BuyerCollectionsService } from './buyer-collections.service';
import { BuyerComparisonService } from './buyer-comparison.service';
import { PrismaModule } from '../../core/database/prisma.module';

@Module({
  imports: [PrismaModule],
  controllers: [FavoritesController],
  providers: [
    FavoritesService,
    BuyerCollectionsService,
    BuyerComparisonService,
  ],
  exports: [
    FavoritesService,
    BuyerCollectionsService,
    BuyerComparisonService,
  ],
})
export class FavoritesModule {}
