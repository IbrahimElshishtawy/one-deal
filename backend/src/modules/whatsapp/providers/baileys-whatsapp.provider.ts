import { Injectable, Logger, OnModuleDestroy } from '@nestjs/common';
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

/**
 * QR-based WhatsApp Web multi-device provider using @whiskeysockets/baileys.
 *
 * SECURITY & RELIABILITY NOTICE:
 * - Uses unofficial WhatsApp Web protocol; sessions are stored AES-256-GCM encrypted in PostgreSQL.
 * - Never logs credentials, keys, QR secrets, or OTP values.
 * - Replaceable with MetaCloudWhatsAppProvider via WhatsAppProvider interface.
 */
@Injectable()
export class BaileysWhatsAppProvider
  implements WhatsAppProvider, OnModuleDestroy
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

  constructor(
    private readonly prisma: PrismaService,
    private readonly sessionService: WhatsAppSessionService,
  ) {}

  async onModuleDestroy(): Promise<void> {
    await this.closeSocketOnly();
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

    // Clear stale socket before starting a fresh QR pairing session
    await this.closeSocketOnly();
    await this.sessionService.clearActiveQr(connectionId);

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
      this.lastError = err?.message || 'Failed to initialize WhatsApp QR session';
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

    await this.closeSocketOnly();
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

    const digits = input.toPhone.replace(/[^\d]/g, '');
    if (!digits) {
      return {
        success: false,
        providerType: this.providerType,
        error: 'Invalid recipient phone number.',
        retryable: false,
      };
    }

    const jid = `${digits}@s.whatsapp.net`;

    try {
      const sent = await this.socket.sendMessage(jid, { text: input.body });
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

  async sendTemplateMessage(
    input: WhatsAppSendMessageInput,
  ): Promise<WhatsAppSendMessageResult> {
    // WhatsApp Web sends rendered template text directly
    return this.sendTextMessage(input);
  }

  private async closeSocketOnly(): Promise<void> {
    if (this.socket) {
      try {
        this.socket.ev?.removeAllListeners?.('connection.update');
        this.socket.ev?.removeAllListeners?.('creds.update');
        this.socket.end?.(undefined);
      } catch {
        // ignore cleanup errors
      }
      this.socket = null;
    }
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
        const latest = await fetchLatestBaileysVersion();
        version = latest?.version;
      } catch {
        // Fallback to Baileys bundled WA Web version if version fetch fails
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

      sock.ev.on('creds.update', async () => {
        try {
          await saveState();
        } catch (err: any) {
          this.logger.error(
            `Failed to persist encrypted WhatsApp credentials: ${err?.message || 'unknown'}`,
          );
        }
      });

      sock.ev.on('connection.update', async (update: any) => {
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

          if (loggedOut) {
            this.status = 'DISCONNECTED';
            this.connectedPhone = null;
            this.displayName = null;
            this.deviceJid = null;
            this.lastError = 'Device logged out from WhatsApp.';
            await this.sessionService.clearSession(connectionId);
            await this.persistConnectionState(connectionId);
          } else {
            this.status = 'DISCONNECTED';
            this.lastError =
              lastDisconnect?.error?.message || 'WhatsApp connection closed.';
            await this.persistConnectionState(connectionId);
          }
          this.socket = null;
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
    const decrypted = await this.sessionService.loadEncryptedSession(
      connectionId,
    );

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

    const saveState = async () => {
      const serialized = JSON.stringify(
        { creds, keys: keyStore },
        BufferJSON.replacer,
      );
      await this.sessionService.saveEncryptedSession(connectionId, serialized);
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
