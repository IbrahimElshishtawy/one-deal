export type WhatsAppProviderType = 'BAILEYS_QR' | 'META_CLOUD';

export type WhatsAppConnectionStatus =
  | 'DISCONNECTED'
  | 'PAIRING'
  | 'CONNECTED'
  | 'RECONNECTING'
  | 'FAILED';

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

export interface WhatsAppMessageLogItem {
  id: string;
  recipientPhone: string;
  messageType: 'OTP' | 'DIRECT' | 'CAMPAIGN';
  bodyPreview: string;
  providerType: WhatsAppProviderType;
  status: 'QUEUED' | 'PROCESSING' | 'SENT' | 'DELIVERED' | 'READ' | 'FAILED';
  attempts: number;
  errorMessage: string | null;
  queuedAt: string;
  sentAt: string | null;
  deliveredAt: string | null;
  failedAt: string | null;
}

export interface WhatsAppOverviewResponse {
  connection: WhatsAppConnectionSnapshot;
  metrics: {
    totalMessages: number;
    sentCount: number;
    deliveredCount: number;
    failedCount: number;
    queuedCount: number;
    deliveryRate: number;
  };
  otpStats: {
    last24hTotal: number;
    last24hSent: number;
    last24hFailed: number;
    last24hVerified: number;
  };
  recentActivity: WhatsAppMessageLogItem[];
}

export interface WhatsAppOtpSettings {
  providerType: WhatsAppProviderType;
  otpEnabled: boolean;
  otpExpirySeconds: number;
  otpResendCooldownSeconds: number;
  otpMaxAttempts: number;
  otpPhoneRateLimitPer15m: number;
  otpIpRateLimitPer15m: number;
  otpAccountRateLimitPer15m: number;
  fallbackToSms: boolean;
  isConnected: boolean;
  updatedAt: string;
}

export interface WhatsAppTemplateItem {
  id: string;
  key: string;
  name: string;
  category: 'OTP' | 'TRANSACTIONAL' | 'MARKETING' | 'SUPPORT';
  language: string;
  body: string;
  variables: string[];
  providerTemplateName: string | null;
  isActive: boolean;
  updatedAt: string;
}

export interface WhatsAppCustomerItem {
  id: string;
  fullName: string;
  phone: string;
  email: string | null;
  isPhoneVerified: boolean;
  sellerStatus: string;
}

export interface WhatsAppCampaignItem {
  id: string;
  name: string;
  status: string;
  renderedPreview: string;
  totalRecipients: number;
  sentCount: number;
  deliveredCount: number;
  failedCount: number;
  createdAt: string;
  startedAt: string | null;
  completedAt: string | null;
  template?: { id: string; name: string; key: string } | null;
}

export interface WhatsAppCampaignPreview {
  estimatedRecipients: number;
  renderedPreview: string;
  sampleRecipients: Array<{ id: string; fullName: string; phone: string }>;
}
