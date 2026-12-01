import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Patch,
  Post,
  Put,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import type { FastifyRequest } from 'fastify';
import { PromotionalAdStatus } from '@prisma/client';
import { RateLimit, RateLimitGuard } from '../../core/guards/rate-limit.guard';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  CurrentStaff,
  Permissions,
} from '../admin-auth/decorators/permissions.decorator';
import type { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';
import { AdPlacementsService } from './ad-placements.service';
import {
  AdminListingBoostDto,
  CreatePromotionalAdDto,
  UpdateRankingRuleDto,
  UpsertAdPlacementDto,
} from './dto/ad-placements.dto';

@Controller()
export class AdPlacementsController {
  constructor(private readonly service: AdPlacementsService) {}

  // Public Flutter client endpoints
  @Get('ad-placements/:slotKey')
  @UseGuards(RateLimitGuard)
  @RateLimit(120, 60)
  resolveSlot(
    @Param('slotKey') slotKey: string,
    @Query('categorySlug') categorySlug?: string,
    @Query('audience') audience?: string,
  ) {
    return this.service.resolveSlot(slotKey, { categorySlug, audience });
  }

  @Post('ad-placements/promotional/:id/impression')
  @HttpCode(HttpStatus.OK)
  @UseGuards(RateLimitGuard)
  @RateLimit(180, 60)
  trackImpression(@Param('id') id: string) {
    return this.service.trackPromotionalImpression(id);
  }

  @Post('ad-placements/promotional/:id/click')
  @HttpCode(HttpStatus.OK)
  @UseGuards(RateLimitGuard)
  @RateLimit(120, 60)
  trackClick(@Param('id') id: string) {
    return this.service.trackPromotionalClick(id);
  }

  // Admin Placement Manager & Ranking Engine endpoints
  @Get('admin/ad-placements')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('ad_placements.read')
  listPlacements() {
    return this.service.listPlacements();
  }

  @Post('admin/ad-placements')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('ad_placements.manage')
  upsertPlacement(
    @Body() dto: UpsertAdPlacementDto,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Req() req: FastifyRequest,
  ) {
    return this.service.upsertPlacement(dto, staff.id, req.ip);
  }

  @Get('admin/ad-placements/promotional')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('ad_placements.read')
  listPromotionalAds() {
    return this.service.listPromotionalAds();
  }

  @Post('admin/ad-placements/promotional')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('ad_placements.manage')
  createPromotionalAd(
    @Body() dto: CreatePromotionalAdDto,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Req() req: FastifyRequest,
  ) {
    return this.service.createPromotionalAd(dto, staff.id, req.ip);
  }

  @Patch('admin/ad-placements/promotional/:id/status')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('ad_placements.publish')
  updatePromotionalStatus(
    @Param('id') id: string,
    @Body('status') status: PromotionalAdStatus,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Req() req: FastifyRequest,
  ) {
    return this.service.updatePromotionalAdStatus(id, status, staff.id, req.ip);
  }

  @Get('admin/ad-placements/ranking-rules')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('ad_placements.read')
  getRankingRule() {
    return this.service.getRankingRule();
  }

  @Put('admin/ad-placements/ranking-rules')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('ad_placements.manage')
  updateRankingRule(
    @Body() dto: UpdateRankingRuleDto,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Req() req: FastifyRequest,
  ) {
    return this.service.updateRankingRule(dto, staff.id, req.ip);
  }

  // Listing pin / feature / extend / priority controls
  @Patch('admin/listings/:id/promotion-controls')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('listings.update')
  updateListingPromotionControls(
    @Param('id') id: string,
    @Body() dto: AdminListingBoostDto,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Req() req: FastifyRequest,
  ) {
    return this.service.updateListingPromotionControls(
      id,
      dto,
      staff.id,
      req.ip,
    );
  }
}
