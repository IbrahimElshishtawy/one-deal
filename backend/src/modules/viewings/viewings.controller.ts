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
import { SellerCapability } from '../../core/enums/domain.enums';
import { RateLimit, RateLimitGuard } from '../../core/guards/rate-limit.guard';
import { RequireSellerCapability } from '../accounts/decorators/require-seller-capability.decorator';
import { SellerAuthorizationGuard } from '../accounts/guards/seller-authorization.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  BookViewingDto,
  CancelViewingBookingDto,
  ReportViewingDto,
} from './dto/booking-actions.dto';
import { CreateViewingDto } from './dto/create-viewing.dto';
import { GetViewingsQueryDto } from './dto/get-viewings-query.dto';
import { UpdateViewingDto } from './dto/update-viewing.dto';
import { OptionalJwtAuthGuard } from './guards/optional-jwt-auth.guard';
import { ViewingsService } from './viewings.service';

@ApiTags('Live Property Viewings')
@Controller('viewings')
export class ViewingsController {
  constructor(private readonly viewingsService: ViewingsService) {}

  @Get()
  @UseGuards(OptionalJwtAuthGuard)
  @ApiOperation({
    summary: 'List live property viewings with search, filters, sorting, and pagination',
  })
  @ApiResponse({ status: 200, description: 'Paginated viewings returned' })
  async listViewings(
    @Query() query: GetViewingsQueryDto,
    @CurrentUser() user?: AuthenticatedUser | null,
  ) {
    return this.viewingsService.listViewings(query, user?.id ?? null);
  }

  @Get(':id')
  @UseGuards(OptionalJwtAuthGuard)
  @ApiOperation({ summary: 'Get property viewing details by ID' })
  @ApiParam({ name: 'id', format: 'uuid' })
  @ApiResponse({ status: 200, description: 'Viewing details returned' })
  @ApiResponse({ status: 404, description: 'Viewing not found' })
  async getViewingById(
    @Param('id', new ParseUUIDPipe()) id: string,
    @CurrentUser() user?: AuthenticatedUser | null,
  ) {
    return this.viewingsService.getViewingById(id, user?.id ?? null);
  }

  @Post()
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard, SellerAuthorizationGuard, RateLimitGuard)
  @RequireSellerCapability(SellerCapability.CAN_CREATE_LISTING)
  @RateLimit(15, 60)
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({
    summary: 'Create a live property viewing for an owned published real estate listing',
  })
  @ApiResponse({ status: 201, description: 'Viewing created' })
  @ApiResponse({ status: 400, description: 'Validation or property eligibility error' })
  @ApiResponse({ status: 403, description: 'Seller verification or property ownership required' })
  async createViewing(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateViewingDto,
  ) {
    return this.viewingsService.createViewing(user.id, dto);
  }

  @Patch(':id')
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard, RateLimitGuard)
  @RateLimit(20, 60)
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Update a property viewing (owner seller only)' })
  @ApiParam({ name: 'id', format: 'uuid' })
  @ApiResponse({ status: 200, description: 'Viewing updated' })
  @ApiResponse({ status: 403, description: 'Forbidden — not viewing owner' })
  @ApiResponse({ status: 404, description: 'Viewing not found' })
  async updateViewing(
    @Param('id', new ParseUUIDPipe()) id: string,
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: UpdateViewingDto,
  ) {
    return this.viewingsService.updateViewing(id, user.id, dto);
  }

  @Delete(':id')
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Cancel a property viewing (owner seller only)' })
  @ApiParam({ name: 'id', format: 'uuid' })
  @ApiResponse({ status: 200, description: 'Viewing cancelled' })
  @ApiResponse({ status: 403, description: 'Forbidden — not viewing owner' })
  async cancelViewing(
    @Param('id', new ParseUUIDPipe()) id: string,
    @CurrentUser() user: AuthenticatedUser,
    @Query('reason') reason?: string,
  ) {
    return this.viewingsService.cancelViewing(id, user.id, reason);
  }

  @Post(':id/book')
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard, RateLimitGuard)
  @RateLimit(20, 60)
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Book a slot in a live property viewing (transactional)' })
  @ApiParam({ name: 'id', format: 'uuid' })
  @ApiResponse({ status: 201, description: 'Slot booked' })
  @ApiResponse({ status: 409, description: 'Already booked or viewing full' })
  async bookViewing(
    @Param('id', new ParseUUIDPipe()) id: string,
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: BookViewingDto,
  ) {
    return this.viewingsService.bookViewing(id, user.id, dto);
  }

  @Delete(':id/book')
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Cancel authenticated user booking for a viewing' })
  @ApiParam({ name: 'id', format: 'uuid' })
  @ApiResponse({ status: 200, description: 'Booking cancelled and slot released' })
  async cancelBooking(
    @Param('id', new ParseUUIDPipe()) id: string,
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto?: CancelViewingBookingDto,
  ) {
    return this.viewingsService.cancelBooking(id, user.id, dto);
  }

  @Get(':id/bookings')
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard)
  @ApiOperation({ summary: 'List bookings for a viewing (owner seller only)' })
  @ApiParam({ name: 'id', format: 'uuid' })
  @ApiResponse({ status: 200, description: 'Viewing bookings list returned' })
  @ApiResponse({ status: 403, description: 'Forbidden — not viewing owner' })
  async getViewingBookings(
    @Param('id', new ParseUUIDPipe()) id: string,
    @CurrentUser() user: AuthenticatedUser,
  ) {
    return this.viewingsService.getViewingBookings(id, user.id);
  }

  @Post(':id/report')
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard, RateLimitGuard)
  @RateLimit(10, 60)
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Report a property viewing for admin moderation' })
  @ApiParam({ name: 'id', format: 'uuid' })
  async reportViewing(
    @Param('id', new ParseUUIDPipe()) id: string,
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: ReportViewingDto,
  ) {
    return this.viewingsService.reportViewing(id, user.id, dto);
  }
}
