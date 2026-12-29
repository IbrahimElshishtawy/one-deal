import {
  Body,
  Controller,
  Delete,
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
  ApiParam,
  ApiResponse,
  ApiTags,
} from '@nestjs/swagger';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  CreateEngineeringLocationDto,
  ListEngineeringLocationsQueryDto,
  UpdateEngineeringLocationDto,
} from './dto/engineering-location.dto';
import { ListEngineeringFavoritesQueryDto } from './dto/engineering-favorites.dto';
import {
  EngineeringCompareDto,
  ListEngineeringDocumentsQueryDto,
  ListEngineeringTransactionsQueryDto,
  SubmitEngineeringReviewDto,
} from './dto/engineering-phase3.dto';
import {
  CreateEngineeringProjectDto,
  CreateMilestoneDto,
  InviteProjectMemberDto,
  LinkProjectTransactionDto,
  ListEngineeringProjectsQueryDto,
  RespondInvitationDto,
  ReviewMilestoneDto,
  UpdateEngineeringProjectDto,
  UpdateMilestoneProgressDto,
} from './dto/engineering-projects.dto';
import {
  AddFileVersionDto,
  CreateBudgetItemDto,
  CreateChangeOrderDto,
  CreateProjectFileDto,
  DecideChangeOrderDto,
  ListProjectFilesQueryDto,
  UpdateFileVisibilityDto,
} from './dto/engineering-budget-library.dto';
import {
  CancelAppointmentDto,
  CompleteAppointmentDto,
  CreateEngineeringAppointmentDto,
  ListAppointmentsQueryDto,
  RescheduleAppointmentDto,
} from './dto/engineering-appointments.dto';
import { UpdateEngineeringPreferencesDto } from './dto/engineering-preferences.dto';
import { EngineeringAppointmentsService } from './engineering-appointments.service';
import { EngineeringBudgetService } from './engineering-budget.service';
import { EngineeringCommerceService } from './engineering-commerce.service';
import { EngineeringFavoritesService } from './engineering-favorites.service';
import { EngineeringLibraryService } from './engineering-library.service';
import { EngineeringLocationsService } from './engineering-locations.service';
import { EngineeringProjectsService } from './engineering-projects.service';
import { EngineeringSettingsDisputesService } from './engineering-settings-disputes.service';

@ApiTags('Engineering Services Buyer')
@ApiBearerAuth('BearerAuth')
@UseGuards(JwtAuthGuard)
@Controller('engineering-services')
export class EngineeringBuyerController {
  constructor(
    private readonly locationsService: EngineeringLocationsService,
    private readonly favoritesService: EngineeringFavoritesService,
    private readonly commerceService: EngineeringCommerceService,
    private readonly projectsService: EngineeringProjectsService,
    private readonly budgetService: EngineeringBudgetService,
    private readonly libraryService: EngineeringLibraryService,
    private readonly appointmentsService: EngineeringAppointmentsService,
    private readonly settingsDisputesService: EngineeringSettingsDisputesService,
  ) {}

  // =========================================================================
  // SAVED ENGINEERING LOCATIONS
  // =========================================================================

  @Get('locations')
  @ApiOperation({ summary: 'List current user saved engineering locations' })
  @ApiResponse({ status: 200, description: 'Paginated saved locations' })
  listLocations(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: ListEngineeringLocationsQueryDto,
  ) {
    return this.locationsService.listMyLocations(user.id, query);
  }

  @Post('locations')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Create a new saved engineering location' })
  @ApiResponse({ status: 201, description: 'Saved location created' })
  createLocation(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateEngineeringLocationDto,
  ) {
    return this.locationsService.createLocation(user.id, dto);
  }

  @Patch('locations/:id')
  @ApiOperation({ summary: 'Update a saved engineering location' })
  @ApiParam({ name: 'id', format: 'uuid' })
  updateLocation(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateEngineeringLocationDto,
  ) {
    return this.locationsService.updateLocation(user.id, id, dto);
  }

