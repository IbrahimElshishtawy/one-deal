import {
  Body,
  Controller,
  ForbiddenException,
  Get,
  Headers,
  HttpCode,
  HttpStatus,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import { SellerAuthorizationGuard } from '../accounts/guards/seller-authorization.guard';
import { RequireSellerCapability } from '../accounts/decorators/require-seller-capability.decorator';
import { SellerCapability } from '../../core/enums/domain.enums';
import { RateLimit, RateLimitGuard } from '../../core/guards/rate-limit.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../auth/decorators/current-user.decorator';
import { AdminJwtAuthGuard } from '../admin-auth/guards/admin-jwt-auth.guard';
import { PermissionsGuard } from '../admin-auth/guards/permissions.guard';
import {
  AnyPermissions,
  CurrentStaff,
} from '../admin-auth/decorators/permissions.decorator';
import { AuthenticatedStaff } from '../admin-auth/types/authenticated-staff.type';
import {
  BookShowroomAppointmentDto,
  CreateReelDto,
  ModerateReelDto,
  ReelsAndShowroomsService,
} from './reels-and-showrooms.service';

@ApiTags('Home & Living — Product Reels & Showroom Appointments')
@Controller('marketplace/electronics-decor')
export class ReelsAndShowroomsController {
  constructor(private readonly service: ReelsAndShowroomsService) {}

  @Get('reels')
  @UseGuards(RateLimitGuard)
  @RateLimit(60, 60, {
    anonymousLimit: 60,
    bucketKey: 'marketplace:electronics-decor:reels:list',
  })
  @ApiOperation({
    summary:
      'List published Home & Living Product Reels with live product availability',
  })
  listPublishedReels(
    @Query('businessId') businessId?: string,
    @Query('limit') limit?: string,
  ) {
    return this.service.listPublishedReels({
      businessId,
      limit: limit ? Number(limit) : undefined,
    });
  }

  @Post('reels')
  @UseGuards(JwtAuthGuard, SellerAuthorizationGuard, RateLimitGuard)
  @RequireSellerCapability(SellerCapability.CAN_CREATE_LISTING)
  @RateLimit(15, 3600, {
    bucketKey: 'marketplace:electronics-decor:reels:create',
  })
  @ApiBearerAuth('BearerAuth')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Submit a new Product Reel for a Business' })
  createSellerReel(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateReelDto,
  ) {
    return this.service.createSellerReel(user.id, dto);
  }

  @Post('appointments')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('BearerAuth')
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Book a Showroom visit appointment' })
  bookAppointment(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: BookShowroomAppointmentDto,
  ) {
    return this.service.bookShowroomAppointment(user.id, dto);
  }

  @Get('appointments')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({ summary: 'List authenticated buyer Showroom appointments' })
  listMyAppointments(@CurrentUser() user: AuthenticatedUser) {
    return this.service.listMyAppointments(user.id);
  }

  @Patch('appointments/:id/cancel')
  @UseGuards(JwtAuthGuard)
  @ApiBearerAuth('BearerAuth')
  @ApiOperation({ summary: 'Cancel a Showroom appointment' })
  cancelMyAppointment(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() body?: { reason?: string },
  ) {
    return this.service.cancelMyAppointment(user.id, id, body?.reason);
  }
}

@ApiTags('Admin — Home & Living Reels Moderation')
@Controller('admin/marketplace/electronics-decor/reels')
@UseGuards(AdminJwtAuthGuard, PermissionsGuard)
export class AdminReelsController {
  constructor(private readonly service: ReelsAndShowroomsService) {}

  @Patch(':id/moderate')
  @AnyPermissions('home_living.reels.moderate', 'home_living.manage')
  moderateReel(
    @CurrentStaff() staff: AuthenticatedStaff,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: ModerateReelDto,
    @Headers('x-request-id') requestId?: string,
  ) {
    if (!staff?.staffId) {
      throw new ForbiddenException('Authenticated staff identity is required');
    }
    return this.service.adminModerateReel(staff.staffId, id, dto, requestId);
  }
}
