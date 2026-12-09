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
  Res,
  Headers,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { FastifyReply } from 'fastify';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  Permissions,
  CurrentStaff,
} from '../admin-auth/decorators/permissions.decorator';
import { OnboardingCmsService } from './onboarding-cms.service';
import {
  CreateOnboardingSlideDto,
  PublishOnboardingDto,
  ReorderOnboardingSlidesDto,
  UpdateOnboardingSlideDto,
} from './dto/onboarding-cms.dto';

@ApiTags('Onboarding CMS')
@Controller()
export class OnboardingCmsController {
  constructor(private readonly onboardingService: OnboardingCmsService) {}

  @Get('onboarding/published')
  @ApiOperation({ summary: 'Get published onboarding slides (public, ETag-cached)' })
  async getPublished(
    @Headers('if-none-match') ifNoneMatch: string | undefined,
    @Res({ passthrough: true }) reply: FastifyReply,
  ) {
    const data = await this.onboardingService.getPublishedOnboarding();
    const etag = `"${data.etag}"`;
    reply.header('ETag', etag);
    reply.header('Cache-Control', 'public, max-age=60');
    if (ifNoneMatch && ifNoneMatch.replace(/^W\//, '') === etag) {
      reply.code(304);
      return;
    }
    return data;
  }

  @Get('admin/onboarding/versions')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.read')
  @ApiBearerAuth('BearerAuth')
  async listVersions() {
    return this.onboardingService.listVersions();
  }

  @Get('admin/onboarding/draft')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.read')
  @ApiBearerAuth('BearerAuth')
  async getDraft(@CurrentStaff('id') staffId: string) {
    return this.onboardingService.getOrCreateDraft(staffId);
  }

  @Get('admin/onboarding/versions/:id')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.read')
  @ApiBearerAuth('BearerAuth')
  async getVersion(@Param('id', ParseUUIDPipe) id: string) {
    return this.onboardingService.getVersionById(id);
  }

  @Post('admin/onboarding/draft/slides')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.update')
  @ApiBearerAuth('BearerAuth')
  async createSlide(
    @Body() dto: CreateOnboardingSlideDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.onboardingService.createSlide(dto, staffId);
  }

  @Patch('admin/onboarding/draft/slides/:slideId')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.update')
  @ApiBearerAuth('BearerAuth')
  async updateSlide(
    @Param('slideId', ParseUUIDPipe) slideId: string,
    @Body() dto: UpdateOnboardingSlideDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.onboardingService.updateSlide(slideId, dto, staffId);
  }

  @Delete('admin/onboarding/draft/slides/:slideId')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.update')
  @ApiBearerAuth('BearerAuth')
  async deleteSlide(
    @Param('slideId', ParseUUIDPipe) slideId: string,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.onboardingService.deleteSlide(slideId, staffId);
  }

  @Put('admin/onboarding/draft/reorder')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.update')
  @ApiBearerAuth('BearerAuth')
  async reorderSlides(
    @Body() dto: ReorderOnboardingSlidesDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.onboardingService.reorderDraftSlides(dto, staffId);
  }

  @Post('admin/onboarding/draft/publish')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.publish')
  @ApiBearerAuth('BearerAuth')
  async publishDraft(
    @Body() dto: PublishOnboardingDto,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.onboardingService.publishDraft(dto, staffId);
  }

  @Post('admin/onboarding/versions/:id/unpublish')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.publish')
  @ApiBearerAuth('BearerAuth')
  async unpublish(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.onboardingService.unpublishVersion(id, staffId);
  }

  @Post('admin/onboarding/versions/:id/rollback')
  @UseGuards(AdminJwtAuthGuard, PermissionsGuard)
  @Permissions('mobile_config.publish')
  @ApiBearerAuth('BearerAuth')
  async rollback(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentStaff('id') staffId: string,
  ) {
    return this.onboardingService.rollbackToVersion(id, staffId);
  }
}
