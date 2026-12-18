import {
  Injectable,
  Logger,
  OnModuleDestroy,
  OnModuleInit,
  Optional,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import pino from 'pino';
import { PrismaService } from '../../../core/database/prisma.service';
import {
  WhatsAppProvider,
  WhatsAppQrPairingResult,
  WhatsAppSendMessageInput,
  WhatsAppSendMessageResult,
} from '../interfaces/whatsapp-provider.interface';
import {
  WHATSAPP_DEFAULT_CONNECTION_ID,
  WhatsAppConnectionStatus,
} from '../whatsapp.constants';
import { WhatsAppSessionService } from '../services/whatsapp-session.service';

// Dynamic ESM loader that prevents TypeScript CommonJS emit from rewriting import() to require()
const loadBaileysModule = new Function(
  'return import("@whiskeysockets/baileys")',
) as () => Promise<any>;

const MAX_AUTO_RECONNECT_ATTEMPTS = 5;
const LEASE_RENEWAL_INTERVAL_MS = 20_000;

/**
 * QR-based WhatsApp Web multi-device provider using @whiskeysockets/baileys.
 *
 * Production hardening:
 * - Auto-restores stored encrypted session on process restart (OnModuleInit).
 * - Uses distributed Redis ownership leases so multiple backend replicas never collide.
 * - Handles Baileys 515 restartRequired (post-QR-scan) and transient disconnects with bounded backoff.
 * - Serializes credential writes to prevent Signal ratchet state corruption.
 * - Guards event handlers against stale sockets and cleans up timers/listeners on destroy.
 */
@Injectable()
export class BaileysWhatsAppProvider
  implements WhatsAppProvider, OnModuleInit, OnModuleDestroy
{
  readonly providerType = 'BAILEYS_QR' as const;
  private readonly logger = new Logger(BaileysWhatsAppProvider.name);
  private readonly silentLogger = pino({ level: 'silent' });

  private socket: any = null;
  private status: WhatsAppConnectionStatus = 'DISCONNECTED';
  private connectedPhone: string | null = null;
  private displayName: string | null = null;
  private deviceJid: string | null = null;
  private lastError: string | null = null;
  private connectingPromise: Promise<void> | null = null;
  private leaseTimer: NodeJS.Timeout | null = null;
  private reconnectTimer: NodeJS.Timeout | null = null;
  private reconnectAttempts = 0;
  private isShuttingDown = false;
  private activeConnectionId: string = WHATSAPP_DEFAULT_CONNECTION_ID;

  constructor(
    private readonly prisma: PrismaService,
    private readonly sessionService: WhatsAppSessionService,
    @Optional() private readonly configService?: ConfigService,
  ) {}

  async onModuleInit(): Promise<void> {
    const nodeEnv = this.configService?.get<string>('NODE_ENV', 'development');
    const waWorkerEnabled =
      this.configService?.get<boolean>('ENABLE_WHATSAPP_WORKER', true) ?? true;

    if (nodeEnv === 'test' || !waWorkerEnabled) {
      return;
    }

    try {
      const conn = await this.prisma.whatsAppConnection.findUnique({
        where: { id: WHATSAPP_DEFAULT_CONNECTION_ID },
      });
      if (!conn || conn.providerType !== 'BAILEYS_QR') {
        return;
      }

      const hasSession = await this.sessionService.hasStoredSession(
        WHATSAPP_DEFAULT_CONNECTION_ID,
      );
      if (!hasSession) {
        return;
      }

      const acquired = await this.sessionService.acquireOwnershipLease(
        WHATSAPP_DEFAULT_CONNECTION_ID,
      );
      if (!acquired) {
        this.logger.log(
          'Another replica holds the WhatsApp session lease; skipping local socket auto-restore.',
        );
        return;
      }

      this.logger.log(
        'Restoring encrypted WhatsApp Baileys session after backend startup...',
      );
      this.status = 'RECONNECTING';
      await this.startSocket(WHATSAPP_DEFAULT_CONNECTION_ID);
    } catch (err: any) {
      this.logger.warn(
        `WhatsApp startup auto-restore skipped/failed: ${err?.message || 'unknown'}`,
      );
    }
  }

  async onModuleDestroy(): Promise<void> {
    this.isShuttingDown = true;
    await this.closeSocketOnly();
    await this.sessionService
      .releaseOwnershipLease(this.activeConnectionId)
      .catch(() => undefined);
  }

  async getRuntimeStatus() {
    return {
      status: this.status,
      connectedPhone: this.connectedPhone,
      displayName: this.displayName,
      deviceJid: this.deviceJid,
      lastError: this.lastError,
    };
  }

  async requestPairingQr(
    connectionId: string = WHATSAPP_DEFAULT_CONNECTION_ID,
  ): Promise<WhatsAppQrPairingResult> {
    if (this.status === 'CONNECTED' && this.socket) {
      return {
        status: 'CONNECTED',
        qrCodeDataUrl: null,
        qrExpiresAt: null,
        connectedPhone: this.connectedPhone,
        displayName: this.displayName,
        lastError: null,
      };
    }

    const acquired =
      await this.sessionService.acquireOwnershipLease(connectionId);
    if (!acquired) {
      return {
        status: this.status,
        qrCodeDataUrl: null,
        qrExpiresAt: null,
        connectedPhone: this.connectedPhone,
        displayName: this.displayName,
        lastError:
          'Another backend instance currently owns the WhatsApp session. Retry shortly or route to the session owner.',
      };
    }

    // Clear stale socket before starting a fresh QR pairing session
    await this.closeSocketOnly();
    await this.sessionService.clearActiveQr(connectionId);

    this.activeConnectionId = connectionId;
    this.reconnectAttempts = 0;
    this.status = 'PAIRING';
    this.lastError = null;

    let resolveQr: ((val: WhatsAppQrPairingResult) => void) | null = null;
    const qrPromise = new Promise<WhatsAppQrPairingResult>((resolve) => {
      resolveQr = resolve;
    });

    const timeout = setTimeout(() => {
      if (resolveQr) {
        const fn = resolveQr;
        resolveQr = null;
        fn({
          status: this.status,
          qrCodeDataUrl: null,
          qrExpiresAt: null,
          connectedPhone: this.connectedPhone,
          displayName: this.displayName,
          lastError:
            this.lastError ||
            'Timed out waiting for WhatsApp QR code from upstream gateway.',
        });
      }
    }, 15_000);
    timeout.unref?.();

    try {
      await this.startSocket(connectionId, async (qrRaw) => {
        const stored = await this.sessionService.storeActiveQr(
          connectionId,
          qrRaw,
        );
        if (resolveQr) {
          clearTimeout(timeout);
          const fn = resolveQr;
          resolveQr = null;
          fn({
            status: 'PAIRING',
            qrCodeDataUrl: stored.qrCodeDataUrl,
            qrExpiresAt: stored.expiresAt,
            connectedPhone: null,
            displayName: null,
            lastError: null,
          });
        }
      });

      const result = await qrPromise;
      clearTimeout(timeout);
      return result;
    } catch (err: any) {
      clearTimeout(timeout);
      this.status = 'FAILED';
      this.lastError =
        err?.message || 'Failed to initialize WhatsApp QR session';
      await this.persistConnectionState(connectionId);
      return {
        status: 'FAILED',
        qrCodeDataUrl: null,
        qrExpiresAt: null,
        connectedPhone: null,
        displayName: null,
        lastError: this.lastError,
      };
    }
  }

  async reconnect(
    connectionId: string = WHATSAPP_DEFAULT_CONNECTION_ID,
  ): Promise<{
    status: WhatsAppConnectionStatus;
    connectedPhone: string | null;
    displayName: string | null;
    lastError: string | null;
  }> {
    const hasSession = await this.sessionService.hasStoredSession(connectionId);
    if (!hasSession) {
      this.status = 'DISCONNECTED';
      this.lastError =
        'No saved WhatsApp session found. Request a new QR code to pair a device.';
      await this.persistConnectionState(connectionId);
      return {
        status: this.status,
        connectedPhone: null,
        displayName: null,
        lastError: this.lastError,
      };
    }

    const acquired =
      await this.sessionService.acquireOwnershipLease(connectionId);
    if (!acquired) {
      return {
        status: this.status,
        connectedPhone: this.connectedPhone,
        displayName: this.displayName,
        lastError:
          'Another backend instance holds the WhatsApp session ownership lease.',
      };
    }

    await this.closeSocketOnly();
    this.activeConnectionId = connectionId;
    this.reconnectAttempts = 0;
    this.status = 'RECONNECTING';
    this.lastError = null;
    await this.persistConnectionState(connectionId);

    try {
      await this.startSocket(connectionId);
      return {
        status: this.status,
        connectedPhone: this.connectedPhone,
        displayName: this.displayName,
        lastError: this.lastError,
      };
    } catch (err: any) {
      this.status = 'FAILED';
      this.lastError = err?.message || 'WhatsApp reconnect failed';
      await this.persistConnectionState(connectionId);
      return {
        status: this.status,
        connectedPhone: this.connectedPhone,
        displayName: this.displayName,
        lastError: this.lastError,
      };
    }
  }

  async disconnect(
    connectionId: string = WHATSAPP_DEFAULT_CONNECTION_ID,
    clearSession: boolean = true,
  ): Promise<void> {
    if (this.socket) {
      try {
        if (clearSession && typeof this.socket.logout === 'function') {
          await this.socket.logout();
        }
      } catch {
        // Ignore logout socket errors if already closed
      }
    }

    await this.closeSocketOnly();
    await this.sessionService.releaseOwnershipLease(connectionId);

    if (clearSession) {
      await this.sessionService.clearSession(connectionId);
    } else {
      await this.sessionService.clearActiveQr(connectionId);
    }

    this.status = 'DISCONNECTED';
    this.connectedPhone = null;
    this.displayName = null;
    this.deviceJid = null;
    this.lastError = null;
    this.reconnectAttempts = 0;

    await this.prisma.whatsAppConnection.updateMany({
      where: { id: connectionId },
      data: {
        status: 'DISCONNECTED',
        connectedPhone: null,
        displayName: null,
        deviceJid: null,
        qrExpiresAt: null,
        lastDisconnectedAt: new Date(),
        lastError: null,
      },
    });
  }

  async sendTextMessage(
    input: WhatsAppSendMessageInput,
  ): Promise<WhatsAppSendMessageResult> {
    if (!this.socket || this.status !== 'CONNECTED') {
      return {
        success: false,
        providerType: this.providerType,
        error: 'WhatsApp device is not connected.',
        retryable: true,
      };
    }

    // Verify underlying WebSocket is actually open (readyState === 1) when exposed
    const wsReadyState = this.socket?.ws?.readyState;
    if (typeof wsReadyState === 'number' && wsReadyState !== 1) {
      return {
        success: false,
        providerType: this.providerType,
        error: 'WhatsApp socket is not in OPEN state.',
        retryable: true,
      };
    }

    const digits = input.toPhone.replace(/[^\d]/g, '');
    if (!digits || digits.length < 8 || digits.length > 15) {
      return {
        success: false,
        providerType: this.providerType,
        error: 'Invalid recipient phone number.',
        retryable: false,
      };
    }

    let jid = `${digits}@s.whatsapp.net`;

    // Verify recipient is registered on WhatsApp and resolve canonical JID when supported
    if (typeof this.socket.onWhatsApp === 'function') {
      try {
        const lookup = await this.withTimeout(
          this.socket.onWhatsApp(digits),
          8_000,
          'WhatsApp recipient lookup timed out.',
        );
        const match = Array.isArray(lookup) ? lookup[0] : null;
        if (match && match.exists === false) {
          return {
            success: false,
            providerType: this.providerType,
            error: 'Recipient phone number is not registered on WhatsApp.',
            retryable: false,
          };
        }
        if (match?.jid) {
          jid = match.jid;
        }
      } catch (lookupErr: any) {
        this.logger.warn(
          `Baileys onWhatsApp lookup warning for ${digits.slice(0, 4)}***: ${lookupErr?.message || 'unknown'}`,
        );
      }
    }

    try {
      const sent = await this.withTimeout<any>(
        this.socket.sendMessage(jid, { text: input.body }),
        15_000,
        'WhatsApp sendMessage timed out after 15s.',
      );
      const messageId = sent?.key?.id || `baileys-${Date.now()}`;
      return {
        success: true,
        providerType: this.providerType,
        providerMessageId: messageId,
      };
    } catch (err: any) {
      this.logger.error(
        `Baileys WhatsApp delivery error for ${digits.slice(0, 4)}***: ${err?.message || 'unknown'}`,
      );
      return {
        success: false,
        providerType: this.providerType,
        error: err?.message || 'WhatsApp message send failed',
        retryable: true,
      };
    }
  }

  private async withTimeout<T>(
    promise: Promise<T>,
    timeoutMs: number,
    message: string,
  ): Promise<T> {
    let timer: NodeJS.Timeout | undefined;
    try {
      return await Promise.race([
        promise,
        new Promise<never>((_, reject) => {
          timer = setTimeout(() => reject(new Error(message)), timeoutMs);
          timer.unref?.();
        }),
      ]);
    } finally {
      if (timer) clearTimeout(timer);
    }
  }

  async sendTemplateMessage(
    input: WhatsAppSendMessageInput,
  ): Promise<WhatsAppSendMessageResult> {
    // WhatsApp Web sends rendered template text directly
    return this.sendTextMessage(input);
  }

  private startLeaseHeartbeat(connectionId: string): void {
    this.stopLeaseHeartbeat();
    this.leaseTimer = setInterval(() => {
      this.sessionService
        .renewOwnershipLease(connectionId)
        .then((stillOwner) => {
          if (!stillOwner) {
            this.logger.warn(
              `Lost WhatsApp ownership lease for connection=${connectionId}; closing local socket.`,
            );
            this.status = 'DISCONNECTED';
            void this.closeSocketOnly();
          }
        })
        .catch(() => undefined);
    }, LEASE_RENEWAL_INTERVAL_MS);
    this.leaseTimer.unref?.();
  }

  private stopLeaseHeartbeat(): void {
    if (this.leaseTimer) {
      clearInterval(this.leaseTimer);
      this.leaseTimer = null;
    }
  }

  private clearReconnectTimer(): void {
    if (this.reconnectTimer) {
      clearTimeout(this.reconnectTimer);
      this.reconnectTimer = null;
    }
  }

  private async closeSocketOnly(): Promise<void> {
    this.stopLeaseHeartbeat();
    this.clearReconnectTimer();
    if (this.socket) {
      const sockToClose = this.socket;
      this.socket = null;
      try {
        sockToClose.ev?.removeAllListeners?.('connection.update');
        sockToClose.ev?.removeAllListeners?.('creds.update');
        sockToClose.end?.(undefined);
      } catch {
        // ignore cleanup errors
      }
    }
  }

  private scheduleReconnect(connectionId: string, immediate = false): void {
    if (this.isShuttingDown) return;
    if (this.reconnectAttempts >= MAX_AUTO_RECONNECT_ATTEMPTS) {
      this.status = 'FAILED';
      this.lastError =
        'Exceeded maximum automatic reconnect attempts. Will retry recovery check in 2 minutes or reconnect manually from Admin Dashboard.';
      void this.persistConnectionState(connectionId);

      // Schedule a gentle low-frequency recovery probe (120s) so transient
      // network outages >60s self-heal without spinning in a tight reconnect loop.
      this.clearReconnectTimer();
      this.reconnectTimer = setTimeout(async () => {
        this.reconnectTimer = null;
        if (this.isShuttingDown || this.status === 'CONNECTED') return;
        try {
          const hasSession = await this.sessionService.hasStoredSession(
            connectionId,
          );
          if (!hasSession) return;
          this.reconnectAttempts = 0;
          await this.startSocket(connectionId);
        } catch (err: any) {
          this.logger.warn(
            `WhatsApp cooldown recovery probe failed: ${err?.message || 'unknown'}`,
          );
        }
      }, 120_000);
      this.reconnectTimer.unref?.();
      return;
    }

    this.reconnectAttempts += 1;
    const delayMs = immediate
      ? 500
      : Math.min(30_000, 2000 * Math.pow(2, this.reconnectAttempts - 1));

    this.clearReconnectTimer();
    this.status = 'RECONNECTING';
    void this.persistConnectionState(connectionId);

    this.reconnectTimer = setTimeout(() => {
      this.reconnectTimer = null;
      this.startSocket(connectionId).catch((err) => {
        this.logger.warn(
          `Scheduled WhatsApp reconnect attempt #${this.reconnectAttempts} failed: ${err?.message || 'unknown'}`,
        );
      });
    }, delayMs);
    this.reconnectTimer.unref?.();
  }

  private async startSocket(
    connectionId: string,
    onQr?: (qrRaw: string) => Promise<void>,
  ): Promise<void> {
    if (this.connectingPromise) {
      await this.connectingPromise;
      return;
    }

    this.connectingPromise = (async () => {
      const baileys = await loadBaileysModule();
      const makeWASocket =
        baileys.default?.default || baileys.default || baileys.makeWASocket;
      const {
        initAuthCreds,
        BufferJSON,
        DisconnectReason,
        fetchLatestBaileysVersion,
      } = baileys;

      const { state, saveState } = await this.buildEncryptedAuthState(
        connectionId,
        initAuthCreds,
        BufferJSON,
      );

      let version: [number, number, number] | undefined;
      try {
        const latest = await Promise.race([
          fetchLatestBaileysVersion(),
          new Promise<undefined>((resolve) =>
            setTimeout(() => resolve(undefined), 5_000),
          ),
        ]);
        version = latest?.version;
      } catch {
        // Fallback to Baileys bundled WA Web version if version fetch fails or times out
      }

      const sock = makeWASocket({
        ...(version ? { version } : {}),
        auth: state,
        logger: this.silentLogger,
        printQRInTerminal: false,
        browser: ['Deal One Admin', 'Chrome', '1.0.0'],
        syncFullHistory: false,
        markOnlineOnConnect: false,
      });

      this.socket = sock;
      this.startLeaseHeartbeat(connectionId);

      sock.ev.on('creds.update', async () => {
        if (this.socket !== sock) return;
        try {
          await saveState();
        } catch (err: any) {
          this.logger.error(
            `Failed to persist encrypted WhatsApp credentials: ${err?.message || 'unknown'}`,
          );
        }
      });

      sock.ev.on('connection.update', async (update: any) => {
        // Ignore stale socket events after replacement/cleanup
        if (this.socket !== sock) return;

        const { connection, lastDisconnect, qr } = update || {};

        if (qr) {
          this.status = 'PAIRING';
          if (onQr) {
            await onQr(qr);
          } else {
            await this.sessionService.storeActiveQr(connectionId, qr);
          }
        }

        if (connection === 'open') {
          this.reconnectAttempts = 0;
          this.status = 'CONNECTED';
          this.lastError = null;
          const rawId: string | undefined = sock.user?.id;
          this.deviceJid = rawId || null;
          this.connectedPhone = rawId
            ? `+${rawId.split(':')[0].split('@')[0]}`
            : null;
          this.displayName = sock.user?.name || 'Deal One WhatsApp';
          await this.sessionService.clearActiveQr(connectionId);
          await this.prisma.whatsAppConnection.updateMany({
            where: { id: connectionId },
            data: {
              status: 'CONNECTED',
              connectedPhone: this.connectedPhone,
              displayName: this.displayName,
              deviceJid: this.deviceJid,
              lastConnectedAt: new Date(),
              lastError: null,
              qrExpiresAt: null,
            },
          });
          this.logger.log(
            `WhatsApp device connected (${this.connectedPhone ?? 'unknown'})`,
          );
        }

        if (connection === 'close') {
          const statusCode =
            lastDisconnect?.error?.output?.statusCode ??
            lastDisconnect?.error?.statusCode;
          const loggedOut = statusCode === DisconnectReason?.loggedOut;
          const restartRequired =
            statusCode === DisconnectReason?.restartRequired ||
            statusCode === 515;
          const connectionReplaced =
            statusCode === DisconnectReason?.connectionReplaced ||
            statusCode === 440;

          this.socket = null;

          if (loggedOut) {
            this.stopLeaseHeartbeat();
            this.status = 'DISCONNECTED';
            this.connectedPhone = null;
            this.displayName = null;
            this.deviceJid = null;
            this.lastError = 'Device logged out from WhatsApp.';
            await this.sessionService.clearSession(connectionId);
            await this.sessionService.releaseOwnershipLease(connectionId);
            await this.persistConnectionState(connectionId);
          } else if (connectionReplaced) {
            this.stopLeaseHeartbeat();
            this.status = 'DISCONNECTED';
            this.lastError =
              'WhatsApp session was replaced by another active connection.';
            await this.sessionService.releaseOwnershipLease(connectionId);
            await this.persistConnectionState(connectionId);
          } else if (restartRequired) {
            // Mandatory Baileys handshake restart right after QR scan
            this.logger.log(
              'WhatsApp stream requested restart (515); reconnecting automatically...',
            );
            this.scheduleReconnect(connectionId, true);
          } else if (!this.isShuttingDown) {
            const hasSession =
              await this.sessionService.hasStoredSession(connectionId);
            this.lastError =
              lastDisconnect?.error?.message || 'WhatsApp connection closed.';
            if (hasSession) {
              this.scheduleReconnect(connectionId, false);
            } else {
              this.stopLeaseHeartbeat();
              this.status = 'DISCONNECTED';
              await this.persistConnectionState(connectionId);
            }
          }
        }
      });
    })();

    try {
      await this.connectingPromise;
    } finally {
      this.connectingPromise = null;
    }
  }

  private async buildEncryptedAuthState(
    connectionId: string,
    initAuthCreds: () => any,
    BufferJSON: { replacer: any; reviver: any },
  ) {
    const decrypted =
      await this.sessionService.loadEncryptedSession(connectionId);

    let creds: any;
    const keyStore: Record<string, Record<string, any>> = {};

    if (decrypted) {
      try {
        const parsed = JSON.parse(decrypted, BufferJSON.reviver);
        creds = parsed.creds || initAuthCreds();
        if (parsed.keys && typeof parsed.keys === 'object') {
          Object.assign(keyStore, parsed.keys);
        }
      } catch {
        creds = initAuthCreds();
      }
    } else {
      creds = initAuthCreds();
    }

    // Serialize DB writes so concurrent creds.update / keys.set never overwrite newer ratchet state
    let writeQueue: Promise<void> = Promise.resolve();
    const saveState = () => {
      writeQueue = writeQueue
        .then(async () => {
          const serialized = JSON.stringify(
            { creds, keys: keyStore },
            BufferJSON.replacer,
          );
          await this.sessionService.saveEncryptedSession(
            connectionId,
            serialized,
          );
        })
        .catch((err) => {
          this.logger.error(
            `Serialized WhatsApp session save failed: ${err?.message || 'unknown'}`,
          );
        });
      return writeQueue;
    };

    const state = {
      creds,
      keys: {
        get: async (type: string, ids: string[]) => {
          const data: Record<string, any> = {};
          const bucket = keyStore[type] || {};
          for (const id of ids) {
            if (bucket[id] !== undefined) {
              data[id] = bucket[id];
            }
          }
          return data;
        },
        set: async (data: Record<string, Record<string, any>>) => {
          for (const [category, entries] of Object.entries(data)) {
            if (!keyStore[category]) {
              keyStore[category] = {};
            }
            for (const [id, value] of Object.entries(entries)) {
              if (value === null || value === undefined) {
                delete keyStore[category][id];
              } else {
                keyStore[category][id] = value;
              }
            }
          }
          await saveState();
        },
      },
    };

    return { state, saveState };
  }

  private async persistConnectionState(connectionId: string): Promise<void> {
    await this.prisma.whatsAppConnection.updateMany({
      where: { id: connectionId },
      data: {
        status: this.status,
        connectedPhone: this.connectedPhone,
        displayName: this.displayName,
        deviceJid: this.deviceJid,
        lastError: this.lastError,
        ...(this.status === 'DISCONNECTED'
          ? { lastDisconnectedAt: new Date() }
          : {}),
      },
    });
  }
}
