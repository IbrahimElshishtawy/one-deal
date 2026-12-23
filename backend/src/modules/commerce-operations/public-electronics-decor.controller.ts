import { Controller, Get, Param, Query } from '@nestjs/common';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import { ElectronicsDecorConfigService } from './electronics-decor-config.service';
import { ShopTheLookService } from './shop-the-look.service';
import { RoomsService } from './rooms.service';
import { SmartBundlesService } from './smart-bundles.service';
import { PreOwnedService } from './pre-owned.service';
import { AppliancesDiscoveryService } from './appliances-discovery.service';
import { HomeLivingMarketplaceService } from './home-living-marketplace.service';

@ApiTags('Marketplace — Electronics & Home Decor')
@Controller('marketplace/electronics-decor')
export class PublicElectronicsDecorController {
  constructor(
    private readonly configService: ElectronicsDecorConfigService,
    private readonly shopTheLookService: ShopTheLookService,
    private readonly roomsService: RoomsService,
    private readonly smartBundlesService: SmartBundlesService,
    private readonly preOwnedService: PreOwnedService,
    private readonly discoveryService: AppliancesDiscoveryService,
    private readonly marketplaceService: HomeLivingMarketplaceService,
  ) {}

  @Get('config')
  @ApiOperation({
    summary:
      'Get active Electronics & Home Decor marketplace configuration (quick categories, home sections, policies, commercial settings, feature flags)',
  })
  getPublicConfig() {
    return this.configService.getConfig();
  }

  @Get('rooms')
  @ApiOperation({
    summary: 'List active Shop by Room categories for Appliances & Decor',
  })
  listRooms(@Query('limit') limit?: string) {
    return this.roomsService.listActiveRooms(limit ? Number(limit) : undefined);
  }

  @Get('rooms/:slug/products')
  @ApiOperation({
    summary: 'Get paginated products belonging to a specific room',
  })
  getRoomProducts(
    @Param('slug') slug: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
    @Query('minPrice') minPrice?: string,
    @Query('maxPrice') maxPrice?: string,
    @Query('sortBy') sortBy?: 'newest' | 'price_asc' | 'price_desc',
  ) {
    return this.roomsService.getRoomProducts(slug, {
      page: page ? Number(page) : undefined,
      limit: limit ? Number(limit) : undefined,
      minPrice: minPrice ? Number(minPrice) : undefined,
      maxPrice: maxPrice ? Number(maxPrice) : undefined,
      sortBy,
    });
  }

  @Get('looks')
  @ApiOperation({
    summary: 'List published Shop The Look designs with live product availability',
  })
  listPublishedLooks(
    @Query('roomSlug') roomSlug?: string,
    @Query('limit') limit?: string,
  ) {
    return this.shopTheLookService.listPublishedLooks({
      roomSlug,
      limit: limit ? Number(limit) : undefined,
    });
  }

  @Get('looks/:id')
  @ApiOperation({
    summary: 'Get a single published Shop The Look design by ID',
  })
  getPublishedLook(@Param('id') id: string) {
    return this.shopTheLookService.getPublishedLookById(id);
  }

  @Get('bundles')
  @ApiOperation({
    summary: 'List published Smart Bundles with live shared inventory availability',
  })
  listBundles(
    @Query('roomSlug') roomSlug?: string,
    @Query('maxBudget') maxBudget?: string,
    @Query('limit') limit?: string,
  ) {
    return this.smartBundlesService.listPublishedBundles({
      roomSlug,
      maxBudget: maxBudget ? Number(maxBudget) : undefined,
      limit: limit ? Number(limit) : undefined,
    });
  }

  @Get('bundles/:id')
  @ApiOperation({
    summary: 'Get a single published Smart Bundle by ID with live stock',
  })
  getBundle(@Param('id') id: string) {
    return this.smartBundlesService.getPublishedBundleById(id);
  }

  @Get('pre-owned')
  @ApiOperation({
    summary: 'List Verified Pre-owned products with strict proof-backed badges',
  })
  listPreOwned(
    @Query('conditionGrade') conditionGrade?: any,
    @Query('inspectedOnly') inspectedOnly?: string,
    @Query('warrantyOnly') warrantyOnly?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.preOwnedService.listPreOwnedProducts({
      conditionGrade,
      inspectedOnly: inspectedOnly === 'true',
      warrantyOnly: warrantyOnly === 'true',
      page: page ? Number(page) : undefined,
      limit: limit ? Number(limit) : undefined,
    });
  }

