import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { WhatsAppConnection } from '@prisma/client';
import { PrismaService } from '../../../core/database/prisma.service';
import { SecurityAuditService } from '../../../core/security/security-audit.service';
import {
  WhatsAppConnectionSnapshot,
  WhatsAppProvider,
  WhatsAppQrPairingResult,
} from '../interfaces/whatsapp-provider.interface';
import { BaileysWhatsAppProvider } from '../providers/baileys-whatsapp.provider';
import { MetaCloudWhatsAppProvider } from '../providers/meta-cloud-whatsapp.provider';
import {
  WHATSAPP_DEFAULT_CONNECTION_ID,
  WhatsAppConnectionStatus,
  WhatsAppProviderType,
} from '../whatsapp.constants';
import { WhatsAppSessionService } from './whatsapp-session.service';

@Injectable()
export class WhatsAppConnectionService {
  private readonly logger = new Logger(WhatsAppConnectionService.name);

  constructor(
    private readonly prisma: PrismaService,
    private readonly configService: ConfigService,
    private readonly securityAudit: SecurityAuditService,
    private readonly sessionService: WhatsAppSessionService,
    private readonly baileysProvider: BaileysWhatsAppProvider,
    private readonly metaCloudProvider: MetaCloudWhatsAppProvider,
  ) {}

  async getOrCreateConnection(
    connectionId: string = WHATSAPP_DEFAULT_CONNECTION_ID,
  ): Promise<WhatsAppConnection> {
    let record = await this.prisma.whatsAppConnection.findUnique({
      where: { id: connectionId },
    });

    if (!record) {
      const defaultProvider =
        (this.configService.get<string>('WHATSAPP_PROVIDER') as
          | WhatsAppProviderType
          | undefined) || 'BAILEYS_QR';
      record = await this.prisma.whatsAppConnection.upsert({
        where: { id: connectionId },
        update: {},
        create: {
          id: connectionId,
          providerType: defaultProvider,
          status: 'DISCONNECTED',
        },
      });
    }

    return record;
  }

  getProviderByType(type: string): WhatsAppProvider {
    if (type === 'META_CLOUD') {
      return this.metaCloudProvider;
    }
    return this.baileysProvider;
  }

  async getActiveProvider(
    connectionId: string = WHATSAPP_DEFAULT_CONNECTION_ID,
  ): Promise<WhatsAppProvider> {
    const conn = await this.getOrCreateConnection(connectionId);
    return this.getProviderByType(conn.providerType);
  }

  async getSanitizedConnectionStatus(
    connectionId: string = WHATSAPP_DEFAULT_CONNECTION_ID,
  ): Promise<WhatsAppConnectionSnapshot> {
    const conn = await this.getOrCreateConnection(connectionId);
    const provider = this.getProviderByType(conn.providerType);
    const runtime = await provider.getRuntimeStatus();
    const activeQr = await this.sessionService.getActiveQr(connectionId);
    const hasStoredSession =
      await this.sessionService.hasStoredSession(connectionId);
    const activeLeaseOwner =
      await this.sessionService.getActiveLeaseOwner(connectionId);
    const ownedByRemoteReplica = Boolean(
      activeLeaseOwner && activeLeaseOwner !== this.sessionService.instanceId,
    );

    const status = (
      runtime.status === 'DISCONNECTED' &&
      ownedByRemoteReplica &&
      conn.status === 'CONNECTED'
        ? 'CONNECTED'
        : runtime.status || conn.status
    ) as WhatsAppConnectionStatus;
    const qrExpiresAt =
      activeQr?.expiresAt ??
      (conn.qrExpiresAt ? conn.qrExpiresAt.toISOString() : null);
    const qrExpired = Boolean(
      status === 'PAIRING' &&
        (!activeQr ||
          (qrExpiresAt && new Date(qrExpiresAt).getTime() <= Date.now())),
    );

    return {
      providerType: conn.providerType as WhatsAppProviderType,
      status,
      connectedPhone: runtime.connectedPhone ?? conn.connectedPhone ?? null,
      displayName: runtime.displayName ?? conn.displayName ?? null,
      deviceJid: runtime.deviceJid ?? conn.deviceJid ?? null,
      lastConnectedAt: conn.lastConnectedAt
        ? conn.lastConnectedAt.toISOString()
        : null,
      lastDisconnectedAt: conn.lastDisconnectedAt
        ? conn.lastDisconnectedAt.toISOString()
        : null,
      lastError: runtime.lastError ?? conn.lastError ?? null,
      qrCodeDataUrl: status === 'PAIRING' ? (activeQr?.qrCodeDataUrl ?? null) : null,
      qrExpiresAt: status === 'PAIRING' ? qrExpiresAt : null,
      qrExpired,
      hasStoredSession,
    };
  }

  async isWhatsAppConnected(
    connectionId: string = WHATSAPP_DEFAULT_CONNECTION_ID,
  ): Promise<boolean> {
    const status = await this.getSanitizedConnectionStatus(connectionId);
    return status.status === 'CONNECTED';
  }

  async requestPairingQr(
    staffId: string,
    ipAddress?: string,
    userAgent?: string,
    connectionId: string = WHATSAPP_DEFAULT_CONNECTION_ID,
  ): Promise<WhatsAppQrPairingResult> {
    const conn = await this.getOrCreateConnection(connectionId);
    const provider = this.getProviderByType(conn.providerType);

    const result = await provider.requestPairingQr(connectionId);

    await this.securityAudit.logEvent({
      action: 'WHATSAPP_QR_REQUESTED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'WhatsAppConnection',
      targetId: connectionId,
      ipAddress,
      userAgent,
      metadata: {
        providerType: conn.providerType,
        status: result.status,
        hasQr: Boolean(result.qrCodeDataUrl),
      },
    });

    this.logger.log(
      `Admin staff=${staffId} requested WhatsApp pairing QR (status=${result.status})`,
    );

    return result;
  }

  async reconnect(
    staffId: string,
    ipAddress?: string,
    userAgent?: string,
    connectionId: string = WHATSAPP_DEFAULT_CONNECTION_ID,
  ): Promise<WhatsAppConnectionSnapshot> {
    const conn = await this.getOrCreateConnection(connectionId);
    const provider = this.getProviderByType(conn.providerType);

    await provider.reconnect(connectionId);

    await this.securityAudit.logEvent({
      action: 'WHATSAPP_RECONNECT_REQUESTED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'WhatsAppConnection',
      targetId: connectionId,
      ipAddress,
      userAgent,
      metadata: { providerType: conn.providerType },
    });

    return this.getSanitizedConnectionStatus(connectionId);
  }

  async disconnect(
    staffId: string,
    clearSession: boolean = true,
    ipAddress?: string,
    userAgent?: string,
    connectionId: string = WHATSAPP_DEFAULT_CONNECTION_ID,
  ): Promise<WhatsAppConnectionSnapshot> {
    const conn = await this.getOrCreateConnection(connectionId);
    const provider = this.getProviderByType(conn.providerType);

    await provider.disconnect(connectionId, clearSession);

    await this.securityAudit.logEvent({
      action: 'WHATSAPP_DISCONNECTED',
      actorType: 'staff',
      actorId: staffId,
      targetEntity: 'WhatsAppConnection',
      targetId: connectionId,
      ipAddress,
      userAgent,
      metadata: { providerType: conn.providerType, clearSession },
    });

    return this.getSanitizedConnectionStatus(connectionId);
  }
}
