import {
  Injectable,
  InternalServerErrorException,
  Logger,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';
import {
  REEL_UPLOAD_TOKEN_TTL_SECONDS,
  STREAM_UID_REGEX,
} from '../reels.constants';

export interface CreateStreamUploadInput {
  accountId: string;
  userId: string;
  sectionSlug: string;
  maxDurationSeconds: number;
}

export interface StreamUploadSessionResult {
  streamUid: string;
  uploadUrl: string;
  maxDurationSeconds: number;
  expiresAt: Date;
  requireSignedUrls: boolean;
}

@Injectable()
export class CloudflareStreamService {
  private readonly logger = new Logger(CloudflareStreamService.name);
  private readonly apiToken: string;
  private readonly accountId: string;
  private readonly webhookSecret: string;
  private readonly customerSubdomain: string;
  private readonly signingKeyId: string;
  private readonly signingKeyPem: string;
  private readonly webhookToleranceSeconds: number;
  private readonly defaultPlaybackTtlSeconds: number;
  private readonly nodeEnv: string;

  constructor(private readonly configService: ConfigService) {
    this.apiToken = this.configService.get<string>(
      'CLOUDFLARE_STREAM_API_TOKEN',
      '',
    );
    this.accountId = this.configService.get<string>(
      'CLOUDFLARE_STREAM_ACCOUNT_ID',
      '',
    );
    this.webhookSecret = this.configService.get<string>(
      'CLOUDFLARE_STREAM_WEBHOOK_SECRET',
      '',
    );
    this.customerSubdomain = this.configService.get<string>(
      'CLOUDFLARE_STREAM_CUSTOMER_SUBDOMAIN',
      '',
    );
    this.signingKeyId = this.configService.get<string>(
      'CLOUDFLARE_STREAM_SIGNING_KEY_ID',
      '',
    );
    this.signingKeyPem = this.configService
      .get<string>('CLOUDFLARE_STREAM_SIGNING_KEY_PEM', '')
      .replace(/\\n/g, '\n');
    this.webhookToleranceSeconds = this.configService.get<number>(
      'VIDEO_WEBHOOK_TOLERANCE_SEC',
      300,
    );
    this.defaultPlaybackTtlSeconds = this.configService.get<number>(
      'REELS_SIGNED_PLAYBACK_TTL_SEC',
      900,
    );
    this.nodeEnv = this.configService.get<string>('NODE_ENV', 'development');
  }

  hasRealStreamCredentials(): boolean {
    return (
      Boolean(this.apiToken) &&
      Boolean(this.accountId) &&
      !this.apiToken.startsWith('placeholder') &&
      !this.accountId.startsWith('placeholder')
    );
  }

  hasWebhookSecret(): boolean {
    return (
      Boolean(this.webhookSecret) &&
      !this.webhookSecret.startsWith('placeholder')
    );
  }

  hasSigningKeys(): boolean {
    return (
      Boolean(this.signingKeyId) &&
      Boolean(this.signingKeyPem) &&
      !this.signingKeyId.startsWith('placeholder')
    );
  }

  isValidStreamUid(uid: string): boolean {
    return /^[a-zA-Z0-9_-]{6,128}$/.test(uid);
  }

  /**
   * Initializes a Cloudflare Stream direct creator upload session with
   * `requireSignedURLs: true` so unapproved or deleted reels cannot be streamed publicly.
   */
  async createUploadSession(
    input: CreateStreamUploadInput,
  ): Promise<StreamUploadSessionResult> {
    const expiresAt = new Date(
      Date.now() + REEL_UPLOAD_TOKEN_TTL_SECONDS * 1000,
    );

    if (this.hasRealStreamCredentials()) {
      const endpoint = `https://api.cloudflare.com/client/v4/accounts/${this.accountId}/stream/direct_upload`;
      const response = await fetch(endpoint, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${this.apiToken}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          maxDurationSeconds: input.maxDurationSeconds,
          requireSignedURLs: true,
          expiry: expiresAt.toISOString(),
          thumbnailTimestampPct: 0.1,
          meta: {
            accountId: input.accountId,
            userId: input.userId,
            sectionSlug: input.sectionSlug,
          },
        }),
      });

      const data = (await response.json()) as {
        success?: boolean;
        result?: { uid?: string; uploadURL?: string };
        errors?: Array<{ message: string }>;
      };

      if (
        !response.ok ||
        !data?.success ||
        typeof data?.result?.uid !== 'string' ||
        !STREAM_UID_REGEX.test(data.result.uid) ||
        typeof data.result.uploadURL !== 'string' ||
        !/^https:\/\/upload\.videodelivery\.net\/.+/.test(data.result.uploadURL)
      ) {
        const errMsg =
          data?.errors?.[0]?.message || 'Cloudflare Stream API error';
        this.logger.error(`Cloudflare Stream direct_upload failed: ${errMsg}`);
        throw new InternalServerErrorException(
          'Failed to initialize video upload session',
        );
      }

      return {
        streamUid: data.result.uid,
        uploadUrl: data.result.uploadURL,
        maxDurationSeconds: input.maxDurationSeconds,
        expiresAt,
        requireSignedUrls: true,
      };
    }

    if (this.nodeEnv === 'production') {
      throw new InternalServerErrorException(
        'Cloudflare Stream credentials are missing in production environment',
      );
    }

    const streamUid = crypto.randomBytes(16).toString('hex');
    return {
      streamUid,
      uploadUrl: `https://upload.videodelivery.net/${streamUid}`,
      maxDurationSeconds: input.maxDurationSeconds,
      expiresAt,
      requireSignedUrls: true,
    };
  }

  /**
   * Issues a short-lived RS256 Cloudflare Stream signed playback JWT.
   * Requires CLOUDFLARE_STREAM_SIGNING_KEY_ID & PEM in production.
   */
  signPlaybackToken(
    streamUid: string,
    ttlSeconds = this.defaultPlaybackTtlSeconds,
  ): string | null {
    if (!this.hasSigningKeys()) {
      if (this.nodeEnv === 'production') {
        throw new InternalServerErrorException(
          'Cloudflare Stream signing keys are missing in production environment',
        );
      }
      return null;
    }

    const nowSec = Math.floor(Date.now() / 1000);
    const header = Buffer.from(
      JSON.stringify({
        alg: 'RS256',
        kid: this.signingKeyId,
      }),
    ).toString('base64url');

    const payload = Buffer.from(
      JSON.stringify({
        sub: streamUid,
        kid: this.signingKeyId,
        nbf: nowSec - 10,
        exp: nowSec + ttlSeconds,
        accessRules: [{ type: 'any', action: 'allow' }],
      }),
    ).toString('base64url');

    const signingInput = `${header}.${payload}`;
    const signature = crypto
      .sign('RSA-SHA256', Buffer.from(signingInput), this.signingKeyPem)
      .toString('base64url');

    return `${signingInput}.${signature}`;
  }

  buildPlaybackUrls(
    streamUid: string,
    token?: string | null,
  ): { hlsUrl: string; thumbnailUrl: string } {
    const host = this.customerSubdomain
      ? `https://${this.customerSubdomain}`
      : 'https://videodelivery.net';
    const segment = token ? token : streamUid;
    return {
      hlsUrl: `${host}/${segment}/manifest/video.m3u8`,
      thumbnailUrl: `${host}/${segment}/thumbnails/thumbnail.jpg`,
    };
  }

  async deleteStreamAsset(streamUid: string): Promise<boolean> {
    if (!this.hasRealStreamCredentials()) {
      return this.nodeEnv !== 'production';
    }

    const endpoint = `https://api.cloudflare.com/client/v4/accounts/${this.accountId}/stream/${encodeURIComponent(streamUid)}`;
    const response = await fetch(endpoint, {
      method: 'DELETE',
      headers: {
        Authorization: `Bearer ${this.apiToken}`,
      },
    });

    if (!response.ok && response.status !== 404) {
      this.logger.warn(
        `Failed to delete Cloudflare Stream asset ${streamUid}: HTTP ${response.status}`,
      );
      return false;
    }
    return true;
  }

  parseSignatureHeader(
    signatureHeader: string,
  ): { time: string; sig1: string } | null {
    const parts = signatureHeader
      .split(',')
      .reduce<Record<string, string>>((acc, pair) => {
        const eqIdx = pair.indexOf('=');
        if (eqIdx > 0) {
          const k = pair.slice(0, eqIdx).trim();
          const v = pair.slice(eqIdx + 1).trim();
          if (k && v) acc[k] = v;
        }
        return acc;
      }, {});

    if (!parts.time || !parts.sig1) {
      return null;
    }
    if (!/^\d{9,12}$/.test(parts.time)) {
      return null;
    }
    if (!/^[0-9a-f]{64}$/i.test(parts.sig1)) {
      return null;
    }
    return { time: parts.time, sig1: parts.sig1 };
  }

  isTimestampFresh(
    timeStr: string,
    nowEpochSeconds = Math.floor(Date.now() / 1000),
  ): boolean {
    if (!/^\d{9,12}$/.test(timeStr)) return false;
    const timestamp = Number(timeStr);
    if (!Number.isFinite(timestamp)) return false;
    return (
      Math.abs(nowEpochSeconds - timestamp) <= this.webhookToleranceSeconds
    );
  }

  verifyWebhookSignature(payload: unknown, signatureHeader: string): boolean {
    const parts = this.parseSignatureHeader(signatureHeader);
    if (!parts || !this.hasWebhookSecret()) {
      return false;
    }

    const serializedBody =
      typeof payload === 'string' ? payload : JSON.stringify(payload);
    const sourceString = `${parts.time}.${serializedBody}`;
    const expectedHex = crypto
      .createHmac('sha256', this.webhookSecret)
      .update(sourceString)
      .digest('hex');

    const expectedBuf = Buffer.from(expectedHex, 'hex');
    const actualBuf = Buffer.from(parts.sig1, 'hex');
    return (
      expectedBuf.length === actualBuf.length &&
      crypto.timingSafeEqual(expectedBuf, actualBuf)
    );
  }
}
