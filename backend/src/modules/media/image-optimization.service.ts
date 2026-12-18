import { BadRequestException, Injectable, Logger } from '@nestjs/common';
import type { Metadata } from 'sharp';
// eslint-disable-next-line @typescript-eslint/no-var-requires
const sharp = require('sharp') as typeof import('sharp').default;
import { sha256Hex, verifyMagicBytes } from './media-integrity.util';

export type ImageVariantTier = 'thumbnail' | 'small' | 'medium' | 'large';
export type ImageOutputFormat = 'webp' | 'avif' | 'jpeg';

export interface ImageVariantSpec {
  tier: ImageVariantTier;
  maxWidth: number;
  suffix: string;
  webpQuality: number;
  avifQuality: number;
  jpegQuality: number;
  generateAvif: boolean;
  generateJpegFallback: boolean;
}

export interface ValidatedImageMetadata {
  format: string;
  mimeType: string;
  width: number;
  height: number;
  hasAlpha: boolean;
  sizeBytes: number;
  sha256: string;
}

export interface GeneratedImageVariant {
  tier: ImageVariantTier;
  format: ImageOutputFormat;
  contentType: string;
  storageKey: string;
  width: number;
  height: number;
  sizeBytes: number;
  buffer: Buffer;
}

export interface ImageOptimizationResult {
  original: ValidatedImageMetadata;
  variants: GeneratedImageVariant[];
  totalVariantBytes: number;
  primaryWebpVariantKey: string | null;
}

export const IMMUTABLE_CACHE_CONTROL = 'public, max-age=31536000, immutable';

export const IMAGE_VARIANT_SPECS: readonly ImageVariantSpec[] = [
  {
    tier: 'thumbnail',
    maxWidth: 160,
    suffix: '160w',
    webpQuality: 74,
    avifQuality: 52,
    jpegQuality: 76,
    generateAvif: false,
    generateJpegFallback: false,
  },
  {
    tier: 'small',
    maxWidth: 320,
    suffix: '320w',
    webpQuality: 78,
    avifQuality: 55,
    jpegQuality: 80,
    generateAvif: false,
    generateJpegFallback: false,
  },
  {
    tier: 'medium',
    maxWidth: 640,
    suffix: '640w',
    webpQuality: 80,
    avifQuality: 58,
    jpegQuality: 82,
    generateAvif: true,
    generateJpegFallback: true,
  },
  {
    tier: 'large',
    maxWidth: 1080,
    suffix: '1080w',
    webpQuality: 82,
    avifQuality: 60,
    jpegQuality: 84,
    generateAvif: true,
    generateJpegFallback: false,
  },
] as const;

export const UPLOAD_LIMITS_BY_CATEGORY: Readonly<Record<string, number>> = {
  listing: 12 * 1024 * 1024, // 12 MB
  welcome: 8 * 1024 * 1024, // 8 MB
  onboarding: 8 * 1024 * 1024, // 8 MB
  banners: 6 * 1024 * 1024, // 6 MB
  shortcuts: 2 * 1024 * 1024, // 2 MB
  avatar: 4 * 1024 * 1024, // 4 MB
  cms: 8 * 1024 * 1024, // 8 MB
};

const MIN_IMAGE_DIMENSION = 16;
const MAX_IMAGE_DIMENSION = 8000;
const MAX_INPUT_PIXELS = 50_000_000; // 50 MP decompression-bomb cap

const FORMAT_TO_MIME: Readonly<Record<string, string>> = {
  jpeg: 'image/jpeg',
  jpg: 'image/jpeg',
  png: 'image/png',
  webp: 'image/webp',
  avif: 'image/avif',
  heif: 'image/avif',
};

@Injectable()
export class ImageOptimizationService {
  private readonly logger = new Logger(ImageOptimizationService.name);

  /**
   * Returns the maximum upload byte size allowed for a given category/folder.
   */
  getMaxBytesForCategory(category?: string): number {
    const key = (category || 'cms').toLowerCase().trim();
    return UPLOAD_LIMITS_BY_CATEGORY[key] ?? UPLOAD_LIMITS_BY_CATEGORY.cms;
  }