  @Post('locations/:id/set-default')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Set a saved engineering location as default' })
  @ApiParam({ name: 'id', format: 'uuid' })
  setDefaultLocation(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.locationsService.setDefaultLocation(user.id, id);
  }

  @Delete('locations/:id')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Delete a saved engineering location' })
  @ApiParam({ name: 'id', format: 'uuid' })
  deleteLocation(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.locationsService.deleteLocation(user.id, id);
  }

  // =========================================================================
  // SECTION-ISOLATED ENGINEERING FAVORITES (SERVICES / ENGINEERS / OFFICES)
  // =========================================================================

  @Get('favorites')
  @ApiOperation({
    summary:
      'List section-isolated engineering favorites (services, engineers, offices)',
  })
  listFavorites(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: ListEngineeringFavoritesQueryDto,
  ) {
    return this.favoritesService.listFavorites(user.id, query);
  }

  @Post('favorites/services/:listingId')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Favorite an engineering service listing' })
  @ApiParam({ name: 'listingId', format: 'uuid' })
  addServiceFavorite(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
  ) {
    return this.favoritesService.addServiceFavorite(user.id, listingId);
  }

  @Delete('favorites/services/:listingId')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Remove an engineering service from favorites' })
  @ApiParam({ name: 'listingId', format: 'uuid' })
  removeServiceFavorite(
    @CurrentUser() user: AuthenticatedUser,
    @Param('listingId', ParseUUIDPipe) listingId: string,
  ) {
    return this.favoritesService.removeServiceFavorite(user.id, listingId);
  }

