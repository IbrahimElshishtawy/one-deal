import {
  Body,
  Controller,
  ForbiddenException,
  Get,
  Headers,
  HttpCode,
  HttpStatus,
  Logger,
  Post,
  Query,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import * as crypto from 'crypto';
import { PrismaService } from '../../../core/database/prisma.service';
import { WhatsAppQueueProcessor } from '../processors/whatsapp-queue.processor';

/**
 * Meta WhatsApp Cloud API Webhook endpoint for verification & delivery receipts.
 * Active when META_CLOUD provider is used; safe no-op if unconfigured.
 */
@ApiTags('WhatsApp Webhooks')
@Controller('webhooks/whatsapp')
export class WhatsAppWebhookController {
  private readonly logger = new Logger(WhatsAppWebhookController.name);

  constructor(
    private readonly configService: ConfigService,
    private readonly prisma: PrismaService,
    private readonly queueProcessor: WhatsAppQueueProcessor,
  ) {}

  @Get()
  @ApiOperation({ summary: 'Meta WhatsApp Cloud API webhook verification challenge' })
  verifyWebhook(
    @Query('hub.mode') mode?: string,
    @Query('hub.verify_token') token?: string,
    @Query('hub.challenge') challenge?: string,
  ) {
    const expectedToken =
      this.configService.get<string>('WHATSAPP_WEBHOOK_VERIFY_TOKEN') || '';

    if (mode === 'subscribe' && expectedToken && token) {
      const tokenBuf = Buffer.from(token, 'utf8');
      const expectedBuf = Buffer.from(expectedToken, 'utf8');
      if (
        tokenBuf.length === expectedBuf.length &&
        crypto.timingSafeEqual(tokenBuf, expectedBuf)
      ) {
        return challenge || 'OK';
      }
    }

    throw new ForbiddenException('Invalid WhatsApp webhook verification token.');
  }

  @Post()
  @HttpCode(HttpStatus.OK)
  @ApiOperation({ summary: 'Receive Meta WhatsApp Cloud API delivery status callbacks' })
  async handleWebhook(
    @Body() payload: any,
    @Headers('x-hub-signature-256') signatureHeader?: string,
  ) {
    const appSecret =
      this.configService.get<string>('WHATSAPP_WEBHOOK_APP_SECRET') || '';

    if (!appSecret) {
      throw new ForbiddenException(
        'WhatsApp webhook signature secret is not configured.',
      );
    }

    if (!signatureHeader || !signatureHeader.startsWith('sha256=')) {
      throw new ForbiddenException('Missing WhatsApp webhook signature.');
    }
    const expectedSig =
      'sha256=' +
      crypto
        .createHmac('sha256', appSecret)
        .update(JSON.stringify(payload ?? {}))
        .digest('hex');

    const sigBuf = Buffer.from(signatureHeader, 'utf8');
    const expBuf = Buffer.from(expectedSig, 'utf8');
    if (
      sigBuf.length !== expBuf.length ||
      !crypto.timingSafeEqual(sigBuf, expBuf)
    ) {
      throw new ForbiddenException('Invalid WhatsApp webhook signature.');
    }

    const entries = Array.isArray(payload?.entry) ? payload.entry : [];
    const affectedCampaigns = new Set<string>();

    for (const entry of entries) {
      const changes = Array.isArray(entry?.changes) ? entry.changes : [];
      for (const change of changes) {
        const statuses = Array.isArray(change?.value?.statuses)
          ? change.value.statuses
          : [];
        for (const st of statuses) {
          const providerMessageId = st?.id;
          const rawStatus = String(st?.status || '').toLowerCase();
          if (!providerMessageId) continue;

          const mappedStatus =
            rawStatus === 'delivered'
              ? 'DELIVERED'
              : rawStatus === 'read'
                ? 'READ'
                : rawStatus === 'failed'
                  ? 'FAILED'
                  : rawStatus === 'sent'
                    ? 'SENT'
                    : null;

          if (!mappedStatus) continue;

          const log = await this.prisma.whatsAppMessageLog.findFirst({
            where: { providerMessageId },
          });
          if (!log) continue;

          await this.prisma.whatsAppMessageLog.update({
            where: { id: log.id },
            data: {
              status: mappedStatus,
              ...(mappedStatus === 'DELIVERED' || mappedStatus === 'READ'
                ? { deliveredAt: new Date() }
                : {}),
              ...(mappedStatus === 'FAILED'
                ? {
                    failedAt: new Date(),
                    errorMessage:
                      st?.errors?.[0]?.title || 'Provider reported failure',
                  }
                : {}),
            },
          });

          if (log.campaignRecipientId) {
            await this.prisma.whatsAppCampaignRecipient.updateMany({
              where: { id: log.campaignRecipientId },
              data: {
                status:
                  mappedStatus === 'READ' ? 'DELIVERED' : mappedStatus,
                ...(mappedStatus === 'DELIVERED' || mappedStatus === 'READ'
                  ? { deliveredAt: new Date() }
                  : {}),
              },
            });
          }

          if (log.campaignId) {
            affectedCampaigns.add(log.campaignId);
          }
        }
      }
    }

    for (const campaignId of affectedCampaigns) {
      await this.queueProcessor.refreshCampaignProgress(campaignId);
    }

    this.logger.debug(
      `Processed WhatsApp webhook (${affectedCampaigns.size} campaigns refreshed)`,
    );

    return { received: true };
  }
}
