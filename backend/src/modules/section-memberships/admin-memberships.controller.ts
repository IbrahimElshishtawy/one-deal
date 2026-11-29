import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOperation,
  ApiTags,
} from '@nestjs/swagger';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  CurrentStaff,
  Permissions,
} from '../admin-auth/decorators/permissions.decorator';
import { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';
import { SectionMembershipsService } from './section-memberships.service';
import {
  AdminApproveApplicationDto,
  AdminListMembershipApplicationsQueryDto,
  AdminRejectApplicationDto,
  AdminRequestInfoDto,
  AdminRestoreMembershipDto,
  AdminSuspendMembershipDto,
  AdminUpdateActivityTypeDto,
  AdminUpdateSectionConfigDto,
} from './dto/section-membership.dto';

@ApiTags('Admin / Section Membership Applications')
@ApiBearerAuth('BearerAuth')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
@Controller('admin')
export class AdminMembershipsController {
  constructor(private readonly service: SectionMembershipsService) {}

  @Get('membership-applications')
  @Permissions('verification.read')
  @ApiOperation({
    summary: 'List membership applications with section, activity, status, and search filters',
  })
  listApplications(@Query() query: AdminListMembershipApplicationsQueryDto) {
    return this.service.adminListApplications(query);
  }

  @Get('membership-applications/:id')
  @Permissions('verification.read')
  @ApiOperation({
    summary: 'Get full membership application details including documents, admin notes, and audit history',
  })
  getApplicationById(@Param('id', ParseUUIDPipe) id: string) {
    return this.service.adminGetApplicationById(id);
  }

  @Post('membership-applications/:id/review')
  @Permissions('verification.read')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Mark a pending application as UNDER_REVIEW' })
  startReview(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.service.adminStartReview(id, staff);
  }

  @Post('membership-applications/:id/approve')
  @Permissions('verification.approve')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Approve a section membership application' })
  approve(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AdminApproveApplicationDto,
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.service.adminApproveApplication(id, dto, staff);
  }

  @Post('membership-applications/:id/reject')
  @Permissions('verification.reject')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Reject a section membership application' })
  reject(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AdminRejectApplicationDto,
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.service.adminRejectApplication(id, dto, staff);
  }

  @Post('membership-applications/:id/request-information')
  @Permissions('verification.read')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Request additional information or documents from applicant' })
  requestInformation(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AdminRequestInfoDto,
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.service.adminRequestInformation(id, dto, staff);
  }

  @Post('membership-applications/:id/suspend')
  @Permissions('verification.reject')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Suspend an approved section membership immediately' })
  suspend(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AdminSuspendMembershipDto,
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.service.adminSuspendMembership(id, dto, staff);
  }

  @Post('membership-applications/:id/restore')
  @Permissions('verification.approve')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Restore a suspended section membership' })
  restore(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: AdminRestoreMembershipDto,
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.service.adminRestoreMembership(id, dto, staff);
  }

  @Patch('sections/:slug/config')
  @Permissions('verification.approve')
  @ApiOperation({ summary: 'Update section onboarding configuration and resubmission rules' })
  updateSectionConfig(
    @Param('slug') slug: string,
    @Body() dto: AdminUpdateSectionConfigDto,
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.service.adminUpdateSectionConfig(slug, dto, staff);
  }

  @Patch('sections/:slug/business-types/:activityId')
  @Permissions('verification.approve')
  @ApiOperation({ summary: 'Update business activity type fields, documents, and permissions' })
  updateActivityType(
    @Param('slug') slug: string,
    @Param('activityId', ParseUUIDPipe) activityId: string,
    @Body() dto: AdminUpdateActivityTypeDto,
    @CurrentStaff() staff: AuthenticatedStaff,
  ) {
    return this.service.adminUpdateActivityType(slug, activityId, dto, staff);
  }
}
