import { ConfigService } from '@nestjs/config';
import { InternalServerErrorException } from '@nestjs/common';
import * as crypto from 'crypto';
import { CloudflareStreamService } from './cloudflare-stream.service';

describe('CloudflareStreamService', () => {
  const createService = (overrides: Record<string, any> = {}) => {
    const config = {
      get: jest.fn((key: string, defaultVal?: any) =>
        key in overrides ? overrides[key] : defaultVal,
      ),
    } as unknown as ConfigService;
    return new CloudflareStreamService(config);
  };

  afterEach(() => {
    jest.restoreAllMocks();
  });

  it('requests Cloudflare Stream direct upload with requireSignedURLs: true when credentials exist', async () => {
    const fetchSpy = jest.spyOn(global, 'fetch').mockResolvedValue({
      ok: true,
      json: async () => ({
        success: true,
        result: {
          uid: 'cf-uid-123456',
          uploadURL: 'https://upload.videodelivery.net/cf-uid-123456',
        },
      }),
    } as any);

    const service = createService({
      CLOUDFLARE_STREAM_API_TOKEN: 'real-token',
      CLOUDFLARE_STREAM_ACCOUNT_ID: 'real-account',
      NODE_ENV: 'production',
    });

    const result = await service.createUploadSession({
      accountId: 'acc-1',
      userId: 'user-1',
      sectionSlug: 'cars',
      maxDurationSeconds: 45,
    });

    expect(result.streamUid).toBe('cf-uid-123456');
    expect(result.requireSignedUrls).toBe(true);
    const [, init] = fetchSpy.mock.calls[0];
    const parsedBody = JSON.parse((init as any).body);
    expect(parsedBody.requireSignedURLs).toBe(true);
    expect(parsedBody.maxDurationSeconds).toBe(45);
    expect(parsedBody.meta).toEqual({
      accountId: 'acc-1',
      userId: 'user-1',
      sectionSlug: 'cars',
    });
  });

  it('throws in production when Stream credentials are missing', async () => {
    const service = createService({ NODE_ENV: 'production' });
    await expect(
      service.createUploadSession({
        accountId: 'acc-1',
        userId: 'user-1',
        sectionSlug: 'cars',
        maxDurationSeconds: 30,
      }),
    ).rejects.toThrow(InternalServerErrorException);
  });

  it('rejects a successful-looking upload response without a safe upload URL', async () => {
    jest.spyOn(global, 'fetch').mockResolvedValue({
      ok: true,
      json: async () => ({
        success: true,
        result: {
          uid: 'cf-uid-123456',
          uploadURL: 'https://attacker.example/upload',
        },
      }),
    } as any);

    const service = createService({
      CLOUDFLARE_STREAM_API_TOKEN: 'real-token',
      CLOUDFLARE_STREAM_ACCOUNT_ID: 'real-account',
      NODE_ENV: 'production',
    });

    await expect(
      service.createUploadSession({
        accountId: 'acc-1',
        userId: 'user-1',
        sectionSlug: 'cars',
        maxDurationSeconds: 30,
      }),
    ).rejects.toThrow(InternalServerErrorException);
  });

  it('generates a valid RS256 signed playback JWT when signing keys are configured', () => {
    const { privateKey, publicKey } = crypto.generateKeyPairSync('rsa', {
      modulusLength: 2048,
      publicKeyEncoding: { type: 'spki', format: 'pem' },
      privateKeyEncoding: { type: 'pkcs8', format: 'pem' },
    });

    const service = createService({
      CLOUDFLARE_STREAM_SIGNING_KEY_ID: 'key-id-1',
      CLOUDFLARE_STREAM_SIGNING_KEY_PEM: privateKey,
      NODE_ENV: 'production',
    });

    const token = service.signPlaybackToken('stream-uid-abc', 600);
    expect(token).toBeTruthy();

    const [headerB64, payloadB64, sigB64] = token!.split('.');
    const header = JSON.parse(Buffer.from(headerB64, 'base64url').toString());
    const payload = JSON.parse(Buffer.from(payloadB64, 'base64url').toString());
    expect(header).toEqual({ alg: 'RS256', kid: 'key-id-1' });
    expect(payload.sub).toBe('stream-uid-abc');
    expect(payload.kid).toBe('key-id-1');
    expect(payload.exp - payload.nbf).toBe(610);

    const verified = crypto.verify(
      'RSA-SHA256',
      Buffer.from(`${headerB64}.${payloadB64}`),
      publicKey,
      Buffer.from(sigB64, 'base64url'),
    );
    expect(verified).toBe(true);
  });

  it('verifies HMAC-SHA256 webhook signatures and rejects expired timestamps', () => {
    const secret = 'test-webhook-secret';
    const service = createService({
      CLOUDFLARE_STREAM_WEBHOOK_SECRET: secret,
      VIDEO_WEBHOOK_TOLERANCE_SEC: 300,
    });

    const now = Math.floor(Date.now() / 1000);
    const rawBody = JSON.stringify({
      uid: 'abcdef123456',
      readyToStream: true,
    });
    const sig = crypto
      .createHmac('sha256', secret)
      .update(`${now}.${rawBody}`)
      .digest('hex');

    expect(
      service.verifyWebhookSignature(rawBody, `time=${now},sig1=${sig}`),
    ).toBe(true);
    expect(
      service.verifyWebhookSignature(
        rawBody,
        `time=${now},sig1=${'0'.repeat(64)}`,
      ),
    ).toBe(false);
    expect(service.isTimestampFresh(String(now - 600), now)).toBe(false);
    expect(service.isTimestampFresh(String(now - 60), now)).toBe(true);
  });
});
