import {
  Body,
  Controller,
  ForbiddenException,
  Get,
  Headers,
  Param,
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
  ) {}

  @Get('config')
  @Permissions('settings.read')
  getConfig() {
    return this.configService.getAdminConfigWithHistory();
  }

  @Put('config')
  @Permissions('settings.update')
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
  @Permissions('settings.read')
  getOverview() {
    return this.configService.getAdminOverview();
  }

  @Get('stores')
  @Permissions('settings.read')
  getStores() {
    return this.configService.getAdminStores();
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
  @Permissions('settings.read')
  listBundles(@Query('status') status?: any) {
    return this.smartBundlesService.adminListBundles(status);
  }

  @Put('bundles/:id/review')
  @Permissions('settings.update')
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
