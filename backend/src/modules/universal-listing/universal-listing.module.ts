import { Module } from '@nestjs/common';
import { PrismaModule } from '../../core/database/prisma.module';
import { RedisModule } from '../../core/redis/redis.module';
import { AdminAuthModule } from '../admin-auth/admin-auth.module';
import { AdminUleAttributesController } from './controllers/admin-ule-attributes.controller';
import { AdminUleTemplatesController } from './controllers/admin-ule-templates.controller';
import { MarketPricesController } from './controllers/market-prices.controller';
import { UniversalListingController } from './controllers/universal-listing.controller';
import { UleActionExecutionService } from './services/action-execution.service';
import { UleActionPolicyEvaluatorService } from './services/action-policy-evaluator.service';
import { UleAttributeEngineService } from './services/attribute-engine.service';
import { UleAttributeValidatorService } from './services/attribute-validator.service';
import { MarketPricesService } from './services/market-prices.service';
import { UleDiscoveryService } from './services/ule-discovery.service';
import { UleSectionRegistryService } from './services/section-registry.service';
import { UleTemplateBuilderService } from './services/template-builder.service';
import { UniversalListingDetailsService } from './services/universal-listing-details.service';

@Module({
  imports: [PrismaModule, RedisModule, AdminAuthModule],
  controllers: [
    AdminUleAttributesController,
    AdminUleTemplatesController,
    MarketPricesController,
    UniversalListingController,
  ],
  providers: [
    UleSectionRegistryService,
    UleAttributeValidatorService,
    UleAttributeEngineService,
    UleActionPolicyEvaluatorService,
    UleActionExecutionService,
    UleTemplateBuilderService,
    UleDiscoveryService,
    MarketPricesService,
    UniversalListingDetailsService,
  ],
  exports: [
    UleSectionRegistryService,
    UleAttributeValidatorService,
    UleAttributeEngineService,
    UleActionPolicyEvaluatorService,
    UleActionExecutionService,
    UleTemplateBuilderService,
    UleDiscoveryService,
    MarketPricesService,
    UniversalListingDetailsService,
  ],
})
export class UniversalListingModule {}
