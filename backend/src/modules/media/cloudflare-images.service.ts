import {
  Injectable,
  InternalServerErrorException,
  Logger,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';

export const CLOUDFLARE_IMAGE_VARIANTS = [
  'thumbnail',
  'small',
  'medium',
  'large',
  'original',
] as const;

export type CloudflareImageVariant = (typeof CLOUDFLARE_IMAGE_VARIANTS)[number];

export interface CreateImageUploadInput {
  ownerUserId: string;
  entityType?: string;
  entityId?: string;
  requireSignedUrls?: boolean;
  expiryMinutes?: number;
}

export interface ImageUploadSessionResult {
  imageId: string;
  uploadUrl: string;
  expiresAt: Date;
  requireSignedUrls: boolean;
}

@Injectable()
export class CloudflareImagesService {
  private readonly logger = new Logger(CloudflareImagesService.name);
  private readonly accountId: string;
  private readonly apiToken: string;
  private readonly accountHash: string;
  private readonly deliveryBaseUrl: string;
  private readonly nodeEnv: string;

  constructor(private readonly configService: ConfigService) {
    this.accountId =
      this.configService.get<string>('CLOUDFLARE_IMAGES_ACCOUNT_ID', '') ||
      this.configService.get<string>('CLOUDFLARE_STREAM_ACCOUNT_ID', '');
    this.apiToken = this.configService.get<string>(
      'CLOUDFLARE_IMAGES_API_TOKEN',
      '',
    );
    this.accountHash = this.configService.get<string>(
      'CLOUDFLARE_IMAGES_ACCOUNT_HASH',
      '',
    );
    this.deliveryBaseUrl = this.configService
      .get<string>('CLOUDFLARE_IMAGES_DELIVERY_URL', '')
      .replace(/\/+$/, '');
    this.nodeEnv = this.configService.get<string>('NODE_ENV', 'development');
  }

  hasRealCredentials(): boolean {
    return (
      Boolean(this.accountId) &&
      Boolean(this.apiToken) &&
      !this.accountId.startsWith('placeholder') &&
      !this.apiToken.startsWith('placeholder')
    );
  }

  buildDeliveryUrl(
    imageId: string,
    variant: CloudflareImageVariant = 'medium',
  ): string {
    const safeVariant = CLOUDFLARE_IMAGE_VARIANTS.includes(variant)
      ? variant
      : 'medium';
    if (this.deliveryBaseUrl) {
      return `${this.deliveryBaseUrl}/${encodeURIComponent(imageId)}/${safeVariant}`;
    }
    const hash = this.accountHash || 'placeholder-hash';
    return `https://imagedelivery.net/${hash}/${encodeURIComponent(imageId)}/${safeVariant}`;
  }

  buildVariantMap(imageId: string): Record<CloudflareImageVariant, string> {
    return {
      thumbnail: this.buildDeliveryUrl(imageId, 'thumbnail'),
      small: this.buildDeliveryUrl(imageId, 'small'),
      medium: this.buildDeliveryUrl(imageId, 'medium'),
      large: this.buildDeliveryUrl(imageId, 'large'),
      original: this.buildDeliveryUrl(imageId, 'original'),
    };
  }

  async createDirectUploadUrl(
    input: CreateImageUploadInput,
  ): Promise<ImageUploadSessionResult> {
    const ttlMinutes = Math.min(60, Math.max(5, input.expiryMinutes ?? 15));
    const expiresAt = new Date(Date.now() + ttlMinutes * 60_000);
    const requireSignedUrls = Boolean(input.requireSignedUrls);

    if (this.hasRealCredentials()) {
      const endpoint = `https://api.cloudflare.com/client/v4/accounts/${this.accountId}/images/v2/direct_upload`;
      const form = new FormData();
      form.append('requireSignedURLs', String(requireSignedUrls));
      form.append('expiry', expiresAt.toISOString());
      form.append(
        'metadata',
        JSON.stringify({
          ownerUserId: input.ownerUserId,
          entityType: input.entityType ?? '',
          entityId: input.entityId ?? '',
        }),
      );

      const response = await fetch(endpoint, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${this.apiToken}`,
        },
        body: form,
      });

      const data = (await response.json()) as {
        success?: boolean;
        result?: { id: string; uploadURL: string };
        errors?: Array<{ message: string }>;
      };

      if (!response.ok || !data?.success || !data?.result?.id) {
        const errMsg =
          data?.errors?.[0]?.message || 'Cloudflare Images API error';
        this.logger.error(`Cloudflare Images direct_upload failed: ${errMsg}`);
        throw new InternalServerErrorException(
          'Failed to initialize image upload session',
        );
      }

      return {
        imageId: data.result.id,
        uploadUrl: data.result.uploadURL,
        expiresAt,
        requireSignedUrls,
      };
    }

    if (this.nodeEnv === 'production') {
      throw new InternalServerErrorException(
        'Cloudflare Images credentials are missing in production environment',
      );
    }

    const imageId = crypto.randomUUID();
    return {
      imageId,
      uploadUrl: `https://upload.imagedelivery.net/${imageId}`,
      expiresAt,
      requireSignedUrls,
    };
  }

  async deleteImage(imageId: string): Promise<boolean> {
    if (!this.hasRealCredentials()) {
      return this.nodeEnv !== 'production';
    }

    const endpoint = `https://api.cloudflare.com/client/v4/accounts/${this.accountId}/images/v1/${encodeURIComponent(imageId)}`;
    const response = await fetch(endpoint, {
      method: 'DELETE',
      headers: {
        Authorization: `Bearer ${this.apiToken}`,
      },
    });

    if (!response.ok && response.status !== 404) {
      this.logger.warn(
        `Failed to delete Cloudflare Image ${imageId}: HTTP ${response.status}`,
      );
      return false;
    }
    return true;
  }
}
