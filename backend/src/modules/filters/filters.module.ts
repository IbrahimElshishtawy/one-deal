import { Module } from '@nestjs/common';
import { FiltersService } from './filters.service';
import { FilterQueryBuilderService } from './filter-query-builder.service';
import { FiltersController } from './filters.controller';
import { AdminFiltersController } from './admin-filters.controller';

@Module({
  controllers: [FiltersController, AdminFiltersController],
  providers: [FiltersService, FilterQueryBuilderService],
  exports: [FiltersService, FilterQueryBuilderService],
})
export class FiltersModule {}
