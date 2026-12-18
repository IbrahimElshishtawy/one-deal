import { BadRequestException } from '@nestjs/common';
// eslint-disable-next-line @typescript-eslint/no-var-requires
const sharp = require('sharp') as typeof import('sharp').default;
import {
  ImageOptimizationService,
  IMMUTABLE_CACHE_CONTROL,
} from './image-optimization.service';
import { ImageOptimizationQueueService } from './image-optimization.queue';

describe('ImageOptimizationService', () => {
  let service: ImageOptimizationService;

  beforeEach(() => {
    service = new ImageOptimizationService();
  });

  async function createSyntheticJpeg(width: number, height: number): Promise<Buffer> {
    return sharp({
      create: {
        width,
        height,
        channels: 3,
        background: { r: 27, g: 43, b: 72 },
      },
    })
      .jpeg({ quality: 92 })
      .toBuffer();
  }

  async function createSyntheticTransparentPng(
    width: number,
    height: number,
  ): Promise<Buffer> {
    return sharp({
      create: {
        width,
        height,
        channels: 4,
        background: { r: 217, g: 119, b: 6, alpha: 0.5 },
      },
    })
      .png()
      .toBuffer();
  }

  describe('validateImageBuffer', () => {
    it('accepts a valid JPEG and returns decoded dimensions + sha256', async () => {
      const buf = await createSyntheticJpeg(800, 600);
      const meta = await service.validateImageBuffer(buf, 'image/jpeg', 'listing');

      expect(meta.format).toBe('jpeg');
      expect(meta.mimeType).toBe('image/jpeg');
      expect(meta.width).toBe(800);
      expect(meta.height).toBe(600);
      expect(meta.hasAlpha).toBe(false);
      expect(meta.sizeBytes).toBe(buf.length);
      expect(meta.sha256).toHaveLength(64);
    });

    it('rejects empty buffers', async () => {
      await expect(
        service.validateImageBuffer(Buffer.alloc(0), 'image/jpeg', 'cms'),
      ).rejects.toThrow(BadRequestException);
    });

    it('rejects MIME-spoofed payloads (HTML pretending to be JPEG)', async () => {
      const spoofed = Buffer.from('<html><script>alert(1)</script></html>');
      await expect(
        service.validateImageBuffer(spoofed, 'image/jpeg', 'cms'),
      ).rejects.toThrow(BadRequestException);
    });

    it('rejects corrupted binary payloads with fake JPEG magic bytes', async () => {
      const fakeJpeg = Buffer.from([
        0xff, 0xd8, 0xff, 0xe0, 0x00, 0x10, 0x4a, 0x46, 0x49, 0x46, 0x00, 0x01,
        0xde, 0xad, 0xbe, 0xef,
      ]);
      await expect(
        service.validateImageBuffer(fakeJpeg, 'image/jpeg', 'cms'),
      ).rejects.toThrow(BadRequestException);
    });

    it('rejects PNG labeled as image/jpeg', async () => {
      const png = await createSyntheticTransparentPng(200, 200);
      await expect(
        service.validateImageBuffer(png, 'image/jpeg', 'cms'),
      ).rejects.toThrow(BadRequestException);
    });

    it('rejects images smaller than minimum dimension (16px)', async () => {
      const tiny = await createSyntheticJpeg(8, 8);
      await expect(
        service.validateImageBuffer(tiny, 'image/jpeg', 'cms'),
      ).rejects.toThrow(BadRequestException);
    });

    it('enforces category-specific size limits (shortcuts <= 2 MB)', async () => {
      const oversized = Buffer.alloc(2 * 1024 * 1024 + 10);
      oversized[0] = 0xff;
      oversized[1] = 0xd8;
      oversized[2] = 0xff;
      await expect(
        service.validateImageBuffer(oversized, 'image/jpeg', 'shortcuts'),
      ).rejects.toThrow(BadRequestException);
    });
  });

  describe('generateVariants', () => {
    it('generates 160w, 320w, 640w, 1080w WebP + JPEG fallback for large opaque JPEG', async () => {
      const source = await createSyntheticJpeg(1600, 1000);
      const storageKey = 'uploads/images/2026-12/user-1/photo.jpg';

      const result = await service.generateVariants({
        buffer: source,
        storageKey,
        declaredMime: 'image/jpeg',
        includeAvif: true,
      });

      expect(result.original.width).toBe(1600);
      expect(result.original.height).toBe(1000);
      expect(result.primaryWebpVariantKey).toBe(
        'uploads/images/2026-12/user-1/photo_320w.webp',
      );

      const webpVariants = result.variants.filter((v) => v.format === 'webp');
      expect(webpVariants.map((v) => v.tier)).toEqual([
        'thumbnail',
        'small',
        'medium',
        'large',
      ]);
      expect(webpVariants.map((v) => v.width)).toEqual([160, 320, 640, 1080]);

      const jpegFallback = result.variants.find((v) => v.format === 'jpeg');
      expect(jpegFallback).toBeDefined();
      expect(jpegFallback?.storageKey).toBe(
        'uploads/images/2026-12/user-1/photo_640w.jpg',
      );
    });

    it('skips JPEG fallback for transparent PNGs and never upscales small sources', async () => {
      const source = await createSyntheticTransparentPng(400, 300);
      const result = await service.generateVariants({
        buffer: source,
        storageKey: 'uploads/cms/banners/2026-12/logo.png',
        declaredMime: 'image/png',
        includeAvif: false,
      });

      expect(result.variants.some((v) => v.format === 'jpeg')).toBe(false);
      // Should not upscale 400px source beyond 400px
      for (const variant of result.variants) {
        expect(variant.width).toBeLessThanOrEqual(400);
      }
      // Should skip 1080w tier for <=640px originals
      expect(result.variants.some((v) => v.tier === 'large')).toBe(false);
    });

    it('lists deterministic variant keys for safe orphan cleanup', () => {
      const keys = service.listAllPossibleVariantKeys(
        'uploads/images/2026-12/u1/abc.jpg',
      );
      expect(keys).toContain('uploads/images/2026-12/u1/abc_160w.webp');
      expect(keys).toContain('uploads/images/2026-12/u1/abc_320w.webp');
      expect(keys).toContain('uploads/images/2026-12/u1/abc_640w.webp');
      expect(keys).toContain('uploads/images/2026-12/u1/abc_1080w.webp');
      expect(keys).toContain('uploads/images/2026-12/u1/abc_640w.jpg');
    });
  });

  describe('ImageOptimizationQueueService', () => {
    it('produces deterministic jobIds and processes jobs idempotently', async () => {
      const source = await createSyntheticJpeg(1200, 800);
      const uploaded: Array<{ key: string; cacheControl: string }> = [];
      const mockPrisma: any = {
        listingMedia: {
          update: jest.fn().mockResolvedValue({}),
        },
      };

      const queueService = new ImageOptimizationQueueService(
        service,
        mockPrisma,
      );
      queueService.registerStorageAdapter({
        downloadBuffer: jest.fn().mockResolvedValue(source),
        uploadVariantBuffer: jest
          .fn()
          .mockImplementation(async (key, _buf, _ct, cacheControl) => {
            uploaded.push({ key, cacheControl });
            return `https://cdn.marketspace.eg/${key}`;
          }),
        getPublicDomain: () => 'https://cdn.marketspace.eg',
      });

      const id1 = ImageOptimizationQueueService.buildJobId(
        'uploads/images/2026-12/u1/item.jpg',
      );
      const id2 = ImageOptimizationQueueService.buildJobId(
        'uploads/images/2026-12/u1/item.jpg',
      );
      expect(id1).toBe(id2);

      const jobResult = await queueService.processJob({
        storageKey: 'uploads/images/2026-12/u1/item.jpg',
        declaredMime: 'image/jpeg',
        mediaId: 'media-123',
      });

      expect(jobResult.processed).toBe(true);
      expect(jobResult.variantCount).toBeGreaterThanOrEqual(4);
      expect(jobResult.thumbnailUrl).toBe(
        'https://cdn.marketspace.eg/uploads/images/2026-12/u1/item_320w.webp',
      );
      expect(
        uploaded.every((u) => u.cacheControl === IMMUTABLE_CACHE_CONTROL),
      ).toBe(true);
      expect(mockPrisma.listingMedia.update).toHaveBeenCalledWith({
        where: { id: 'media-123' },
        data: {
          thumbnailUrl:
            'https://cdn.marketspace.eg/uploads/images/2026-12/u1/item_320w.webp',
          processingStatus: 'ready',
        },
      });
    });
  });
});
