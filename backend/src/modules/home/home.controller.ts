import { Controller, Get, Param, Query } from '@nestjs/common';
import { ApiTags, ApiOperation, ApiResponse } from '@nestjs/swagger';
import { HomeService } from './home.service';
import { HomeQueryDto } from './dto/home-query.dto';

@ApiTags('Home')
@Controller('home')
export class HomeController {
  constructor(private readonly homeService: HomeService) {}

  @Get()
  @ApiOperation({
    summary:
      'Get aggregated Home Feed (categories, featured, latest, recommended, promotions)',
  })
  @ApiResponse({ status: 200, description: 'Aggregated home feed returned' })
  async getHomeFeed(@Query() query: HomeQueryDto) {
    return this.homeService.getHomeFeed(query);
  }

  @Get('featured')
  @ApiOperation({ summary: 'Get featured/promoted products' })
  @ApiResponse({ status: 200, description: 'Featured products returned' })
  async getFeatured(@Query() query: HomeQueryDto) {
    return this.homeService.getFeaturedListings(query);
  }

  @Get('latest')
  @ApiOperation({ summary: 'Get latest published products' })
  @ApiResponse({ status: 200, description: 'Latest products returned' })
  async getLatest(@Query() query: HomeQueryDto) {
    return this.homeService.getLatestListings(query);
  }

  @Get('recommended')
  @ApiOperation({ summary: 'Get recommended products based on engagement' })
  @ApiResponse({ status: 200, description: 'Recommended products returned' })
  async getRecommended(@Query() query: HomeQueryDto) {
    return this.homeService.getRecommendedListings(query);
  }

  @Get('most-requested-services')
  @ApiOperation({
    summary: 'Get most requested services ranked by real demand signals',
  })
  @ApiResponse({
    status: 200,
    description: 'Most requested services returned',
  })
  async getMostRequestedServices(@Query() query: HomeQueryDto) {
    return this.homeService.getMostRequestedServices(query);
  }

  @Get('most-requested-offers')
  @ApiOperation({
    summary: 'Get most requested offers ranked by real demand signals',
  })
  @ApiResponse({
    status: 200,
    description: 'Most requested offers returned',
  })
  async getMostRequestedOffers(@Query() query: HomeQueryDto) {
    return this.homeService.getMostRequestedOffers(query);
  }

  @Get('categories')
  @ApiOperation({
    summary:
      'Get popular root categories with subcategories and listing counts',
  })
  @ApiResponse({ status: 200, description: 'Popular categories returned' })
  async getPopularCategories() {
    return this.homeService.getPopularCategories();
  }

  @Get('sections/:sectionSlug')
  @ApiOperation({
    summary:
      'Get server-driven Section Home Feed (subcategories, promotions, live previews, featured, latest, providers, filterConfig)',
  })
  @ApiResponse({ status: 200, description: 'Section home feed returned' })
  @ApiResponse({ status: 404, description: 'Section not found' })
  async getSectionHome(
    @Param('sectionSlug') sectionSlug: string,
    @Query() query: HomeQueryDto,
  ) {
    return this.homeService.getSectionHome(sectionSlug, query);
  }

  @Get('stores')
  @ApiOperation({
    summary:
      'Get Global Stores Directory grouped dynamically by active marketplace departments',
  })
  @ApiResponse({ status: 200, description: 'Global stores directory returned' })
  async getGlobalStoresDirectory(
    @Query('q') q?: string,
    @Query('limitPerDepartment') limitPerDepartment?: string,
  ) {
    return this.homeService.getGlobalStoresDirectory({
      q,
      limitPerDepartment: Number(limitPerDepartment) || 6,
    });
  }

  @Get('sections/:sectionSlug/stores')
  @ApiOperation({
    summary:
      'Get paginated, department-isolated stores with published products in this section',
  })
  @ApiResponse({ status: 200, description: 'Department stores returned' })
  async getSectionStores(
    @Param('sectionSlug') sectionSlug: string,
    @Query('q') q?: string,
    @Query('sort') sort?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.homeService.getSectionStores(sectionSlug, {
      q,
      sort,
      page: Number(page) || 1,
      limit: Number(limit) || 20,
    });
  }

  @Get('sections/:sectionSlug/stores/:accountId')
  @ApiOperation({
    summary:
      'Get store profile and its published products strictly isolated to this section',
  })
  @ApiResponse({ status: 200, description: 'Store profile & products returned' })
  @ApiResponse({ status: 404, description: 'Store not found in section' })
  async getSectionStoreProfile(
    @Param('sectionSlug') sectionSlug: string,
    @Param('accountId') accountId: string,
    @Query('q') q?: string,
    @Query('sort') sort?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
    @Query('minPrice') minPrice?: string,
    @Query('maxPrice') maxPrice?: string,
    @Query('condition') condition?: string,
    @Query('subcategorySlug') subcategorySlug?: string,
  ) {
    return this.homeService.getSectionStoreProfile(sectionSlug, accountId, {
      q,
      sort,
      page: Number(page) || 1,
      limit: Number(limit) || 20,
      minPrice: minPrice ? Number(minPrice) : undefined,
      maxPrice: maxPrice ? Number(maxPrice) : undefined,
      condition,
      subcategorySlug,
    });
  }
}
