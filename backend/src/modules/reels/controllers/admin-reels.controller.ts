import {
  Controller,
  Get,
  Post,
  Param,
  Query,
  Body,
  UseGuards,
  ParseUUIDPipe,
} from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { ReelModerationStatus } from '@prisma/client';
import { AdminJwtAuthGuard } from '../../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../../admin-auth/guards/permissions.guard';
import {
  AnyPermissions,
  CurrentStaff,
} from '../../admin-auth/decorators/permissions.decorator';
import { AuthenticatedStaff } from '../../admin-auth/types/authenticated-staff.type';
import { AdminReelsService } from '../services/admin-reels.service';

@ApiTags('Admin Reels Moderation')
@ApiBearerAuth('BearerAuth')
@Controller('admin/reels')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
export class AdminReelsController {
  constructor(private readonly adminReelsService: AdminReelsService) {}

  @Get()
  @AnyPermissions('reels.read', 'listings.moderate', 'analytics.read')
  @ApiOperation({ summary: 'List reels for admin moderation queue' })
  listReels(
    @Query('page') page?: string,
    @Query('limit') limit?: string,
    @Query('moderationStatus') moderationStatus?: ReelModerationStatus,
    @Query('sectionSlug') sectionSlug?: string,
    @Query('search') search?: string,
  ) {
    return this.adminReelsService.listReels({
      page: page ? Number(page) : 1,
      limit: limit ? Number(limit) : 20,
      moderationStatus,
      sectionSlug,
      search,
    });
  }

  @Get('analytics/summary')
  @AnyPermissions('reels.analytics.read', 'reels.read', 'analytics.read')
  @ApiOperation({ summary: 'Get reels platform analytics summary' })
  getAnalyticsSummary() {
    return this.adminReelsService.getAnalyticsSummary();
  }

  @Post(':id/moderate')
  @AnyPermissions(
    'reels.moderate',
    'reels.approve',
    'reels.reject',
    'reels.unpublish',
    'reels.delete',
    'listings.moderate',
  )
  @ApiOperation({ summary: 'Approve, reject, remove, or restore a reel' })
  moderateReel(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentStaff() staff: AuthenticatedStaff,
    @Body()
    body: {
      action: 'APPROVE' | 'REJECT' | 'REMOVE' | 'RESTORE';
      reason?: string;
    },
  ) {
    return this.adminReelsService.moderateReel(
      id,
      staff.id,
      body.action,
      body.reason,
    );
  }
}
