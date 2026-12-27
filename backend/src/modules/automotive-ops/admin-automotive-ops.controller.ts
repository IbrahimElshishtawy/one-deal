import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Put,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { EmergencyRequestStatus } from '@prisma/client';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import { Permissions } from '../admin-auth/decorators/permissions.decorator';
import { AutomotiveOpsService } from './automotive-ops.service';

interface AdminReq {
  user: { id: string };
}

@ApiTags('Admin — Automotive, Featured Services & Listing Detail Config')
@ApiBearerAuth()
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
@Controller('admin/automotive-ops')
export class AdminAutomotiveOpsController {
  constructor(private readonly service: AutomotiveOpsService) {}

  // ── Emergency Service Types ──────────────────────────────────────────────
  @Get('emergency-types')
  @Permissions('automotive.emergency.read')
  @ApiOperation({ summary: 'Admin: list all roadside emergency service types' })
  listEmergencyTypes() {
    return this.service.listEmergencyTypes(false);
  }

  @Post('emergency-types')
  @Permissions('automotive.emergency.manage')
  @ApiOperation({ summary: 'Admin: create roadside emergency service type' })
  createEmergencyType(
    @Req() req: AdminReq,
    @Body() body: {
      slug: string;
      nameAr: string;
      nameEn: string;
      descriptionAr?: string;
      descriptionEn?: string;
      iconKey?: string;
      sortOrder?: number;
      isActive?: boolean;
      availabilityConfig?: Record<string, unknown>;
    },
  ) {
    return this.service.createEmergencyType(req.user.id, body);
  }

  @Patch('emergency-types/:id')
  @Permissions('automotive.emergency.manage')
  @ApiOperation({ summary: 'Admin: update roadside emergency service type' })
  updateEmergencyType(
    @Req() req: AdminReq,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() body: Record<string, unknown>,
  ) {
    return this.service.updateEmergencyType(req.user.id, id, body);
  }

  // ── Emergency Requests ───────────────────────────────────────────────────
  @Get('emergency-requests')
  @Permissions('automotive.emergency.read')
  @ApiOperation({ summary: 'Admin: list roadside emergency requests' })
  listEmergencyRequests(
    @Query('page') page?: string,
    @Query('limit') limit?: string,
    @Query('status') status?: string,
    @Query('serviceTypeId') serviceTypeId?: string,
    @Query('search') search?: string,
  ) {
    return this.service.adminListEmergencyRequests({
      page: page ? Number(page) : 1,
      limit: limit ? Number(limit) : 20,
      status,
      serviceTypeId,
      search,
    });
  }

  @Patch('emergency-requests/:id')
  @Permissions('automotive.emergency.manage')
  @ApiOperation({ summary: 'Admin: assign provider or update status of emergency request' })
  updateEmergencyRequest(
    @Req() req: AdminReq,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() body: {
      status?: EmergencyRequestStatus;
      providerAccountId?: string | null;
      notes?: string;
    },
  ) {
    return this.service.adminUpdateEmergencyRequest(req.user.id, id, body);
  }

  // ── Featured Services ────────────────────────────────────────────────────
  @Get('featured-services')
  @Permissions('services.featured.read')
  @ApiOperation({ summary: 'Admin: list curated featured services' })
  listFeaturedServices(
    @Query('page') page?: string,
    @Query('limit') limit?: string,
    @Query('sectionSlug') sectionSlug?: string,
  ) {
    return this.service.adminListFeaturedServices({
      page: page ? Number(page) : 1,
      limit: limit ? Number(limit) : 20,
      sectionSlug,
    });
  }

  @Post('featured-services')
  @Permissions('services.featured.manage')
  @ApiOperation({ summary: 'Admin: create or update featured service placement' })
  upsertFeaturedService(
    @Req() req: AdminReq,
    @Body() body: {
      listingId: string;
      sectionSlug?: string;
      sortOrder?: number;
      isActive?: boolean;
      startsAt?: string | null;
      endsAt?: string | null;
      badgeTextAr?: string | null;
      badgeTextEn?: string | null;
    },
  ) {
    return this.service.adminUpsertFeaturedService(req.user.id, body);
  }

  @Delete('featured-services/:id')
  @Permissions('services.featured.manage')
  @ApiOperation({ summary: 'Admin: remove featured service placement' })
  deleteFeaturedService(
    @Req() req: AdminReq,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.adminDeleteFeaturedService(req.user.id, id);
  }

  // ── Maintenance Centers ──────────────────────────────────────────────────
  @Get('maintenance-centers')
  @Permissions('automotive.maintenance.read')
  @ApiOperation({ summary: 'Admin: list automotive maintenance centers' })
  listMaintenanceCenters(
    @Query('search') search?: string,
    @Query('page') page?: string,
    @Query('limit') limit?: string,
  ) {
    return this.service.listMaintenanceCenters({
      search,
      page: page ? Number(page) : 1,
      limit: limit ? Number(limit) : 20,
    });
  }

  @Patch('maintenance-centers/:accountId')
  @Permissions('automotive.maintenance.manage')
  @ApiOperation({ summary: 'Admin: update maintenance center featured/ordering/visibility' })
  updateMaintenanceCenter(
    @Req() req: AdminReq,
    @Param('accountId', ParseUUIDPipe) accountId: string,
    @Body() body: { isFeatured?: boolean; sortOrder?: number; isVisible?: boolean },
  ) {
    return this.service.adminUpdateMaintenanceCenter(req.user.id, accountId, body);
  }

  // ── Section Listing Detail Configurations ────────────────────────────────
  @Get('section-detail-configs')
  @Permissions('listings.details_config.read')
  @ApiOperation({ summary: 'Admin: list listing detail configurations across all 6 sections' })
  listSectionDetailConfigs() {
    return this.service.adminListSectionDetailConfigs();
  }

  @Put('section-detail-configs/:sectionSlug')
  @Permissions('listings.details_config.manage')
  @ApiOperation({ summary: 'Admin: update listing detail configuration for a section' })
  upsertSectionDetailConfig(
    @Req() req: AdminReq,
    @Param('sectionSlug') sectionSlug: string,
    @Body() body: {
      fieldsConfig?: unknown[];
      actionsConfig?: unknown[];
      locationConfig?: Record<string, unknown>;
      displayConfig?: Record<string, unknown>;
      isActive?: boolean;
    },
  ) {
    return this.service.adminUpsertSectionDetailConfig(req.user.id, sectionSlug, body);
  }

  // ── Seller Business Activities ───────────────────────────────────────────
  @Get('seller-activities')
  @Permissions('automotive.sellers.read')
  @ApiOperation({ summary: 'Admin: list seller business activity memberships' })
  listSellerActivities(
    @Query('page') page?: string,
    @Query('limit') limit?: string,
    @Query('sectionSlug') sectionSlug?: string,
    @Query('status') status?: string,
    @Query('search') search?: string,
  ) {
    return this.service.adminListSellerActivities({
      page: page ? Number(page) : 1,
      limit: limit ? Number(limit) : 20,
      sectionSlug,
      status,
      search,
    });
  }

  @Patch('seller-activities/:membershipId')
  @Permissions('automotive.sellers.manage')
  @ApiOperation({ summary: 'Admin: update seller business activity membership status' })
  updateSellerActivityStatus(
    @Req() req: AdminReq,
    @Param('membershipId', ParseUUIDPipe) membershipId: string,
    @Body() body: { status: string; notes?: string },
  ) {
    return this.service.adminUpdateSellerActivityStatus(req.user.id, membershipId, body);
  }
}
