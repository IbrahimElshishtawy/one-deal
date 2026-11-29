import {
  Controller,
  Get,
  Param,
  ParseUUIDPipe,
  UseGuards,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOperation,
  ApiTags,
} from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { SectionMembershipsService } from './section-memberships.service';

@ApiTags('Me / Section Memberships & Permissions')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller('me')
export class MeMembershipsController {
  constructor(private readonly service: SectionMembershipsService) {}

  @Get('section-memberships')
  @ApiOperation({ summary: 'List all 6 section memberships and statuses for current user' })
  getMySectionMemberships(@CurrentUser() user: AuthenticatedUser) {
    return this.service.getMySectionMemberships(user.id);
  }

  @Get('section-memberships/:sectionSlug')
  @ApiOperation({ summary: 'Get current user membership status for a specific section' })
  getMySectionMembership(
    @CurrentUser() user: AuthenticatedUser,
    @Param('sectionSlug') sectionSlug: string,
  ) {
    return this.service.getMySectionMembership(user.id, sectionSlug);
  }

  @Get('membership-applications')
  @ApiOperation({ summary: 'List all membership applications submitted by current user' })
  listMyApplications(@CurrentUser() user: AuthenticatedUser) {
    return this.service.listMyApplications(user.id);
  }

  @Get('membership-applications/:id')
  @ApiOperation({ summary: 'Get single membership application details (user-safe)' })
  getMyApplicationById(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.service.getMyApplicationById(user.id, id);
  }

  @Get('permissions')
  @ApiOperation({ summary: 'Get authoritative section-scoped permissions for current user' })
  getMyPermissions(@CurrentUser() user: AuthenticatedUser) {
    return this.service.getMyPermissions(user.id);
  }

  @Get('sections/:sectionSlug/permissions')
  @ApiOperation({ summary: 'Get authoritative permissions for current user in a section' })
  getMySectionPermissions(
    @CurrentUser() user: AuthenticatedUser,
    @Param('sectionSlug') sectionSlug: string,
  ) {
    return this.service.getMySectionPermissions(user.id, sectionSlug);
  }
}
