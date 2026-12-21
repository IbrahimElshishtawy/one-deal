import {
  Body,
  Controller,
  ForbiddenException,
  Headers,
  Param,
  ParseUUIDPipe,
  Post,
  UseGuards,
} from '@nestjs/common';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  CurrentStaff,
  Permissions,
} from '../admin-auth/decorators/permissions.decorator';
import { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';
import { ListingFeedbackService } from '../listings/services/listing-feedback.service';
import { ModerateFeedbackDto } from '../listings/dto/listing-feedback.dto';

@Controller('admin/property-operations/moderation')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
export class AdminFeedbackModerationController {
  constructor(private readonly feedbackService: ListingFeedbackService) {}

  @Post('comments/:id')
  @Permissions('listings.moderate')
  moderateComment(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: ModerateFeedbackDto,
    @Headers('x-request-id') requestId?: string,
  ) {
    if (!staff?.staffId) {
      throw new ForbiddenException('Authenticated staff identity is required');
    }
    return this.feedbackService.moderateComment(staff.staffId, id, dto, requestId);
  }

  @Post('reviews/:id')
  @Permissions('listings.moderate')
  moderateReview(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: ModerateFeedbackDto,
    @Headers('x-request-id') requestId?: string,
  ) {
    if (!staff?.staffId) {
      throw new ForbiddenException('Authenticated staff identity is required');
    }
    return this.feedbackService.moderateReview(staff.staffId, id, dto, requestId);
  }
}
