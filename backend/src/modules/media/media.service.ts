import {
  Injectable,
  ForbiddenException,
  NotFoundException,
  InternalServerErrorException,
  Logger,
  BadRequestException,
  Optional,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';
import * as fs from 'fs/promises';
import * as path from 'path';
import { PrismaService } from '../../core/database/prisma.service';
import {
  PresignedUploadDto,
  AllowedImageMime,
} from './dto/presigned-upload.dto';
import { ConfirmUploadDto } from './dto/confirm-upload.dto';
import {
  verifyMagicBytes,
  sha256Hex,
  MAX_IMAGE_BYTES,
} from './media-integrity.util';
import {
  IMMUTABLE_CACHE_CONTROL,
  ImageOptimizationService,
} from './image-optimization.service';
import { ImageOptimizationQueueService } from './image-optimization.queue';

export interface PresignedTarget {
  key: string;
  uploadUrl: string;
  publicUrl: string;
  contentType: string;
}

@Injectable()
export class MediaService {
  private readonly logger = new Logger(MediaService.name);
  private readonly publicDomain: string;
  private readonly bucketName: string;
  private readonly r2AccountId: string;
  private readonly r2AccessKeyId: string;
  private readonly r2SecretAccessKey: string;
  private readonly nodeEnv: string;

  constructor(
    private readonly configService: ConfigService,
    private readonly prisma: PrismaService,
    @Optional()
    private readonly imageOptimization?: ImageOptimizationService,
    @Optional()
    private readonly imageOptimizationQueue?: ImageOptimizationQueueService,
  ) {
    this.publicDomain = this.configService.get<string>(
      'R2_PUBLIC_DOMAIN',
      'https://cdn.marketspace.eg',
    );
    this.bucketName = this.configService.get<string>(
      'R2_BUCKET_NAME',
      'marketspace-media',
    );
    this.r2AccountId = this.configService.get<string>('R2_ACCOUNT_ID', '');
    this.r2AccessKeyId = this.configService.get<string>('R2_ACCESS_KEY_ID', '');
    this.r2SecretAccessKey = this.configService.get<string>(
      'R2_SECRET_ACCESS_KEY',
      '',
    );
    this.nodeEnv = this.configService.get<string>('NODE_ENV', 'development');

    this.imageOptimizationQueue?.registerStorageAdapter({
      downloadBuffer: (storageKey, isLocalCms) =>
        this.downloadPublicObjectBuffer(storageKey, isLocalCms),
      uploadVariantBuffer: (
        storageKey,
        buffer,
        contentType,
        cacheControl,
        isLocalCms,
      ) =>
        this.uploadPublicObjectBuffer(
          storageKey,
          buffer,
          contentType,
          cacheControl,
          isLocalCms,
        ),
      getPublicDomain: () => this.publicDomain,
    });
  }

  private hasRealR2Credentials(): boolean {
    return (
      !!this.r2AccountId &&
      !!this.r2AccessKeyId &&
      !!this.r2SecretAccessKey &&
      !this.r2AccountId.startsWith('placeholder') &&
      !this.r2AccessKeyId.startsWith('placeholder') &&
      !this.r2SecretAccessKey.startsWith('placeholder')
    );
  }

  /**
   * Generates direct-to-storage AWS SigV4 presigned PUT URLs for Cloudflare R2, isolated per user.
   */
  async generateImageUploadUrls(
    userId: string,
    dto: PresignedUploadDto,
  ): Promise<PresignedTarget[]> {
    const targets: PresignedTarget[] = [];
    const datePrefix = new Date().toISOString().slice(0, 7);
    const hasCredentials = this.hasRealR2Credentials();

    if (!hasCredentials && this.nodeEnv === 'production') {
      throw new InternalServerErrorException(
        'Cloudflare R2 storage credentials are missing in production environment',
      );
    }

    for (const mime of dto.contentTypes) {
      const ext = this.getExtensionFromMime(mime);
      const randomUuid = crypto.randomUUID();
      const storageKey = `uploads/images/${datePrefix}/${userId}/${randomUuid}.${ext}`;
      const publicUrl = `${this.publicDomain}/${storageKey}`;

      let uploadUrl: string;
      if (hasCredentials) {
        uploadUrl = this.signR2PresignedPutUrl(storageKey, mime, 900);
      } else {
        this.logger.warn(
          `[MediaService] Using local fallback upload URL for ${storageKey} (R2 credentials not configured)`,
        );
        const token = crypto.randomBytes(16).toString('hex');
        uploadUrl = `https://${this.bucketName}.r2.cloudflarestorage.com/${storageKey}?X-Amz-Expires=900&token=${token}`;
      }

      targets.push({
        key: storageKey,
        uploadUrl,
        publicUrl,
        contentType: mime,
      });
    }

    return targets;
  }

  /**
   * Computes a standard AWS Signature Version 4 (SigV4) presigned PUT URL for Cloudflare R2.
   */
  signR2PresignedPutUrl(
    storageKey: string,
    contentType: string,
    expiresSeconds = 900,
    now = new Date(),
  ): string {
    const host = `${this.r2AccountId}.r2.cloudflarestorage.com`;
    const region = 'auto';
    const service = 's3';
    const amzDate = now.toISOString().replace(/[:-]|\.\d{3}/g, '');
    const dateStamp = amzDate.slice(0, 8);
    const credentialScope = `${dateStamp}/${region}/${service}/aws4_request`;
    const canonicalUri = `/${encodeURIComponent(this.bucketName)}/${storageKey
      .split('/')
      .map((seg) => encodeURIComponent(seg))
      .join('/')}`;

    const queryParams = new URLSearchParams({
      'X-Amz-Algorithm': 'AWS4-HMAC-SHA256',
      'X-Amz-Credential': `${this.r2AccessKeyId}/${credentialScope}`,
      'X-Amz-Date': amzDate,
      'X-Amz-Expires': String(expiresSeconds),
      'X-Amz-SignedHeaders': 'content-type;host',
    });
    queryParams.sort();
    const canonicalQuery = queryParams.toString();

    const canonicalHeaders = `content-type:${contentType}\nhost:${host}\n`;
    const canonicalRequest = [
      'PUT',
      canonicalUri,
      canonicalQuery,
      canonicalHeaders,
      'content-type;host',
      'UNSIGNED-PAYLOAD',
    ].join('\n');

    const stringToSign = [
      'AWS4-HMAC-SHA256',
      amzDate,
      credentialScope,
      crypto.createHash('sha256').update(canonicalRequest).digest('hex'),
    ].join('\n');

    const kDate = this.hmac(`AWS4${this.r2SecretAccessKey}`, dateStamp);
    const kRegion = this.hmac(kDate, region);
    const kService = this.hmac(kRegion, service);
    const kSigning = this.hmac(kService, 'aws4_request');
    const signature = crypto
      .createHmac('sha256', kSigning)
      .update(stringToSign)
      .digest('hex');

    return `https://${host}${canonicalUri}?${canonicalQuery}&X-Amz-Signature=${signature}`;
  }

  private hmac(key: string | Buffer, data: string): Buffer {
    return crypto.createHmac('sha256', key).update(data).digest();
  }

  /**
   * Computes a SigV4 presigned DELETE URL for the public media R2 bucket.
   */
  signR2PresignedDeleteUrl(
    storageKey: string,
    expiresSeconds = 60,
    now = new Date(),
  ): string {
    const host = `${this.r2AccountId}.r2.cloudflarestorage.com`;
    const region = 'auto';
    const service = 's3';
    const amzDate = now.toISOString().replace(/[:-]|\.\d{3}/g, '');
    const dateStamp = amzDate.slice(0, 8);
    const credentialScope = `${dateStamp}/${region}/${service}/aws4_request`;
    const canonicalUri = `/${encodeURIComponent(this.bucketName)}/${storageKey
      .split('/')
      .map((seg) => encodeURIComponent(seg))
      .join('/')}`;

    const queryParams = new URLSearchParams({
      'X-Amz-Algorithm': 'AWS4-HMAC-SHA256',
      'X-Amz-Credential': `${this.r2AccessKeyId}/${credentialScope}`,
      'X-Amz-Date': amzDate,
      'X-Amz-Expires': String(expiresSeconds),
      'X-Amz-SignedHeaders': 'host',
    });
    queryParams.sort();
    const canonicalQuery = queryParams.toString();

    const canonicalRequest = [
      'DELETE',
      canonicalUri,
      canonicalQuery,
      `host:${host}\n`,
      'host',
      'UNSIGNED-PAYLOAD',
    ].join('\n');

    const stringToSign = [
      'AWS4-HMAC-SHA256',
      amzDate,
      credentialScope,
      crypto.createHash('sha256').update(canonicalRequest).digest('hex'),
    ].join('\n');

    const kDate = this.hmac(`AWS4${this.r2SecretAccessKey}`, dateStamp);
    const kRegion = this.hmac(kDate, region);
    const kService = this.hmac(kRegion, service);
    const kSigning = this.hmac(kService, 'aws4_request');
    const signature = crypto
      .createHmac('sha256', kSigning)
      .update(stringToSign)
      .digest('hex');

    return `https://${host}${canonicalUri}?${canonicalQuery}&X-Amz-Signature=${signature}`;
  }

  /**
   * Validates public listing media storage key structure (blocks path traversal
   * and prevents accidentally deleting private KYC verification objects).
   */
  assertValidPublicMediaKey(storageKey: string): void {
    if (
      !storageKey ||
      typeof storageKey !== 'string' ||
      storageKey !== storageKey.trim() ||
      storageKey.startsWith('/') ||
      storageKey.includes('..') ||
      storageKey.includes('\\') ||
      storageKey.includes('?') ||
      storageKey.includes('#') ||
      storageKey.includes('\0') ||
      /%2e|%2f|%5c/i.test(storageKey) ||
      !storageKey.startsWith('uploads/images/')
    ) {
      throw new ForbiddenException('Invalid public media storage key format');
    }
  }

  /**
   * Idempotently deletes a public listing media object from Cloudflare R2.
   * Treats 200/204/404 as already deleted; throws on 5xx/network failure so
   * callers can keep DB rows for retry.
   */
  async deletePublicObject(storageKey: string): Promise<{
    deleted: boolean;
    skippedReason?: 'NO_R2_CREDENTIALS';
    statusCode?: number;
  }> {
    this.assertValidPublicMediaKey(storageKey);

    if (!this.hasRealR2Credentials()) {
      return { deleted: true, skippedReason: 'NO_R2_CREDENTIALS' };
    }

    const deleteUrl = this.signR2PresignedDeleteUrl(storageKey, 60);
    const response = await fetch(deleteUrl, {
      method: 'DELETE',
      signal: AbortSignal.timeout(10_000),
    });

    if (
      response.status === 204 ||
      response.status === 200 ||
      response.status === 404
    ) {
      return { deleted: true, statusCode: response.status };
    }

    throw new InternalServerErrorException(
      `Failed to delete public media object from R2 (HTTP ${response.status})`,
    );
  }

  /**
   * Deletes an original public object AND all of its deterministic optimized
   * variants safely (ignoring 404 on missing variants).
   */
  async deletePublicObjectAndVariants(storageKey: string): Promise<{
    deleted: boolean;
    variantsDeleted: number;
  }> {
    await this.deletePublicObject(storageKey);

    let variantsDeleted = 0;
    const variantKeys =
      this.imageOptimization?.listAllPossibleVariantKeys(storageKey) ?? [];
    for (const variantKey of variantKeys) {
      try {
        await this.deletePublicObject(variantKey);
        variantsDeleted++;
      } catch (err: any) {
        this.logger.warn(
          `[MediaService] Variant cleanup deferred for ${variantKey}: ${err?.message || err}`,
        );
      }
    }

    return { deleted: true, variantsDeleted };
  }

  /**
   * Downloads a stored public image buffer from R2 (or local CMS disk fallback)
   * for asynchronous background optimization.
   */
  async downloadPublicObjectBuffer(
    storageKey: string,
    isLocalCms = false,
  ): Promise<Buffer | null> {
    const cleanKey = storageKey.replace(/^\/+/, '');
    if (isLocalCms || !this.hasRealR2Credentials()) {
      const diskPath = path.resolve(process.cwd(), 'public', cleanKey);
      try {
        return await fs.readFile(diskPath);
      } catch {
        return null;
      }
    }

    const publicUrl = `${this.publicDomain}/${cleanKey}`;
    try {
      const res = await fetch(publicUrl, {
        method: 'GET',
        signal: AbortSignal.timeout(15_000),
      });
      if (!res.ok) return null;
      return Buffer.from(await res.arrayBuffer());
    } catch {
      return null;
    }
  }

  /**
   * Uploads an immutable image variant buffer to R2 (with Cache-Control) or local disk.
   */
  async uploadPublicObjectBuffer(
    storageKey: string,
    buffer: Buffer,
    contentType: string,
    cacheControl = IMMUTABLE_CACHE_CONTROL,
    isLocalCms = false,
  ): Promise<string> {
    const cleanKey = storageKey.replace(/^\/+/, '');
    if (!isLocalCms && this.hasRealR2Credentials()) {
      const presignedUrl = this.signR2PresignedPutUrl(
        cleanKey,
        contentType,
        300,
      );
      const res = await fetch(presignedUrl, {
        method: 'PUT',
        headers: {
          'Content-Type': contentType,
          'Content-Length': String(buffer.length),
          'Cache-Control': cacheControl,
        },
        body: new Uint8Array(buffer),
      });
      if (!res.ok) {
        throw new InternalServerErrorException(
          `Failed to upload image variant ${cleanKey} to R2 (HTTP ${res.status})`,
        );
      }
      return `${this.publicDomain}/${cleanKey}`;
    }

    const diskPath = path.resolve(process.cwd(), 'public', cleanKey);
    await fs.mkdir(path.dirname(diskPath), { recursive: true });
    await fs.writeFile(diskPath, buffer);
    return `/${cleanKey}`;
  }

  /**
   * Strictly validates storage key structure, resource type, owner identity, and blocks path traversal.
   * Supports both image keys:  uploads/images/YYYY-MM/<userId>/<uuid>.<ext>
   * and video keys:            uploads/videos/YYYY-MM/<userId>/<uuid>.<ext>
   */
  validateStorageKeyOwnership(userId: string, storageKey: string): void {
    if (!storageKey || typeof storageKey !== 'string') {
      throw new ForbiddenException('Invalid storage key');
    }

    if (
      storageKey !== storageKey.trim() ||
      storageKey.startsWith('/') ||
      storageKey.includes('..') ||
      storageKey.includes('\\') ||
      storageKey.includes('?') ||
      storageKey.includes('#') ||
      storageKey.includes('\0') ||
      /%2e|%2f|%5c/i.test(storageKey)
    ) {
      throw new ForbiddenException(
        'Invalid storage key format or disallowed path characters',
      );
    }

    const segments = storageKey.split('/');
    if (segments.length !== 5) {
      throw new ForbiddenException(
        'Storage key does not match allowed storage path structure',
      );
    }

    const [root, resourceType, datePrefix, ownerSegment, fileName] = segments;

    if (root !== 'uploads' || !['images', 'videos'].includes(resourceType)) {
      throw new ForbiddenException('Unsupported media resource path');
    }

    if (!/^\d{4}-(0[1-9]|1[0-2])$/.test(datePrefix)) {
      throw new ForbiddenException('Invalid media storage date prefix');
    }

    if (!userId || ownerSegment !== userId) {
      throw new ForbiddenException(
        'Cannot confirm upload for storage keys belonging to other users',
      );
    }

    const allowedExt =
      resourceType === 'videos'
        ? /^[a-zA-Z0-9_-]{1,128}\.(mp4|webm|mov)$/i
        : /^[a-zA-Z0-9_-]{1,128}\.(jpg|jpeg|png|webp)$/i;

    if (!allowedExt.test(fileName)) {
      throw new ForbiddenException('Invalid media filename or extension');
    }
  }

  /**
   * Generates a Cloudflare Stream direct-upload token so the mobile client can
   * upload a compressed video without routing binary data through the API server.
   * Falls back to a mock response in development (no Stream credentials).
   */
  async generateVideoUploadToken(userId: string): Promise<{
    streamUid: string;
    uploadUrl: string;
    storageKey: string;
  }> {
    const streamAccountId = this.configService.get<string>(
      'CLOUDFLARE_ACCOUNT_ID',
      '',
    );
    const streamToken = this.configService.get<string>(
      'CLOUDFLARE_STREAM_API_TOKEN',
      '',
    );

    const datePrefix = new Date().toISOString().slice(0, 7);
    const uid = crypto.randomUUID();
    const storageKey = `uploads/videos/${datePrefix}/${userId}/${uid}.mp4`;

    const hasStreamCredentials =
      !!streamAccountId &&
      !!streamToken &&
      !streamAccountId.startsWith('placeholder');

    if (!hasStreamCredentials) {
      this.logger.warn(
        '[MediaService] Cloudflare Stream credentials not configured — returning mock video upload token',
      );
      return {
        streamUid: `mock-stream-${uid}`,
        uploadUrl: `https://upload.videodelivery.net/mock/${uid}`,
        storageKey,
      };
    }

    // Cloudflare Stream: request a direct upload URL (TUS protocol)
    const streamRes = await fetch(
      `https://api.cloudflare.com/client/v4/accounts/${streamAccountId}/stream/direct_upload`,
      {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${streamToken}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          maxDurationSeconds: 120,
          creator: userId,
          meta: { storageKey },
        }),
        signal: AbortSignal.timeout(10_000),
      },
    );

    if (!streamRes.ok) {
      this.logger.error(
        `[MediaService] Cloudflare Stream direct upload request failed: ${streamRes.status}`,
      );
      throw new InternalServerErrorException(
        'Failed to request video upload token from Cloudflare Stream',
      );
    }

    const body = (await streamRes.json()) as {
      result: { uid: string; uploadURL: string };
    };

    return {
      streamUid: body.result.uid,
      uploadUrl: body.result.uploadURL,
      storageKey,
    };
  }

  /**
   * Verifies the sha256 checksum of a confirmed upload against the declared value.
   * Called only when the client includes an x-sha256 header on the presigned PUT.
   */
  verifyUploadChecksum(
    buffer: Buffer,
    declaredChecksum: string | undefined,
  ): void {
    if (!declaredChecksum) return;
    const actual = sha256Hex(buffer);
    if (actual !== declaredChecksum.toLowerCase()) {
      throw new BadRequestException(
        'Upload integrity check failed: SHA-256 mismatch',
      );
    }
  }

  /**
   * Returns whether the buffer passes magic-bytes verification for the declared MIME type.
   * Used during confirm-upload to reject MIME-spoofed files.
   * Note: the backend receives the storageKey (not the binary), so this is called
   * only when the client sends a sample header buffer via x-file-header (optional fast path).
   */
  checkMagicBytes(headerBytes: Buffer | undefined, mime: string): boolean {
    if (!headerBytes || headerBytes.length < 12) return true; // tolerate missing header
    return verifyMagicBytes(headerBytes, mime);
  }

  get maxImageBytes(): number {
    return MAX_IMAGE_BYTES;
  }

  /**
   * Confirms upload completion, validates strict path isolation, and optionally attaches to listing.
   */
  async confirmUpload(userId: string, dto: ConfirmUploadDto) {
    this.validateStorageKeyOwnership(userId, dto.storageKey);

    const publicUrl = `${this.publicDomain}/${dto.storageKey}`;
    let mediaRecord = null;

    if (dto.listingId) {
      const listing = await this.prisma.listing.findUnique({
        where: { id: dto.listingId },
        include: { account: true },
      });

      if (!listing || listing.deletedAt) {
        throw new NotFoundException('Listing not found');
      }

      if (listing.account.ownerUserId !== userId) {
        const member = await this.prisma.accountMember.findUnique({
          where: {
            uq_account_user: {
              accountId: listing.accountId,
              userId,
            },
          },
        });
        if (!member) {
          throw new ForbiddenException(
            'You do not have permission to attach media to this listing',
          );
        }
      }

      if (dto.isPrimary) {
        await this.prisma.listingMedia.updateMany({
          where: { listingId: dto.listingId },
          data: { isPrimary: false },
        });
      }

      mediaRecord = await this.prisma.listingMedia.create({
        data: {
          listingId: dto.listingId,
          mediaType: 'image',
          storageKey: dto.storageKey,
          publicUrl,
          thumbnailUrl: publicUrl,
          sortOrder: dto.sortOrder ?? 0,
          isPrimary: dto.isPrimary ?? false,
          processingStatus: 'ready',
        },
      });
    }

    // Enqueue asynchronous variant generation (non-blocking, idempotent, retryable)
    if (this.imageOptimizationQueue) {
      this.imageOptimizationQueue
        .enqueueOptimization({
          storageKey: dto.storageKey,
          mediaId: mediaRecord?.id ?? null,
          category: 'listing',
        })
        .catch((err) => {
          this.logger.warn(
            `[MediaService] Failed to enqueue optimization for ${dto.storageKey}: ${err?.message || err}`,
          );
        });
    }

    return {
      success: true,
      storageKey: dto.storageKey,
      publicUrl,
      mediaId: mediaRecord?.id ?? null,
      processingStatus: 'ready',
      ...(this.imageOptimization
        ? {
            variants: this.imageOptimization.buildVariantUrlMap(
              this.publicDomain,
              dto.storageKey,
            ),
          }
        : {}),
    };
  }

  /**
   * Validates and stores an admin CMS image buffer (Onboarding, Banners, Shortcuts).
   * Uses Cloudflare R2 when configured; falls back to local static storage in dev/staging.
   * Never stores image binaries in PostgreSQL.
   */
  async uploadCmsImageBuffer(params: {
    buffer: Buffer;
    contentType: string;
    folder: string;
    staffId: string;
  }): Promise<{
    storageKey: string;
    publicUrl: string;
    contentType: string;
    sizeBytes: number;
    sha256: string;
  }> {
    const allowedMimes = new Set<string>([
      AllowedImageMime.JPEG,
      AllowedImageMime.PNG,
      AllowedImageMime.WEBP,
    ]);
    if (!allowedMimes.has(params.contentType)) {
      throw new BadRequestException(
        'Unsupported image MIME type. Allowed: image/jpeg, image/png, image/webp.',
      );
    }

    const safeFolder = params.folder.replace(/[^a-z0-9_-]/gi, '') || 'cms';

    let sha256: string;
    if (this.imageOptimization) {
      const validated = await this.imageOptimization.validateImageBuffer(
        params.buffer,
        params.contentType,
        safeFolder,
      );
      sha256 = validated.sha256;
    } else {
      if (params.buffer.length === 0 || params.buffer.length > MAX_IMAGE_BYTES) {
        throw new BadRequestException(
          `Image size must be between 1 byte and ${Math.round(MAX_IMAGE_BYTES / (1024 * 1024))} MB.`,
        );
      }

      if (!verifyMagicBytes(params.buffer, params.contentType)) {
        throw new BadRequestException(
          'Uploaded file content does not match its declared image MIME type.',
        );
      }

      sha256 = sha256Hex(params.buffer);
    }

    const ext = this.getExtensionFromMime(params.contentType as AllowedImageMime);
    const datePrefix = new Date().toISOString().slice(0, 7);
    const filename = `${crypto.randomUUID()}.${ext}`;
    const storageKey = `cms/${safeFolder}/${datePrefix}/${filename}`;

    if (this.hasRealR2Credentials()) {
      const presignedUrl = this.signR2PresignedPutUrl(
        `uploads/${storageKey}`,
        params.contentType,
        300,
      );
      const res = await fetch(presignedUrl, {
        method: 'PUT',
        headers: {
          'Content-Type': params.contentType,
          'Content-Length': String(params.buffer.length),
          'Cache-Control': IMMUTABLE_CACHE_CONTROL,
        },
        body: new Uint8Array(params.buffer),
      });
      if (!res.ok) {
        this.logger.error(
          `[MediaService] R2 upload failed (${res.status}) for ${storageKey}`,
        );
        throw new InternalServerErrorException(
          'Failed to store uploaded image in object storage.',
        );
      }
      const fullStorageKey = `uploads/${storageKey}`;
      this.imageOptimizationQueue
        ?.enqueueOptimization({
          storageKey: fullStorageKey,
          declaredMime: params.contentType,
          category: safeFolder,
          isLocalCms: false,
        })
        .catch(() => {});
      return {
        storageKey: fullStorageKey,
        publicUrl: `${this.publicDomain}/${fullStorageKey}`,
        contentType: params.contentType,
        sizeBytes: params.buffer.length,
        sha256,
      };
    }

    const diskDir = path.resolve(
      process.cwd(),
      'public',
      'uploads',
      'cms',
      safeFolder,
      datePrefix,
    );
    await fs.mkdir(diskDir, { recursive: true });
    await fs.writeFile(path.join(diskDir, filename), params.buffer);

    const fullStorageKey = `uploads/${storageKey}`;
    this.imageOptimizationQueue
      ?.enqueueOptimization({
        storageKey: fullStorageKey,
        declaredMime: params.contentType,
        category: safeFolder,
        isLocalCms: true,
      })
      .catch(() => {});

    return {
      storageKey: fullStorageKey,
      publicUrl: `/${fullStorageKey}`,
      contentType: params.contentType,
      sizeBytes: params.buffer.length,
      sha256,
    };
  }

  private getExtensionFromMime(mime: AllowedImageMime): string {
    switch (mime) {
      case AllowedImageMime.JPEG:
        return 'jpg';
      case AllowedImageMime.PNG:
        return 'png';
      case AllowedImageMime.WEBP:
        return 'webp';
      default:
        return 'jpg';
    }
  }
}
