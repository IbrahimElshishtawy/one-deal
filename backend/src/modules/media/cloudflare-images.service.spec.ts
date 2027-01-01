import { InternalServerErrorException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { CloudflareImagesService } from './cloudflare-images.service';

describe('CloudflareImagesService', () => {
  const makeService = (overrides: Record<string, string>) => {
    const configService = {
      get: jest.fn((key: string, fallback = '') => overrides[key] ?? fallback),
    } as unknown as ConfigService;
    return new CloudflareImagesService(configService);
  };

  it('builds delivery URLs for all configured variants', () => {
    const service = makeService({
      CLOUDFLARE_IMAGES_ACCOUNT_HASH: 'abc123hash',
    });
    const variants = service.buildVariantMap('img-1');
    expect(variants.thumbnail).toBe(
      'https://imagedelivery.net/abc123hash/img-1/thumbnail',
    );
    expect(variants.medium).toBe(
      'https://imagedelivery.net/abc123hash/img-1/medium',
    );
    expect(variants.original).toBe(
      'https://imagedelivery.net/abc123hash/img-1/original',
    );
  });

  it('fails closed in production when credentials are missing', async () => {
    const service = makeService({ NODE_ENV: 'production' });
    expect(service.hasRealCredentials()).toBe(false);
    await expect(
      service.createDirectUploadUrl({ ownerUserId: 'user-1' }),
    ).rejects.toThrow(InternalServerErrorException);
  });

  it('returns non-production upload session when credentials are not configured in development', async () => {
    const service = makeService({ NODE_ENV: 'development' });
    const res = await service.createDirectUploadUrl({
      ownerUserId: 'user-1',
      requireSignedUrls: true,
    });
    expect(res.imageId).toBeTruthy();
    expect(res.uploadUrl).toContain('upload.imagedelivery.net');
    expect(res.requireSignedUrls).toBe(true);
  });
});
