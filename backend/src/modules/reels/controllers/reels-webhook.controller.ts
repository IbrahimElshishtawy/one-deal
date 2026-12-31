import {
  Body,
  Controller,
  Headers,
  HttpCode,
  HttpStatus,
  Post,
  Req,
  UseGuards,
} from '@nestjs/common';
import { ApiOperation, ApiResponse, ApiTags } from '@nestjs/swagger';
import { FastifyRequest } from 'fastify';
import {
  RateLimit,
  RateLimitGuard,
} from '../../../core/guards/rate-limit.guard';
import { ReelsWebhookService } from '../services/reels-webhook.service';

@ApiTags('Reels Webhooks')
@Controller('webhooks')
export class ReelsWebhookController {
  constructor(private readonly webhookService: ReelsWebhookService) {}

  @Post('cloudflare-stream')
  @UseGuards(RateLimitGuard)
  @RateLimit(120, 60, {
    anonymousLimit: 120,
    bucketKey: 'webhooks:cloudflare-stream',
  })
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Cloudflare Stream webhook ingestion for Reels' })
  @ApiResponse({ status: 200, description: 'Webhook processed' })
  handleCloudflareStreamWebhook(
    @Body() payload: any,
    @Req() req: FastifyRequest,
    @Headers('webhook-signature') signature?: string,
  ) {
    const raw = (req as any).rawBody as Buffer | string | undefined;
    const rawBody = Buffer.isBuffer(raw) ? raw.toString('utf8') : raw;
    return this.webhookService.handleCloudflareWebhook(
      payload,
      signature,
      rawBody,
    );
  }
}
