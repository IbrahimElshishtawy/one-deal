import {
  Controller,
  Get,
  Post,
  Param,
  Query,
  Body,
  UseGuards,
  ParseUUIDPipe,
  ForbiddenException,
} from '@nestjs/common';
import { ApiTags, ApiBearerAuth, ApiOperation } from '@nestjs/swagger';
import { AdminJwtAuthGuard } from '../../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../../admin-auth/guards/permissions.guard';
import {
  AnyPermissions,
  CurrentStaff,
} from '../../admin-auth/decorators/permissions.decorator';
import { AuthenticatedStaff } from '../../admin-auth/types/authenticated-staff.type';
import { AdminReelsService } from '../services/admin-reels.service';
import { AdminReelsQueryDto, ModerateReelDto } from '../dto/reels.dto';

@ApiTags('Admin Reels Moderation')
@ApiBearerAuth('BearerAuth')
@Controller('admin/reels')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
export class AdminReelsController {
  constructor(private readonly adminReelsService: AdminReelsService) {}

  @Get()
  @AnyPermissions('reels.read', 'listings.moderate', 'analytics.read')
  @ApiOperation({ summary: 'List reels for admin moderation queue' })
  listReels(@Query() query: AdminReelsQueryDto) {
    return this.adminReelsService.listReels({
      page: query.page ?? 1,
      limit: query.limit ?? 20,
      moderationStatus: query.moderationStatus,
      sectionSlug: query.sectionSlug,
      search: query.search,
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
    @Body() body: ModerateReelDto,
  ) {
    const granted = new Set(staff.permissions);
    const moderator = ['reels.moderate', 'listings.moderate'].some((p) =>
      granted.has(p),
    );
    const actionPermissions: Record<ModerateReelDto['action'], string[]> = {
      APPROVE: ['reels.approve'],
      REJECT: ['reels.reject'],
      REMOVE: ['reels.delete', 'reels.unpublish'],
      RESTORE: ['reels.approve'],
    };
    if (
      !moderator &&
      !actionPermissions[body.action].some((permission) =>
        granted.has(permission),
      )
    ) {
      throw new ForbiddenException(
        `Access denied for reel moderation action ${body.action}`,
      );
    }

    return this.adminReelsService.moderateReel(
      id,
      staff.id,
      body.action,
      body.reason,
    );
  }
}
