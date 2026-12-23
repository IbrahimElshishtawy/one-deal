import {
  Body,
  Controller,
  ForbiddenException,
  Get,
  Headers,
  Param,
  Patch,
  Post,
  Put,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiTags } from '@nestjs/swagger';
import { LookDesignStatus } from '@prisma/client';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  AnyPermissions,
  CurrentStaff,
  Permissions,
} from '../admin-auth/decorators/permissions.decorator';
import { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';
import { ElectronicsDecorConfigService } from './electronics-decor-config.service';
import { ElectronicsDecorConfig } from './electronics-decor-config.types';
import {
  ReviewLookDesignDto,
  ShopTheLookService,
  UpsertLookDesignDto,
} from './shop-the-look.service';
import { RoomsService, UpsertRoomCategoryDto } from './rooms.service';
import { ReviewBundleDto, SmartBundlesService } from './smart-bundles.service';
import {
  PreOwnedService,
  ReviewInspectionDto,
  ReviewWarrantyDto,
} from './pre-owned.service';
import {
  HomeLivingMarketplaceService,
  ModerateProductDto,
  UpdateBusinessStatusDto,
} from './home-living-marketplace.service';

@ApiTags('Admin — Electronics & Home Decor')
@Controller('admin/marketplace/electronics-decor')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
export class AdminElectronicsDecorController {
  constructor(
    private readonly configService: ElectronicsDecorConfigService,
    private readonly shopTheLookService: ShopTheLookService,
    private readonly roomsService: RoomsService,
    private readonly smartBundlesService: SmartBundlesService,
    private readonly preOwnedService: PreOwnedService,
    private readonly marketplaceService: HomeLivingMarketplaceService,
  ) {}

  @Get('config')
  @AnyPermissions('home_living.read', 'home_living.settings.manage', 'settings.read')
  getConfig() {
    return this.configService.getAdminConfigWithHistory();
  }

  @Put('config')
  @AnyPermissions('home_living.settings.manage', 'home_living.manage', 'settings.update')
  updateConfig(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Body() body: Partial<ElectronicsDecorConfig>,
    @Headers('x-request-id') requestId?: string,
  ) {
    if (!staff?.staffId) {
      throw new ForbiddenException('Authenticated staff identity is required');
    }
    return this.configService.updateConfig(staff.staffId, body, requestId);
  }

  @Get('overview')
  @AnyPermissions('home_living.read', 'home_living.analytics.read', 'settings.read')
  getOverview() {
    return this.configService.getAdminOverview();
  }

  @Get('stores')
  @AnyPermissions('home_living.read', 'home_living.businesses.manage', 'settings.read')
  getStores() {
    return this.configService.getAdminStores();
  }

  @Get('businesses')
  @AnyPermissions('home_living.read', 'home_living.businesses.manage', 'home_living.manage')
  listBusinesses(
    @Query('q') q?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.marketplaceService.adminListBusinesses({
      q,
      page: page ? Number(page) : undefined,
      limit: limit ? Number(limit) : undefined,
    });
  }

  @Patch('businesses/:businessId/status')
  @AnyPermissions('home_living.businesses.manage', 'home_living.manage')
  updateBusinessStatus(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('businessId') businessId: string,
    @Body() body: UpdateBusinessStatusDto,
    @Headers('x-request-id') requestId?: string,
  ) {
    if (!staff?.staffId) {
      throw new ForbiddenException('Authenticated staff identity is required');
    }
    return this.marketplaceService.adminUpdateBusinessStatus(
      staff.staffId,
      businessId,
      body,
      requestId,
    );
  }

  @Get('products')
  @AnyPermissions('home_living.products.read', 'home_living.read', 'home_living.manage')
  listProducts(
    @Query('status') status?: string,
    @Query('condition') condition?: 'new' | 'used',
    @Query('businessId') businessId?: string,
    @Query('q') q?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.marketplaceService.adminListProducts({
      status,
      condition,
      businessId,
      q,
      page: page ? Number(page) : undefined,
      limit: limit ? Number(limit) : undefined,
    });
  }

  @Patch('products/:id/moderate')
  @AnyPermissions('home_living.products.moderate', 'home_living.manage')
  moderateProduct(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id') id: string,
    @Body() body: ModerateProductDto,
    @Headers('x-request-id') requestId?: string,
  ) {
    if (!staff?.staffId) {
      throw new ForbiddenException('Authenticated staff identity is required');
    }
    return this.marketplaceService.adminModerateProduct(
      staff.staffId,
      id,
      body,
      requestId,
    );
  }

  @Get('looks')
  @Permissions('settings.read')
  listLooks(@Query('status') status?: LookDesignStatus) {
    return this.shopTheLookService.adminListLooks(status);
  }

  @Post('looks')
  @Permissions('settings.update')
  createLook(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Body() body: UpsertLookDesignDto,
  ) {
    if (!staff?.staffId) {
      throw new ForbiddenException('Authenticated staff identity is required');
    }
    return this.shopTheLookService.adminCreateLook(staff.staffId, body);
  }

  @Put('looks/:id/review')
  @Permissions('settings.update')
  reviewLook(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id') id: string,
    @Body() body: ReviewLookDesignDto,
  ) {
    if (!staff?.staffId) {
      throw new ForbiddenException('Authenticated staff identity is required');
    }
    return this.shopTheLookService.adminReviewLook(staff.staffId, id, body);
  }

  @Get('rooms')
  @Permissions('settings.read')
  listRooms() {
    return this.roomsService.adminListRooms();
  }

  @Post('rooms')
  @Permissions('settings.update')
  createRoom(@Body() body: UpsertRoomCategoryDto) {
    return this.roomsService.adminCreateRoom(body);
  }

  @Put('rooms/:id')
  @Permissions('settings.update')
  updateRoom(
    @Param('id') id: string,
    @Body() body: Partial<UpsertRoomCategoryDto>,
  ) {
    return this.roomsService.adminUpdateRoom(id, body);
  }

  @Get('bundles')
  @AnyPermissions('home_living.read', 'home_living.packages.moderate', 'home_living.manage', 'settings.read')
  listBundles(@Query('status') status?: any) {
    return this.smartBundlesService.adminListBundles(status);
  }

  @Put('bundles/:id/review')
  @AnyPermissions('home_living.packages.moderate', 'home_living.manage', 'settings.update')
  reviewBundle(@Param('id') id: string, @Body() body: ReviewBundleDto) {
    return this.smartBundlesService.adminReviewBundle(id, body);
  }

  @Post('pre-owned/:listingId/inspection')
  @Permissions('settings.update')
  recordInspection(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('listingId') listingId: string,
    @Body() body: ReviewInspectionDto,
  ) {
    if (!staff?.staffId) {
      throw new ForbiddenException('Authenticated staff identity is required');
    }
    return this.preOwnedService.adminRecordInspection(
      staff.staffId,
      listingId,
      body,
    );
  }

  @Post('pre-owned/:listingId/warranty')
  @Permissions('settings.update')
  recordWarranty(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('listingId') listingId: string,
    @Body() body: ReviewWarrantyDto,
  ) {
    if (!staff?.staffId) {
      throw new ForbiddenException('Authenticated staff identity is required');
    }
    return this.preOwnedService.adminRecordWarranty(
      staff.staffId,
      listingId,
      body,
    );
  }
}
