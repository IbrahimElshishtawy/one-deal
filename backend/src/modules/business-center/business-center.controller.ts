import {
  Body,
  Controller,
  Get,
  Param,
  Patch,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { SectionMembershipsService } from '../section-memberships/section-memberships.service';
import { SellerSettingsService } from '../seller-settings/seller-settings.service';
import { UpdateBusinessProfileDto } from '../seller-settings/dto/seller-settings.dto';
import {
  BusinessAnalyticsQueryDto,
  BusinessConversationsQueryDto,
  BusinessInquiriesQueryDto,
  BusinessListingsQueryDto,
} from './dto/business-center.dto';
import { BusinessOverviewService } from './services/business-overview.service';
import { BusinessActivitiesService } from './services/business-activities.service';
import { BusinessListingsService } from './services/business-listings.service';
import { BusinessInquiriesService } from './services/business-inquiries.service';
import { BusinessConversationsService } from './services/business-conversations.service';
import { BusinessAnalyticsService } from './services/business-analytics.service';

@ApiTags('Business Activity Center')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller('business-center')
export class BusinessCenterController {
  constructor(
    private readonly overviewService: BusinessOverviewService,
    private readonly activitiesService: BusinessActivitiesService,
    private readonly listingsService: BusinessListingsService,
    private readonly inquiriesService: BusinessInquiriesService,
    private readonly conversationsService: BusinessConversationsService,
    private readonly analyticsService: BusinessAnalyticsService,
    private readonly membershipsService: SectionMembershipsService,
    private readonly sellerSettingsService: SellerSettingsService,
  ) {}

  @Get('overview')
  @ApiOperation({ summary: 'Get aggregated Business Activity Center overview and quick actions' })
  getOverview(@CurrentUser() user: AuthenticatedUser) {
    return this.overviewService.getOverview(user.id);
  }

  @Get('activities')
  @ApiOperation({ summary: 'List all section memberships and business activities for the user' })
  getActivities(@CurrentUser() user: AuthenticatedUser) {
    return this.activitiesService.listActivities(user.id);
  }

  @Get('activities/:activityId')
  @ApiOperation({ summary: 'Get detailed information and permissions for a business activity' })
  getActivityDetails(
    @CurrentUser() user: AuthenticatedUser,
    @Param('activityId') activityId: string,
  ) {
    return this.activitiesService.getActivityDetails(user.id, activityId);
  }

  @Get('listings')
  @ApiOperation({ summary: 'Get authorized business listings summary and paginated list' })
  getListings(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: BusinessListingsQueryDto,
  ) {
    return this.listingsService.getListings(user.id, query);
  }

  @Get('inquiries')
  @ApiOperation({ summary: 'Get authorized customer inquiries and status summary' })
  getInquiries(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: BusinessInquiriesQueryDto,
  ) {
    return this.inquiriesService.getInquiries(user.id, query);
  }

  @Get('conversations')
  @ApiOperation({ summary: 'Get recent authorized business conversations and unread count' })
  getConversations(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: BusinessConversationsQueryDto,
  ) {
    return this.conversationsService.getConversations(user.id, query);
  }

  @Get('analytics')
  @ApiOperation({ summary: 'Get real database-backed business analytics with date range & section filters' })
  getAnalytics(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: BusinessAnalyticsQueryDto,
  ) {
    return this.analyticsService.getAnalytics(user.id, query);
  }

  @Get('applications')
  @ApiOperation({ summary: 'List all membership applications belonging to the authenticated user' })
  getApplications(@CurrentUser() user: AuthenticatedUser) {
    return this.membershipsService.listMyApplications(user.id);
  }

  @Get('settings')
  @ApiOperation({ summary: 'Get authenticated seller business profile & settings' })
  getSettings(@CurrentUser() user: AuthenticatedUser) {
    return this.sellerSettingsService.getBusinessProfile(user.id);
  }

  @Patch('settings')
  @ApiOperation({ summary: 'Update safe, authorized business profile fields' })
  updateSettings(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: UpdateBusinessProfileDto,
  ) {
    return this.sellerSettingsService.updateBusinessProfile(user.id, dto);
  }
}
