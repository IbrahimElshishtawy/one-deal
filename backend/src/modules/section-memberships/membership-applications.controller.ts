import {
  Body,
  Controller,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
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
import {
  ResubmitMembershipApplicationDto,
  UpdateMembershipApplicationDto,
  UploadMembershipDocumentDto,
} from './dto/section-membership.dto';

@ApiTags('Membership Applications')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller('membership-applications')
export class MembershipApplicationsController {
  constructor(private readonly service: SectionMembershipsService) {}

  @Patch(':id')
  @ApiOperation({ summary: 'Update a draft or needs-more-info membership application' })
  updateApplication(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateMembershipApplicationDto,
    @CurrentUser() user: AuthenticatedUser,
  ) {
    return this.service.updateApplication(user.id, id, dto);
  }

  @Post(':id/submit')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Validate and submit a draft membership application for review' })
  submitApplication(
    @Param('id', ParseUUIDPipe) id: string,
    @CurrentUser() user: AuthenticatedUser,
  ) {
    return this.service.submitApplication(user.id, id);
  }

  @Post(':id/documents')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Attach a verification document to a membership application' })
  uploadDocument(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UploadMembershipDocumentDto,
    @CurrentUser() user: AuthenticatedUser,
  ) {
    return this.service.uploadDocument(user.id, id, dto);
  }

  @Post(':id/resubmit')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Resubmit a rejected or needs-more-information membership application',
  })
  resubmitApplication(
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: ResubmitMembershipApplicationDto,
    @CurrentUser() user: AuthenticatedUser,
  ) {
    return this.service.resubmitApplication(user.id, id, dto);
  }
}
