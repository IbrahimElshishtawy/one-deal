import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpStatus,
  Param,
  Post,
  UseGuards,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiOperation,
  ApiParam,
  ApiResponse,
  ApiTags,
} from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { SectionMembershipsService } from './section-memberships.service';
import { CreateMembershipApplicationDto } from './dto/section-membership.dto';

@ApiTags('Sections & Onboarding')
@Controller('sections')
export class SectionsController {
  constructor(private readonly service: SectionMembershipsService) {}

  @Get()
  @ApiOperation({ summary: 'List all active marketplace sections and their activity types' })
  @ApiResponse({ status: 200, description: 'Sections returned' })
  listSections() {
    return this.service.listSections();
  }

  @Get(':slug')
  @ApiOperation({ summary: 'Get section details by slug' })
  @ApiParam({ name: 'slug', example: 'real-estate' })
  getSection(@Param('slug') slug: string) {
    return this.service.getSectionBySlug(slug);
  }

  @Get(':slug/business-types')
  @ApiOperation({ summary: 'Get active business activity types for a section' })
  getBusinessTypes(@Param('slug') slug: string) {
    return this.service.getSectionBusinessTypes(slug);
  }

  @Get(':slug/onboarding-config')
  @ApiOperation({
    summary: 'Get dynamic onboarding form fields, documents, and rules for a section',
  })
  getOnboardingConfig(@Param('slug') slug: string) {
    return this.service.getSectionOnboardingConfig(slug);
  }

  @Post(':slug/applications')
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Start a new draft membership application for a section' })
  createApplication(
    @Param('slug') slug: string,
    @Body() dto: CreateMembershipApplicationDto,
    @CurrentUser() user: AuthenticatedUser,
  ) {
    return this.service.createApplication(user.id, slug, dto);
  }
}