  @Post('favorites/providers/:accountId')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Favorite an approved engineering provider (engineer or office)',
  })
  @ApiParam({ name: 'accountId', format: 'uuid' })
  addProviderFavorite(
    @CurrentUser() user: AuthenticatedUser,
    @Param('accountId', ParseUUIDPipe) accountId: string,
  ) {
    return this.favoritesService.addProviderFavorite(user.id, accountId);
  }

  @Delete('favorites/providers/:accountId')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Remove an engineering provider from favorites' })
  @ApiParam({ name: 'accountId', format: 'uuid' })
  removeProviderFavorite(
    @CurrentUser() user: AuthenticatedUser,
    @Param('accountId', ParseUUIDPipe) accountId: string,
  ) {
    return this.favoritesService.removeProviderFavorite(user.id, accountId);
  }

  // =========================================================================
  // PHASE 3: TRANSACTIONS, DOCUMENT CENTER, COMPARISON & REVIEWS
  // =========================================================================

  @Get('transactions')
  @ApiOperation({
    summary: 'List section-isolated engineering transactions for current buyer',
  })
  listTransactions(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: ListEngineeringTransactionsQueryDto,
  ) {
    return this.commerceService.listBuyerTransactions(user.id, query);
  }

  @Get('documents')
  @ApiOperation({
    summary:
      'Unified Engineering Document Center (agreements, quotes, payment receipts)',
  })
  listDocuments(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: ListEngineeringDocumentsQueryDto,
  ) {
    return this.commerceService.listBuyerDocuments(user.id, query);
  }

  @Post('comparisons')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Compare engineering services, approved providers, or same-request offers',
  })
  compareItems(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: EngineeringCompareDto,
  ) {
    return this.commerceService.compareItems(user.id, dto);
  }

  @Get('reviews')
  @ApiOperation({
    summary: 'List submitted and pending engineering reviews for current buyer',
  })
  listReviews(@CurrentUser() user: AuthenticatedUser) {
    return this.commerceService.listBuyerReviews(user.id);
  }

  @Post('reviews')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({
    summary: 'Submit a verified review for a completed engineering transaction',
  })
  submitReview(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: SubmitEngineeringReviewDto,
  ) {
    return this.commerceService.submitBuyerReview(user.id, dto);
  }

  // =========================================================================
  // PHASE 4: ENGINEERING PROJECTS, MEMBERS & MILESTONES
  // =========================================================================

  @Get('projects')
  @ApiOperation({ summary: 'List engineering projects owned or joined by user' })
  listProjects(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: ListEngineeringProjectsQueryDto,
  ) {
    return this.projectsService.listMyProjects(user.id, query);
  }

  @Post('projects')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Create a new engineering project' })
  createProject(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateEngineeringProjectDto,
  ) {
    return this.projectsService.createProject(user.id, dto);
  }

  @Get('projects/:projectId')
  @ApiOperation({ summary: 'Get engineering project details, members & milestones' })
  @ApiParam({ name: 'projectId', format: 'uuid' })
  getProjectDetail(
    @CurrentUser() user: AuthenticatedUser,
    @Param('projectId', ParseUUIDPipe) projectId: string,
  ) {
    return this.projectsService.getProjectDetail(user.id, projectId);
  }

  @Patch('projects/:projectId')
  @ApiOperation({ summary: 'Update an engineering project (owner only)' })
  @ApiParam({ name: 'projectId', format: 'uuid' })
  updateProject(
    @CurrentUser() user: AuthenticatedUser,
    @Param('projectId', ParseUUIDPipe) projectId: string,
    @Body() dto: UpdateEngineeringProjectDto,
  ) {
    return this.projectsService.updateProject(user.id, projectId, dto);
  }

  @Post('projects/:projectId/transactions')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Link an owned engineering transaction to a project' })
  @ApiParam({ name: 'projectId', format: 'uuid' })
  linkTransaction(
    @CurrentUser() user: AuthenticatedUser,
    @Param('projectId', ParseUUIDPipe) projectId: string,
    @Body() dto: LinkProjectTransactionDto,
  ) {
    return this.projectsService.linkTransaction(user.id, projectId, dto);
  }

  @Post('projects/:projectId/members/invite')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Invite a member to an engineering project' })
  @ApiParam({ name: 'projectId', format: 'uuid' })
  inviteMember(
    @CurrentUser() user: AuthenticatedUser,
    @Param('projectId', ParseUUIDPipe) projectId: string,
    @Body() dto: InviteProjectMemberDto,
  ) {
    return this.projectsService.inviteMember(user.id, projectId, dto);
  }

  @Post('projects/invitations/:memberId/respond')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Accept or reject a project invitation' })
  @ApiParam({ name: 'memberId', format: 'uuid' })
  respondInvitation(
    @CurrentUser() user: AuthenticatedUser,
    @Param('memberId', ParseUUIDPipe) memberId: string,
    @Body() dto: RespondInvitationDto,
  ) {
    return this.projectsService.respondToInvitation(user.id, memberId, dto);
  }

  @Delete('projects/:projectId/members/:memberId')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Revoke a project member (owner only)' })
  @ApiParam({ name: 'projectId', format: 'uuid' })
  @ApiParam({ name: 'memberId', format: 'uuid' })
  revokeMember(
    @CurrentUser() user: AuthenticatedUser,
    @Param('projectId', ParseUUIDPipe) projectId: string,
    @Param('memberId', ParseUUIDPipe) memberId: string,
  ) {
    return this.projectsService.revokeMember(user.id, projectId, memberId);
  }

  @Post('projects/:projectId/milestones')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Create a project milestone (owner only)' })
  @ApiParam({ name: 'projectId', format: 'uuid' })
  createMilestone(
    @CurrentUser() user: AuthenticatedUser,
    @Param('projectId', ParseUUIDPipe) projectId: string,
    @Body() dto: CreateMilestoneDto,
  ) {
    return this.projectsService.createMilestone(user.id, projectId, dto);
  }

  @Patch('projects/:projectId/milestones/:milestoneId/progress')
  @ApiOperation({ summary: 'Update milestone progress (accepted member only)' })
  @ApiParam({ name: 'projectId', format: 'uuid' })
  @ApiParam({ name: 'milestoneId', format: 'uuid' })
  updateMilestoneProgress(
    @CurrentUser() user: AuthenticatedUser,
    @Param('projectId', ParseUUIDPipe) projectId: string,
    @Param('milestoneId', ParseUUIDPipe) milestoneId: string,
    @Body() dto: UpdateMilestoneProgressDto,
  ) {
    return this.projectsService.updateMilestoneProgress(
      user.id,
      projectId,
      milestoneId,
      dto,
    );
  }

  @Post('projects/:projectId/milestones/:milestoneId/review')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Approve or reject a submitted milestone (owner only)' })
  @ApiParam({ name: 'projectId', format: 'uuid' })
  @ApiParam({ name: 'milestoneId', format: 'uuid' })
  reviewMilestone(
    @CurrentUser() user: AuthenticatedUser,
    @Param('projectId', ParseUUIDPipe) projectId: string,
    @Param('milestoneId', ParseUUIDPipe) milestoneId: string,
    @Body() dto: ReviewMilestoneDto,
  ) {
    return this.projectsService.reviewMilestone(
      user.id,
      projectId,
      milestoneId,
      dto,
    );
  }

  // =========================================================================
  // PHASE 5: PROJECT BUDGET & ENGINEERING LIBRARY
  // =========================================================================

  @Get('projects/:projectId/budget/summary')
  @ApiOperation({ summary: 'Get project budget summary & change orders' })
  @ApiParam({ name: 'projectId', format: 'uuid' })
  getBudgetSummary(
    @CurrentUser() user: AuthenticatedUser,
    @Param('projectId', ParseUUIDPipe) projectId: string,
  ) {
    return this.budgetService.getBudgetSummary(user.id, projectId);
  }

  @Post('projects/:projectId/budget/items')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Create a project budget item (owner only)' })
  @ApiParam({ name: 'projectId', format: 'uuid' })
  createBudgetItem(
    @CurrentUser() user: AuthenticatedUser,
    @Param('projectId', ParseUUIDPipe) projectId: string,
    @Body() dto: CreateBudgetItemDto,
  ) {
    return this.budgetService.createBudgetItem(user.id, projectId, dto);
  }

  @Post('projects/:projectId/budget/change-orders')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Request a project change order / additional cost' })
  @ApiParam({ name: 'projectId', format: 'uuid' })
  createChangeOrder(
    @CurrentUser() user: AuthenticatedUser,
    @Param('projectId', ParseUUIDPipe) projectId: string,
    @Body() dto: CreateChangeOrderDto,
  ) {
    return this.budgetService.createChangeOrder(user.id, projectId, dto);
  }

  @Post('projects/:projectId/budget/change-orders/:changeOrderId/decide')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Approve or reject a change order (owner only)' })
  @ApiParam({ name: 'projectId', format: 'uuid' })
  @ApiParam({ name: 'changeOrderId', format: 'uuid' })
  decideChangeOrder(
    @CurrentUser() user: AuthenticatedUser,
    @Param('projectId', ParseUUIDPipe) projectId: string,
    @Param('changeOrderId', ParseUUIDPipe) changeOrderId: string,
    @Body() dto: DecideChangeOrderDto,
  ) {
    return this.budgetService.decideChangeOrder(
      user.id,
      projectId,
      changeOrderId,
      dto,
    );
  }

  @Get('projects/:projectId/files')
  @ApiOperation({ summary: 'List authorized engineering project library files' })
  @ApiParam({ name: 'projectId', format: 'uuid' })
  listProjectFiles(
    @CurrentUser() user: AuthenticatedUser,
    @Param('projectId', ParseUUIDPipe) projectId: string,
    @Query() query: ListProjectFilesQueryDto,
  ) {
    return this.libraryService.listProjectFiles(user.id, projectId, query);
  }

  @Post('projects/:projectId/files')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Register a new engineering project file' })
  @ApiParam({ name: 'projectId', format: 'uuid' })
  createProjectFile(
    @CurrentUser() user: AuthenticatedUser,
    @Param('projectId', ParseUUIDPipe) projectId: string,
    @Body() dto: CreateProjectFileDto,
  ) {
    return this.libraryService.createProjectFile(user.id, projectId, dto);
  }

  @Post('projects/:projectId/files/:fileId/versions')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Add a new version to an engineering project file' })
  @ApiParam({ name: 'projectId', format: 'uuid' })
  @ApiParam({ name: 'fileId', format: 'uuid' })
  addFileVersion(
    @CurrentUser() user: AuthenticatedUser,
    @Param('projectId', ParseUUIDPipe) projectId: string,
    @Param('fileId', ParseUUIDPipe) fileId: string,
    @Body() dto: AddFileVersionDto,
  ) {
    return this.libraryService.addFileVersion(user.id, projectId, fileId, dto);
  }

  @Patch('projects/:projectId/files/:fileId/visibility')
  @ApiOperation({ summary: 'Update file visibility permissions (owner only)' })
  @ApiParam({ name: 'projectId', format: 'uuid' })
  @ApiParam({ name: 'fileId', format: 'uuid' })
  updateFileVisibility(
    @CurrentUser() user: AuthenticatedUser,
    @Param('projectId', ParseUUIDPipe) projectId: string,
    @Param('fileId', ParseUUIDPipe) fileId: string,
    @Body() dto: UpdateFileVisibilityDto,
  ) {
    return this.libraryService.updateFileVisibility(
      user.id,
      projectId,
      fileId,
      dto,
    );
  }

  @Get('projects/:projectId/files/:fileId/download')
  @ApiOperation({ summary: 'Authorize and return short-lived download info for a file' })
  @ApiParam({ name: 'projectId', format: 'uuid' })
  @ApiParam({ name: 'fileId', format: 'uuid' })
  authorizeFileDownload(
    @CurrentUser() user: AuthenticatedUser,
    @Param('projectId', ParseUUIDPipe) projectId: string,
    @Param('fileId', ParseUUIDPipe) fileId: string,
  ) {
    return this.libraryService.authorizeFileDownload(user.id, projectId, fileId);
  }

  // =========================================================================
  // PHASE 6: APPOINTMENTS & INSPECTIONS
  // =========================================================================

  @Get('appointments')
  @ApiOperation({ summary: 'List engineering appointments & inspections for buyer' })
  listAppointments(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: ListAppointmentsQueryDto,
  ) {
    return this.appointmentsService.listBuyerAppointments(user.id, query);
  }

  @Post('appointments')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Request an engineering inspection / appointment' })
  createAppointment(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateEngineeringAppointmentDto,
  ) {
    return this.appointmentsService.createAppointment(user.id, dto);
  }

  @Post('appointments/:id/reschedule')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Request rescheduling an engineering appointment' })
  @ApiParam({ name: 'id', format: 'uuid' })
  rescheduleAppointment(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: RescheduleAppointmentDto,
  ) {
    return this.appointmentsService.rescheduleAppointment(user.id, id, dto);
  }

  @Post('appointments/:id/cancel')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Cancel an engineering appointment' })
  @ApiParam({ name: 'id', format: 'uuid' })
  cancelAppointment(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: CancelAppointmentDto,
  ) {
    return this.appointmentsService.cancelAppointment(user.id, id, dto);
  }

  @Post('appointments/:id/complete')
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Mark an inspection completed and optionally link report file' })
  @ApiParam({ name: 'id', format: 'uuid' })
  completeAppointment(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: CompleteAppointmentDto,
  ) {
    return this.appointmentsService.completeAppointment(user.id, id, dto);
  }

  // =========================================================================
  // PHASE 7: SECTION PREFERENCES & ENGINEERING DISPUTES
  // =========================================================================

  @Get('preferences')
  @ApiOperation({ summary: 'Get Engineering Services section preferences for buyer' })
  getPreferences(@CurrentUser() user: AuthenticatedUser) {
    return this.settingsDisputesService.getMyPreferences(user.id);
  }

  @Patch('preferences')
  @ApiOperation({ summary: 'Update Engineering Services section preferences for buyer' })
  updatePreferences(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: UpdateEngineeringPreferencesDto,
  ) {
    return this.settingsDisputesService.updateMyPreferences(user.id, dto);
  }

  @Get('disputes')
  @ApiOperation({ summary: 'List buyer disputes strictly scoped to Engineering Services' })
  listDisputes(@CurrentUser() user: AuthenticatedUser) {
    return this.settingsDisputesService.listBuyerDisputes(user.id);
  }
}
