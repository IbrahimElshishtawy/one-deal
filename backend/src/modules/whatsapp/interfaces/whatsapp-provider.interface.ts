import {
  WhatsAppConnectionStatus,
  WhatsAppProviderType,
} from '../whatsapp.constants';

export interface WhatsAppQrPairingResult {
  status: WhatsAppConnectionStatus;
  qrCodeDataUrl: string | null;
  qrExpiresAt: string | null;
  connectedPhone: string | null;
  displayName: string | null;
  lastError: string | null;
}

export interface WhatsAppConnectionSnapshot {
  providerType: WhatsAppProviderType;
  status: WhatsAppConnectionStatus;
  connectedPhone: string | null;
  displayName: string | null;
  deviceJid: string | null;
  lastConnectedAt: string | null;
  lastDisconnectedAt: string | null;
  lastError: string | null;
  qrCodeDataUrl: string | null;
  qrExpiresAt: string | null;
  qrExpired: boolean;
  hasStoredSession: boolean;
}

export interface WhatsAppSendMessageInput {
  toPhone: string;
  body: string;
  templateName?: string;
  templateLanguage?: string;
  templateVariables?: string[];
  isOtp?: boolean;
  otpCode?: string;
}

export interface WhatsAppSendMessageResult {
  success: boolean;
  providerType: WhatsAppProviderType;
  providerMessageId?: string;
  error?: string;
  retryable?: boolean;
}

export interface WhatsAppProvider {
  readonly providerType: WhatsAppProviderType;

  getRuntimeStatus(): Promise<{
    status: WhatsAppConnectionStatus;
    connectedPhone: string | null;
    displayName: string | null;
    deviceJid: string | null;
    lastError: string | null;
  }>;

  requestPairingQr(connectionId: string): Promise<WhatsAppQrPairingResult>;

  reconnect(connectionId: string): Promise<{
    status: WhatsAppConnectionStatus;
    connectedPhone: string | null;
    displayName: string | null;
    lastError: string | null;
  }>;

  disconnect(connectionId: string, clearSession?: boolean): Promise<void>;

  sendTextMessage(
    input: WhatsAppSendMessageInput,
  ): Promise<WhatsAppSendMessageResult>;

  sendTemplateMessage(
    input: WhatsAppSendMessageInput,
  ): Promise<WhatsAppSendMessageResult>;
}
