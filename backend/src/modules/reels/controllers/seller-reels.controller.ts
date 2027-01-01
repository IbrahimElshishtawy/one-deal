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
  ApiResponse,
  ApiTags,
} from '@nestjs/swagger';
import { JwtAuthGuard } from '../../auth/guards/jwt-auth.guard';
import {
  AuthenticatedUser,
  CurrentUser,
} from '../../auth/decorators/current-user.decorator';
import { SellerAuthorizationGuard } from '../../accounts/guards/seller-authorization.guard';
import { RequireSellerCapability } from '../../accounts/decorators/require-seller-capability.decorator';
import { SellerCapability } from '../../../core/enums/domain.enums';
import {
  RateLimit,
  RateLimitGuard,
} from '../../../core/guards/rate-limit.guard';
import { ReelsSellerService } from '../services/reels-seller.service';
import {
  CreateReelDto,
  CreateUploadSessionDto,
  SellerReelsQueryDto,
  UpdateReelDto,
} from '../dto/reels.dto';

@ApiTags('Seller Reels Studio')
@ApiBearerAuth('BearerAuth')
@Controller('seller/reels')
@UseGuards(JwtAuthGuard, SellerAuthorizationGuard, RateLimitGuard)
@RequireSellerCapability(SellerCapability.CAN_CREATE_LISTING)
export class SellerReelsController {
  constructor(private readonly sellerService: ReelsSellerService) {}

  @Post('upload-session')
  @RateLimit(10, 3600, { bucketKey: 'seller:reels:upload-session' })
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary:
      'Create a signed-playback Cloudflare Stream upload session for a Reel',
  })
  @ApiResponse({ status: 200, description: 'Upload session initialized' })
  createUploadSession(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateUploadSessionDto,
  ) {
    return this.sellerService.createUploadSession(
      user.id,
      dto.sectionSlug,
      dto.maxDurationSeconds,
    );
  }

  @Post()
  @RateLimit(20, 3600, { bucketKey: 'seller:reels:create' })
  @HttpCode(HttpStatus.CREATED)
  @ApiOperation({ summary: 'Submit a new Reel for moderation review' })
  @ApiResponse({
    status: 201,
    description: 'Reel created and queued for review',
  })
  createReel(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: CreateReelDto,
  ) {
    return this.sellerService.createReel(user.id, dto);
  }

  @Get('analytics')
  @RateLimit(60, 60, { bucketKey: 'seller:reels:analytics' })
  @ApiOperation({
    summary: 'Get real analytics for the authenticated seller reels',
  })
  getAnalytics(
    @CurrentUser() user: AuthenticatedUser,
    @Query('sectionSlug') sectionSlug?: string,
    @Query('periodDays') periodDays?: string,
  ) {
    return this.sellerService.getSellerAnalytics(user.id, {
      sectionSlug,
      periodDays: periodDays ? Number(periodDays) : 30,
    });
  }

  @Get()
  @RateLimit(60, 60, { bucketKey: 'seller:reels:list' })
  @ApiOperation({
    summary: 'List authenticated seller reels across all statuses',
  })
  listSellerReels(
    @CurrentUser() user: AuthenticatedUser,
    @Query() query: SellerReelsQueryDto,
  ) {
    return this.sellerService.listSellerReels(user.id, query);
  }

  @Patch(':id')
  @RateLimit(30, 60, { bucketKey: 'seller:reels:update' })
  @ApiOperation({ summary: 'Update seller reel metadata' })
  updateSellerReel(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
    @Body() dto: UpdateReelDto,
  ) {
    return this.sellerService.updateSellerReel(user.id, id, dto);
  }

  @Delete(':id')
  @RateLimit(20, 60, { bucketKey: 'seller:reels:delete' })
  @ApiOperation({ summary: 'Soft-delete a seller reel' })
  deleteSellerReel(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id', ParseUUIDPipe) id: string,
  ) {
    return this.sellerService.deleteSellerReel(user.id, id);
  }
}
