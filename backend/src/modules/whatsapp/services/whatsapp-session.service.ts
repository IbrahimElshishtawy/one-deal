import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';
import * as QRCode from 'qrcode';
import { PrismaService } from '../../../core/database/prisma.service';
import { RedisService } from '../../../core/redis/redis.service';
import { WHATSAPP_DEFAULT_CONNECTION_ID } from '../whatsapp.constants';

export interface StoredQrState {
  qrCodeDataUrl: string;
  expiresAt: string;
}

export interface PersistedBaileysSessionState {
  creds: Record<string, unknown>;
  keys: Record<string, Record<string, unknown>>;
}

const QR_CACHE_PREFIX = 'whatsapp:qr:';

/**
 * Owns WhatsApp session credential encryption (AES-256-GCM) and ephemeral QR caching.
 * Session credentials are NEVER exposed via API responses or written to logs.
 */
@Injectable()
export class WhatsAppSessionService {
  private readonly logger = new Logger(WhatsAppSessionService.name);
  private readonly encryptionKey: Buffer;
  private readonly keyVersion = 'v1';

  constructor(
    private readonly prisma: PrismaService,
    private readonly redis: RedisService,
    private readonly configService: ConfigService,
  ) {
    const rawKey =
      this.configService.get<string>('WHATSAPP_SESSION_ENCRYPTION_KEY') ||
      this.configService.get<string>('ADMIN_MFA_ENCRYPTION_KEY') ||
      this.configService.get<string>('JWT_ACCESS_SECRET') ||
      'dev_only_whatsapp_session_encryption_key_not_for_prod';

    // Derive deterministic 32-byte AES-256 key using SHA-256
    this.encryptionKey = crypto.createHash('sha256').update(rawKey).digest();
  }

  getQrExpirySeconds(): number {
    return (
      this.configService.get<number>('WHATSAPP_QR_EXPIRY_SECONDS', 60) ?? 60
    );
  }

  encryptPayload(plaintext: string): {
    encryptedCreds: string;
    iv: string;
    authTag: string;
    fingerprint: string;
  } {
    const iv = crypto.randomBytes(12);
    const cipher = crypto.createCipheriv('aes-256-gcm', this.encryptionKey, iv);
    const encrypted = Buffer.concat([
      cipher.update(plaintext, 'utf8'),
      cipher.final(),
    ]);
    const authTag = cipher.getAuthTag();
    const fingerprint = crypto
      .createHash('sha256')
      .update(plaintext)
      .digest('hex')
      .slice(0, 32);

    return {
      encryptedCreds: encrypted.toString('base64'),
      iv: iv.toString('hex'),
      authTag: authTag.toString('hex'),
      fingerprint,
    };
  }

  decryptPayload(
    encryptedCreds: string,
    ivHex: string,
    authTagHex: string,
  ): string {
    const decipher = crypto.createDecipheriv(
      'aes-256-gcm',
      this.encryptionKey,
      Buffer.from(ivHex, 'hex'),
    );
    decipher.setAuthTag(Buffer.from(authTagHex, 'hex'));
    const decrypted = Buffer.concat([
      decipher.update(Buffer.from(encryptedCreds, 'base64')),
      decipher.final(),
    ]);
    return decrypted.toString('utf8');
  }

  async saveEncryptedSession(
    connectionId: string = WHATSAPP_DEFAULT_CONNECTION_ID,
    serializedState: string,
  ): Promise<void> {
    const { encryptedCreds, iv, authTag, fingerprint } =
      this.encryptPayload(serializedState);

    await this.prisma.whatsAppSessionMetadata.upsert({
      where: { connectionId },
      update: {
        encryptedCreds,
        iv,
        authTag,
        keyVersion: this.keyVersion,
        sessionFingerprint: fingerprint,
        lastSyncedAt: new Date(),
      },
      create: {
        connectionId,
        encryptedCreds,
        iv,
        authTag,
        keyVersion: this.keyVersion,
        sessionFingerprint: fingerprint,
        lastSyncedAt: new Date(),
      },
    });
  }

  async loadEncryptedSession(
    connectionId: string = WHATSAPP_DEFAULT_CONNECTION_ID,
  ): Promise<string | null> {
    const record = await this.prisma.whatsAppSessionMetadata.findUnique({
      where: { connectionId },
    });
    if (!record) return null;

    try {
      return this.decryptPayload(
        record.encryptedCreds,
        record.iv,
        record.authTag,
      );
    } catch (err: any) {
      this.logger.error(
        `Failed to decrypt WhatsApp session metadata for connection=${connectionId}: ${err?.message || 'decryption error'}`,
      );
      return null;
    }
  }

  async hasStoredSession(
    connectionId: string = WHATSAPP_DEFAULT_CONNECTION_ID,
  ): Promise<boolean> {
    const count = await this.prisma.whatsAppSessionMetadata.count({
      where: { connectionId },
    });
    return count > 0;
  }

  async clearSession(
    connectionId: string = WHATSAPP_DEFAULT_CONNECTION_ID,
  ): Promise<void> {
    await this.prisma.whatsAppSessionMetadata.deleteMany({
      where: { connectionId },
    });
    await this.clearActiveQr(connectionId);
  }

  async storeActiveQr(
    connectionId: string,
    rawQrString: string,
    ttlSeconds: number = this.getQrExpirySeconds(),
  ): Promise<StoredQrState> {
    const qrCodeDataUrl = await QRCode.toDataURL(rawQrString, {
      errorCorrectionLevel: 'M',
      margin: 2,
      width: 320,
    });
    const expiresAt = new Date(Date.now() + ttlSeconds * 1000).toISOString();
    const payload: StoredQrState = { qrCodeDataUrl, expiresAt };

    await this.redis.set(
      `${QR_CACHE_PREFIX}${connectionId}`,
      JSON.stringify(payload),
      ttlSeconds,
    );

    await this.prisma.whatsAppConnection.updateMany({
      where: { id: connectionId },
      data: {
        status: 'PAIRING',
        qrExpiresAt: new Date(expiresAt),
        lastError: null,
      },
    });

    return payload;
  }

  async getActiveQr(
    connectionId: string = WHATSAPP_DEFAULT_CONNECTION_ID,
  ): Promise<StoredQrState | null> {
    const raw = await this.redis.get<string>(`${QR_CACHE_PREFIX}${connectionId}`);
    if (!raw) return null;
    try {
      const parsed =
        typeof raw === 'string'
          ? (JSON.parse(raw) as StoredQrState)
          : (raw as unknown as StoredQrState);
      if (!parsed?.qrCodeDataUrl || !parsed?.expiresAt) return null;
      if (new Date(parsed.expiresAt).getTime() <= Date.now()) {
        await this.clearActiveQr(connectionId);
        return null;
      }
      return parsed;
    } catch {
      return null;
    }
  }

  async clearActiveQr(
    connectionId: string = WHATSAPP_DEFAULT_CONNECTION_ID,
  ): Promise<void> {
    await this.redis.del(`${QR_CACHE_PREFIX}${connectionId}`);
    await this.prisma.whatsAppConnection.updateMany({
      where: { id: connectionId },
      data: { qrExpiresAt: null },
    });
  }
}
