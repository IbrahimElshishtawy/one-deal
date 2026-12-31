import {
  Controller,
  Get,
  Post,
  Body,
  Headers,
  Query,
  Req,
  UseGuards,
  HttpCode,
  HttpStatus,
} from '@nestjs/common';
import { FastifyRequest } from 'fastify';
import {
  ApiTags,
  ApiOperation,
  ApiResponse,
  ApiBearerAuth,
} from '@nestjs/swagger';
import { VideoService } from './video.service';
import { JwtAuthGuard } from '../auth/guards/jwt-auth.guard';
import {
  CurrentUser,
  AuthenticatedUser,
} from '../auth/decorators/current-user.decorator';
import { SellerCapability } from '../../core/enums/domain.enums';
import { SellerAuthorizationGuard } from '../accounts/guards/seller-authorization.guard';
import { RequireSellerCapability } from '../accounts/decorators/require-seller-capability.decorator';
import { RateLimit, RateLimitGuard } from '../../core/guards/rate-limit.guard';

@ApiTags('Video')
@Controller()
export class VideoController {
  constructor(private readonly videoService: VideoService) {}

  @Post('media/video/upload-token')
  @ApiBearerAuth('BearerAuth')
  @UseGuards(JwtAuthGuard, SellerAuthorizationGuard, RateLimitGuard)
  @RequireSellerCapability(SellerCapability.CAN_CREATE_LISTING)
  @RateLimit(10, 3600, { bucketKey: 'media:video:upload-token' })
  @HttpCode(HttpStatus.OK)
  @ApiOperation({
    summary: 'Request Cloudflare Stream direct-upload token (30s max limit)',
  })
  @ApiResponse({ status: 200, description: 'Direct upload token returned' })
  async getUploadToken(@CurrentUser() user: AuthenticatedUser) {
    return this.videoService.requestDirectUploadToken(user.id);
  }

  @Post('media/video/webhook')
  @UseGuards(RateLimitGuard)
  @RateLimit(120, 60, {
    anonymousLimit: 120,
    bucketKey: 'media:video:webhook',
  })
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Cloudflare Stream video processing webhook' })
  @ApiResponse({ status: 200, description: 'Webhook received' })
  async handleWebhook(
    @Body() payload: any,
    @Req() req: FastifyRequest,
    @Headers('webhook-signature') signature?: string,
  ) {
    const raw = (req as any).rawBody as Buffer | string | undefined;
    const rawBody = Buffer.isBuffer(raw) ? raw.toString('utf8') : raw;
    return this.videoService.handleWebhook(payload, signature, rawBody);
  }

  @Get('video-feed')
  @UseGuards(RateLimitGuard)
  @RateLimit(60, 60, { anonymousLimit: 60, bucketKey: 'video-feed' })
  @ApiOperation({ summary: 'Vertical swipe video feed for active listings' })
  @ApiResponse({ status: 200, description: 'Video feed items returned' })
  async getVideoFeed(
    @Query('cursor') cursor?: string,
    @Query('limit') limit = 10,
    @Query('categorySlug') categorySlug?: string,
  ) {
    const parsedLimit = Math.min(Math.max(Number(limit) || 10, 1), 30);
    return this.videoService.getVideoFeed(cursor, parsedLimit, categorySlug);
  }
}
