import {
  BadRequestException,
  Injectable,
  Logger,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';
import { PrismaService } from '../../../core/database/prisma.service';
import { CloudflareStreamService } from './cloudflare-stream.service';
import { STREAM_UID_REGEX } from '../reels.constants';

@Injectable()
export class ReelsWebhookService {
  private readonly logger = new Logger(ReelsWebhookService.name);
  private readonly nodeEnv: string;

  constructor(
    private readonly prisma: PrismaService,
    private readonly cloudflareStream: CloudflareStreamService,
    private readonly configService: ConfigService,
  ) {
    this.nodeEnv = this.configService.get<string>('NODE_ENV', 'development');
  }

  async handleCloudflareWebhook(
    payload: any,
    signatureHeader?: string,
    rawBody?: string,
  ) {
    const hasSecret = this.cloudflareStream.hasWebhookSecret();

    if (hasSecret || this.nodeEnv === 'production') {
      if (!signatureHeader || !hasSecret) {
        throw new UnauthorizedException(
          'Missing Cloudflare Stream webhook signature or secret',
        );
      }

      const parsedParts =
        this.cloudflareStream.parseSignatureHeader(signatureHeader);
      if (!parsedParts) {
        throw new UnauthorizedException(
          'Malformed Cloudflare Stream webhook signature header',
        );
      }

      if (!this.cloudflareStream.isTimestampFresh(parsedParts.time)) {
        throw new UnauthorizedException(
          'Cloudflare Stream webhook timestamp is expired or outside tolerance window',
        );
      }

      const bodyToVerify =
        typeof rawBody === 'string' && rawBody.length > 0 ? rawBody : payload;
      if (
        !this.cloudflareStream.verifyWebhookSignature(
          bodyToVerify,
          signatureHeader,
        )
      ) {
        throw new UnauthorizedException(
          'Invalid Cloudflare Stream webhook signature',
        );
      }
    }

    if (!payload || typeof payload !== 'object' || Array.isArray(payload)) {
      throw new BadRequestException('Malformed video webhook payload');
    }

    const data =
      payload?.data && typeof payload.data === 'object'
        ? payload.data
        : payload;
    const uid = data?.uid ?? payload?.uid;
    const readyToStream = data?.readyToStream ?? payload?.readyToStream;
    const state = data?.status?.state ?? (readyToStream ? 'ready' : 'error');

    if (typeof uid !== 'string' || !STREAM_UID_REGEX.test(uid)) {
      throw new BadRequestException(
        'Video webhook payload is missing a valid stream uid',
      );
    }

    if (typeof readyToStream !== 'boolean') {
      throw new BadRequestException(
        'Video webhook payload must include a boolean readyToStream field',
      );
    }

    const eventKey = crypto
      .createHash('sha256')
      .update(
        `cloudflare_stream:${uid}:${String(state)}:${String(readyToStream)}`,
      )
      .digest('hex');

    const nextProcessingStatus = readyToStream ? 'READY' : 'FAILED';
    const durationSeconds =
      typeof data?.duration === 'number' && Number.isFinite(data.duration)
        ? data.duration
        : null;
    const width =
      typeof data?.input?.width === 'number' ? data.input.width : null;
    const height =
      typeof data?.input?.height === 'number' ? data.input.height : null;
    const sizeBytes =
      typeof data?.size === 'number' && Number.isFinite(data.size)
        ? BigInt(Math.trunc(data.size))
        : null;
    const aspectRatio = width && height ? `${width}:${height}` : null;
    const streamThumbnailUrl =
      typeof data?.thumbnail === 'string' ? data.thumbnail : null;
    const errorCode =
      typeof data?.status?.errorReasonCode === 'string'
        ? data.status.errorReasonCode
        : null;
    const errorMessage =
      typeof data?.status?.errorReasonText === 'string'
        ? data.status.errorReasonText
        : null;

    try {
      await this.prisma.$transaction(async (tx) => {
        await tx.reelWebhookEvent.create({
          data: {
            provider: 'cloudflare_stream',
            eventKey,
            streamUid: uid,
            status: 'processed',
            payload,
            processedAt: new Date(),
          },
        });

        const asset = await tx.reelVideoAsset.findUnique({
          where: { streamUid: uid },
          select: { id: true, reelId: true },
        });

        if (asset) {
          await tx.reelVideoAsset.update({
            where: { id: asset.id },
            data: {
              processingStatus: nextProcessingStatus,
              ...(durationSeconds !== null ? { durationSeconds } : {}),
              ...(width !== null ? { width } : {}),
              ...(height !== null ? { height } : {}),
              ...(sizeBytes !== null ? { sizeBytes } : {}),
              ...(aspectRatio ? { aspectRatio } : {}),
              ...(streamThumbnailUrl ? { streamThumbnailUrl } : {}),
              errorCode,
              errorMessage,
              ...(readyToStream ? { readyAt: new Date() } : {}),
            },
          });

          if (asset.reelId) {
            await tx.reel.update({
              where: { id: asset.reelId },
              data: {
                processingStatus: nextProcessingStatus,
              },
            });
          }
        }

        // Preserve backward compatibility for legacy ListingMedia video uploads
        await tx.listingMedia.updateMany({
          where: {
            mediaType: 'video',
            OR: [
              { storageKey: uid },
              { storageKey: `cloudflare-stream/${uid}` },
            ],
          },
          data: {
            processingStatus: readyToStream ? 'ready' : 'failed',
          },
        });
      });
    } catch (error: any) {
      if (error?.code === 'P2002') {
        this.logger.warn(
          `Duplicate Cloudflare Stream webhook ignored for uid=${uid}`,
        );
        return { received: true, duplicate: true };
      }
      throw error;
    }

    return { received: true };
  }
}