  /**
   * Validates an uploaded image buffer thoroughly:
   * - File size within category limit
   * - Magic bytes match declared MIME
   * - Actual image decoding via Sharp (prevents polyglot/malformed payloads)
   * - Dimension bounds & pixel count cap (prevents decompression bombs)
   */
  async validateImageBuffer(
    buffer: Buffer,
    declaredMime: string,
    category = 'cms',
  ): Promise<ValidatedImageMetadata> {
    const normalizedMime = declaredMime.toLowerCase().trim();
    const maxBytes = this.getMaxBytesForCategory(category);

    if (!Buffer.isBuffer(buffer) || buffer.length === 0) {
      throw new BadRequestException('Uploaded image payload is empty.');
    }

    if (buffer.length > maxBytes) {
      const mb = Math.round((maxBytes / (1024 * 1024)) * 10) / 10;
      throw new BadRequestException(
        `Image exceeds maximum allowed size (${mb} MB) for category "${category}".`,
      );
    }

    if (
      normalizedMime !== 'image/avif' &&
      !verifyMagicBytes(buffer, normalizedMime)
    ) {
      throw new BadRequestException(
        'Uploaded file content does not match its declared image MIME type.',
      );
    }

    let metadata: Metadata;
    try {
      metadata = await sharp(buffer, {
        limitInputPixels: MAX_INPUT_PIXELS,
        failOn: 'error',
      }).metadata();
    } catch (err: any) {
      this.logger.warn(
        `[ImageOptimization] Rejected undecodable image: ${err?.message || err}`,
      );
      throw new BadRequestException(
        'Invalid or corrupted image file. Unable to decode image data.',
      );
    }

    const decodedFormat = (metadata.format || '').toLowerCase();
    const detectedMime = FORMAT_TO_MIME[decodedFormat];
    if (!detectedMime) {
      throw new BadRequestException(
        `Unsupported decoded image format "${decodedFormat || 'unknown'}".`,
      );
    }

    if (detectedMime !== normalizedMime) {
      throw new BadRequestException(
        `Declared MIME type (${normalizedMime}) does not match decoded image format (${detectedMime}).`,
      );
    }

    const width = metadata.width ?? 0;
    const height = metadata.height ?? 0;
    if (
      width < MIN_IMAGE_DIMENSION ||
      height < MIN_IMAGE_DIMENSION ||
      width > MAX_IMAGE_DIMENSION ||
      height > MAX_IMAGE_DIMENSION
    ) {
      throw new BadRequestException(
        `Image dimensions (${width}x${height}) are outside allowed bounds (${MIN_IMAGE_DIMENSION}..${MAX_IMAGE_DIMENSION}px).`,
      );
    }

    return {
      format: decodedFormat,
      mimeType: detectedMime,
      width,
      height,
      hasAlpha: Boolean(metadata.hasAlpha),
      sizeBytes: buffer.length,
      sha256: sha256Hex(buffer),
    };
  }