  @Get('discovery')
  @ApiOperation({
    summary:
      'Pinterest-inspired ranked product discovery feed for Appliances & Decor with cursor pagination',
  })
  getDiscoveryFeed(
    @Query('subcategorySlug') subcategorySlug?: string,
    @Query('q') q?: string,
    @Query('condition') condition?: string,
    @Query('minPrice') minPrice?: string,
    @Query('maxPrice') maxPrice?: string,
    @Query('hasDiscount') hasDiscount?: string,
    @Query('hasWarranty') hasWarranty?: string,
    @Query('governorateId') governorateId?: string,
    @Query('cityId') cityId?: string,
    @Query('preferredCategories') preferredCategories?: string,
    @Query('cursor') cursor?: string,
    @Query('limit') limit?: string,
  ) {
    return this.discoveryService.getDiscoveryFeed({
      subcategorySlug,
      q,
      condition,
      minPrice: minPrice ? Number(minPrice) : undefined,
      maxPrice: maxPrice ? Number(maxPrice) : undefined,
      hasDiscount: hasDiscount === 'true',
      hasWarranty: hasWarranty === 'true',
      governorateId: governorateId ? Number(governorateId) : undefined,
      cityId: cityId ? Number(cityId) : undefined,
      preferredCategories: preferredCategories
        ? preferredCategories.split(',').map((s) => s.trim()).filter(Boolean)
        : undefined,
      cursor,
      limit: limit ? Number(limit) : undefined,
    });
  }

  @Get('daily-highlights')
  @ApiOperation({
    summary:
      'Get deduplicated Daily Discoveries, Trending Products, and New Arrivals for Appliances & Decor',
  })
  getDailyHighlights(@Query('limit') limit?: string) {
    return this.discoveryService.getDailyHighlights(
      limit ? Number(limit) : undefined,
    );
  }

  @Get('collections')
  @ApiOperation({
    summary: 'List editorial discovery collections for Appliances & Decor',
  })
  listEditorialCollections(@Query('limit') limit?: string) {
    return this.discoveryService.listEditorialCollections(
      limit ? Number(limit) : undefined,
    );
  }

  @Get('collections/:slug')
  @ApiOperation({
    summary:
      'Get editorial collection details with cursor-paginated ranked products',
  })
  getCollectionDetails(
    @Param('slug') slug: string,
    @Query('cursor') cursor?: string,
    @Query('limit') limit?: string,
  ) {
    return this.discoveryService.getCollectionDetails(slug, {
      cursor,
      limit: limit ? Number(limit) : undefined,
    });
  }

  @Get('products/:id/similar')
  @ApiOperation({
    summary:
      'Get similar Appliances & Decor products strictly isolated to the section',
  })
  getSimilarProducts(
    @Param('id') id: string,
    @Query('limit') limit?: string,
  ) {
    return this.discoveryService.getSimilarProducts(
      id,
      limit ? Number(limit) : undefined,
    );
  }

  @Get('businesses')
  @ApiOperation({
    summary: 'List Home & Living Business Profiles with pagination and filters',
  })
  listBusinesses(
    @Query('q') q?: string,
    @Query('city') city?: string,
    @Query('businessType') businessType?: string,
    @Query('verifiedOnly') verifiedOnly?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.marketplaceService.listPublicBusinesses({
      q,
      city,
      businessType,
      verifiedOnly: verifiedOnly === 'true',
      page: page ? Number(page) : undefined,
      limit: limit ? Number(limit) : undefined,
    });
  }

  @Get('businesses/:businessId')
  @ApiOperation({
    summary: 'Get public Home & Living Business Profile by businessId',
  })
  getBusinessProfile(@Param('businessId') businessId: string) {
    return this.marketplaceService.getPublicBusinessProfile(businessId);
  }

  @Get('businesses/:businessId/products')
  @ApiOperation({
    summary: 'List paginated active products for a Home & Living Business',
  })
  listBusinessProducts(
    @Param('businessId') businessId: string,
    @Query('condition') condition?: 'new' | 'used',
    @Query('minPrice') minPrice?: string,
    @Query('maxPrice') maxPrice?: string,
    @Query('sortBy') sortBy?: 'newest' | 'price_asc' | 'price_desc',
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.marketplaceService.listBusinessProducts(businessId, {
      condition,
      minPrice: minPrice ? Number(minPrice) : undefined,
      maxPrice: maxPrice ? Number(maxPrice) : undefined,
      sortBy,
      page: page ? Number(page) : undefined,
      limit: limit ? Number(limit) : undefined,
    });
  }
}
