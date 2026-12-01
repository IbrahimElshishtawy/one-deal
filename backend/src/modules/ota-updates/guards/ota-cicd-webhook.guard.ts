import {
  CanActivate,
  ExecutionContext,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';
import { FastifyRequest } from 'fastify';

@Injectable()
export class OtaCicdWebhookGuard implements CanActivate {
  constructor(private readonly configService: ConfigService) {}

  canActivate(context: ExecutionContext): boolean {
    const secret = this.configService.get<string>('OTA_CICD_WEBHOOK_SECRET');
    if (!secret || secret.trim().length < 16) {
      throw new UnauthorizedException(
        'OTA CI/CD webhook secret is not configured',
      );
    }

    const request = context
      .switchToHttp()
      .getRequest<FastifyRequest & { rawBody?: Buffer }>();
    const signatureHeader = request.headers['x-ota-signature'] as
      | string
      | undefined;

    if (!signatureHeader || !signatureHeader.startsWith('sha256=')) {
      throw new UnauthorizedException('Missing or invalid X-OTA-Signature');
    }

    const rawBody = request.rawBody
      ? request.rawBody.toString('utf8')
      : JSON.stringify(request.body ?? {});

    const expectedHex = crypto
      .createHmac('sha256', secret.trim())
      .update(rawBody)
      .digest('hex');
    const providedHex = signatureHeader.slice('sha256='.length).trim();

    const expectedBuf = Buffer.from(expectedHex, 'hex');
    const providedBuf = Buffer.from(providedHex, 'hex');

    if (
      expectedBuf.length !== providedBuf.length ||
      !crypto.timingSafeEqual(expectedBuf, providedBuf)
    ) {
      throw new UnauthorizedException('Invalid OTA CI/CD webhook signature');
    }

    return true;
  }
}