  /**
   * Generates responsive WebP (+ selective AVIF & JPEG compatibility fallback)
   * variants from a validated source buffer.
   *
   * - Never upscales images (`withoutEnlargement: true`).
   * - Auto-rotates based on EXIF and strips metadata for smaller size & privacy.
   * - Selects formats based on image characteristics (skips JPEG fallback when
   *   alpha transparency is present).
   */
  async generateVariants(params: {
    buffer: Buffer;
    storageKey: string;
    declaredMime?: string;
    category?: string;
    includeAvif?: boolean;
  }): Promise<ImageOptimizationResult> {
    const includeAvif = params.includeAvif ?? true;
    const meta = await sharp(params.buffer, {
      limitInputPixels: MAX_INPUT_PIXELS,
      failOn: 'error',
    }).metadata();

    const decodedFormat = (meta.format || 'jpeg').toLowerCase();
    const detectedMime = FORMAT_TO_MIME[decodedFormat] ?? 'image/jpeg';
    const original: ValidatedImageMetadata = {
      format: decodedFormat,
      mimeType: params.declaredMime || detectedMime,
      width: meta.width ?? 0,
      height: meta.height ?? 0,
      hasAlpha: Boolean(meta.hasAlpha),
      sizeBytes: params.buffer.length,
      sha256: sha256Hex(params.buffer),
    };

    const variants: GeneratedImageVariant[] = [];
    let primaryWebpVariantKey: string | null = null;

    for (const spec of IMAGE_VARIANT_SPECS) {
      // Skip oversized variants if the original is already smaller than the
      // previous tier, while always generating at least thumbnail & small.
      if (
        original.width > 0 &&
        spec.tier === 'large' &&
        original.width <= 640
      ) {
        continue;
      }

      const resizedBase = sharp(params.buffer, {
        limitInputPixels: MAX_INPUT_PIXELS,
      })
        .rotate()
        .resize({
          width: spec.maxWidth,
          withoutEnlargement: true,
          fit: 'inside',
        });

      // 1. WebP (preferred broadly supported format)
      const webpOut = await resizedBase
        .clone()
        .webp({
          quality: spec.webpQuality,
          effort: 4,
        })
        .toBuffer({ resolveWithObject: true });

      const webpKey = this.buildVariantStorageKey(
        params.storageKey,
        spec.suffix,
        'webp',
      );
      variants.push({
        tier: spec.tier,
        format: 'webp',
        contentType: 'image/webp',
        storageKey: webpKey,
        width: webpOut.info.width,
        height: webpOut.info.height,
        sizeBytes: webpOut.data.length,
        buffer: webpOut.data,
      });

      if (spec.tier === 'small') {
        primaryWebpVariantKey = webpKey;
      }

      // 2. AVIF (where practical for medium/large hero & detail assets)
      if (includeAvif && spec.generateAvif) {
        try {
          const avifOut = await resizedBase
            .clone()
            .avif({
              quality: spec.avifQuality,
              effort: 4,
            })
            .toBuffer({ resolveWithObject: true });

          // Keep AVIF only when it actually beats WebP in byte size
          if (avifOut.data.length < webpOut.data.length) {
            variants.push({
              tier: spec.tier,
              format: 'avif',
              contentType: 'image/avif',
              storageKey: this.buildVariantStorageKey(
                params.storageKey,
                spec.suffix,
                'avif',
              ),
              width: avifOut.info.width,
              height: avifOut.info.height,
              sizeBytes: avifOut.data.length,
              buffer: avifOut.data,
            });
          }
        } catch (err: any) {
          this.logger.debug(
            `[ImageOptimization] Skipping AVIF for ${params.storageKey} (${spec.suffix}): ${err?.message || err}`,
          );
        }
      }

      // 3. JPEG compatibility fallback (only for opaque images)
      if (spec.generateJpegFallback && !original.hasAlpha) {
        const jpegOut = await resizedBase
          .clone()
          .jpeg({
            quality: spec.jpegQuality,
            progressive: true,
            mozjpeg: true,
          })
          .toBuffer({ resolveWithObject: true });

        variants.push({
          tier: spec.tier,
          format: 'jpeg',
          contentType: 'image/jpeg',
          storageKey: this.buildVariantStorageKey(
            params.storageKey,
            spec.suffix,
            'jpg',
          ),
          width: jpegOut.info.width,
          height: jpegOut.info.height,
          sizeBytes: jpegOut.data.length,
          buffer: jpegOut.data,
        });
      }
    }

    const totalVariantBytes = variants.reduce((sum, v) => sum + v.sizeBytes, 0);

    return {
      original,
      variants,
      totalVariantBytes,
      primaryWebpVariantKey:
        primaryWebpVariantKey ?? variants[0]?.storageKey ?? null,
    };
  }

  /**
   * Builds a deterministic variant storage key from an original storage key.
   * Example: `uploads/images/2026-12/uid/uuid.jpg` -> `uploads/images/2026-12/uid/uuid_320w.webp`
   */
  buildVariantStorageKey(
    originalStorageKey: string,
    suffix: string,
    ext: string,
  ): string {
    const cleanKey = originalStorageKey.trim();
    const dotIndex = cleanKey.lastIndexOf('.');
    const base = dotIndex > 0 ? cleanKey.slice(0, dotIndex) : cleanKey;
    return `${base}_${suffix}.${ext}`;
  }

  /**
   * Returns all possible deterministic variant keys for safe orphan cleanup.
   */
  listAllPossibleVariantKeys(originalStorageKey: string): string[] {
    const keys: string[] = [];
    for (const spec of IMAGE_VARIANT_SPECS) {
      keys.push(
        this.buildVariantStorageKey(originalStorageKey, spec.suffix, 'webp'),
      );
      if (spec.generateAvif) {
        keys.push(
          this.buildVariantStorageKey(originalStorageKey, spec.suffix, 'avif'),
        );
      }
      if (spec.generateJpegFallback) {
        keys.push(
          this.buildVariantStorageKey(originalStorageKey, spec.suffix, 'jpg'),
        );
      }
    }
    return keys;
  }

  /**
   * Builds CDN-compatible responsive variant URLs for an existing storage key.
   */
  buildVariantUrlMap(
    publicDomain: string,
    originalStorageKey: string,
  ): Record<ImageVariantTier, string> {
    const prefix = publicDomain.replace(/\/+$/, '');
    const key = originalStorageKey.replace(/^\/+/, '');
    return {
      thumbnail: `${prefix}/${this.buildVariantStorageKey(key, '160w', 'webp')}`,
      small: `${prefix}/${this.buildVariantStorageKey(key, '320w', 'webp')}`,
      medium: `${prefix}/${this.buildVariantStorageKey(key, '640w', 'webp')}`,
      large: `${prefix}/${this.buildVariantStorageKey(key, '1080w', 'webp')}`,
    };
  }
}
