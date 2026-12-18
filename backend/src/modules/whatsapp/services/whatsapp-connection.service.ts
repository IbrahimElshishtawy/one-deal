import { Inject, Injectable, Logger, Optional, forwardRef } from '@nestjs/common';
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
  WhatsAppControlCommand,
  WhatsAppQueueProcessor,
} from '../processors/whatsapp-queue.processor';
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
    @Optional()
    @Inject(forwardRef(() => WhatsAppQueueProcessor))
    private readonly queueProcessor?: WhatsAppQueueProcessor,
  ) {}

  private shouldDelegateToRemoteWorker(providerType: string): boolean {
    if (providerType !== 'BAILEYS_QR') return false;
    const localWorkerEnabled =
      this.configService.get<boolean>('ENABLE_WHATSAPP_WORKER', true) ?? true;
    return !localWorkerEnabled && Boolean(this.queueProcessor);
  }

  /**
   * Executed locally on the single dedicated WhatsApp Session Worker when a control command arrives via BullMQ.
   */
  async executeLocalControlCommand(command: WhatsAppControlCommand) {
    const conn = await this.getOrCreateConnection(command.connectionId);
    const provider = this.getProviderByType(conn.providerType);

    if (command.action === 'qr') {
      return provider.requestPairingQr(command.connectionId);
    }
    if (command.action === 'reconnect') {
      return provider.reconnect(command.connectionId);
    }
    await provider.disconnect(command.connectionId, command.clearSession ?? true);
    return { disconnected: true };
  }

  async getHealthSummary() {
    const conn = await this.getOrCreateConnection();
    const status = await this.getSanitizedConnectionStatus();
    const activeLeaseOwner = await this.sessionService.getActiveLeaseOwner();
    return {
      workerEnabled:
        this.configService.get<boolean>('ENABLE_WHATSAPP_WORKER', true) ?? true,
      provider: conn.providerType,
      status: status.status,
      leaseOwnerActive: Boolean(activeLeaseOwner),
      hasStoredSession: status.hasStoredSession,
    };
  }

  async getDiagnostics(connectionId: string = WHATSAPP_DEFAULT_CONNECTION_ID) {
    const conn = await this.getOrCreateConnection(connectionId);
    const status = await this.getSanitizedConnectionStatus(connectionId);
    let redisAvailable = true;
    let leaseOwnerActive = false;
    try {
      const owner = await this.sessionService.getActiveLeaseOwner(connectionId);
      leaseOwnerActive = Boolean(owner);
    } catch {
      redisAvailable = false;
    }

    const queueHealth =
      typeof this.queueProcessor?.getQueueHealth === 'function'
        ? await this.queueProcessor.getQueueHealth()
        : {
            mode: 'inline' as const,
            waiting: 0,
            active: 0,
            delayed: 0,
            failed: 0,
            completed: 0,
            workerActive: false,
          };

    let recentProviderErrors: Array<{
      id: string;
      messageType: string;
      errorMessage: string | null;
      attempts: number;
      createdAt: Date;
    }> = [];
    if (
      typeof (this.prisma as any).whatsAppMessageLog?.findMany === 'function'
    ) {
      recentProviderErrors = await (
        this.prisma as any
      ).whatsAppMessageLog.findMany({
        where: { status: 'FAILED' },
        orderBy: { createdAt: 'desc' },
        take: 5,
        select: {
          id: true,
          messageType: true,
          errorMessage: true,
          attempts: true,
          createdAt: true,
        },
      });
    }

    const rootCauseHint = !redisAvailable
      ? 'redis_unavailable'
      : status.status !== 'CONNECTED'
        ? 'whatsapp_connection'
        : queueHealth.failed > 0 || (queueHealth.waiting > 10 && !queueHealth.workerActive)
          ? 'queue_processing'
          : 'healthy';

    return {
      providerType: conn.providerType,
      status: status.status,
      workerEnabled:
        this.configService.get<boolean>('ENABLE_WHATSAPP_WORKER', true) ?? true,
      redisAvailable,
      leaseOwnerActive,
      hasStoredSession: status.hasStoredSession,
      qrActive: Boolean(status.qrCodeDataUrl && !status.qrExpired),
      qrExpired: status.qrExpired,
      lastConnectedAt: status.lastConnectedAt,
      lastDisconnectedAt: status.lastDisconnectedAt,
      lastError: status.lastError
        ? String(status.lastError).slice(0, 300)
        : null,
      queue: queueHealth,
      recentProviderErrors: recentProviderErrors.map((e) => ({
        id: e.id,
        messageType: e.messageType,
        errorMessage: e.errorMessage ? String(e.errorMessage).slice(0, 200) : null,
        attempts: e.attempts,
        createdAt: e.createdAt,
      })),
      rootCauseHint,
      checkedAt: new Date().toISOString(),
    };
  }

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

    let result: WhatsAppQrPairingResult;
    if (this.shouldDelegateToRemoteWorker(conn.providerType)) {
      const remote =
        await this.queueProcessor!.dispatchControlCommand<WhatsAppQrPairingResult>(
          { action: 'qr', connectionId },
        );
      result = remote ?? {
        status: 'FAILED',
        qrCodeDataUrl: null,
        qrExpiresAt: null,
        connectedPhone: null,
        displayName: null,
        lastError:
          'Dedicated WhatsApp Session Worker is unreachable via Redis Queue.',
      };
    } else {
      result = await provider.requestPairingQr(connectionId);
    }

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

    if (this.shouldDelegateToRemoteWorker(conn.providerType)) {
      await this.queueProcessor!.dispatchControlCommand({
        action: 'reconnect',
        connectionId,
      });
    } else {
      await provider.reconnect(connectionId);
    }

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

    if (this.shouldDelegateToRemoteWorker(conn.providerType)) {
      await this.queueProcessor!.dispatchControlCommand({
        action: 'disconnect',
        connectionId,
        clearSession,
      });
    } else {
      await provider.disconnect(connectionId, clearSession);
    }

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
