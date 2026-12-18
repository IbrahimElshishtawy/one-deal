import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import {
  WhatsAppProvider,
  WhatsAppQrPairingResult,
  WhatsAppSendMessageInput,
  WhatsAppSendMessageResult,
} from '../interfaces/whatsapp-provider.interface';
import { WhatsAppConnectionStatus } from '../whatsapp.constants';

/**
 * Official Meta WhatsApp Business Cloud API provider.
 * Drop-in replacement for BaileysWhatsAppProvider via WhatsAppProvider interface.
 */
@Injectable()
export class MetaCloudWhatsAppProvider implements WhatsAppProvider {
  readonly providerType = 'META_CLOUD' as const;
  private readonly logger = new Logger(MetaCloudWhatsAppProvider.name);

  constructor(private readonly configService: ConfigService) {}

  private get phoneNumberId(): string {
    return this.configService.get<string>('WHATSAPP_PHONE_NUMBER_ID') || '';
  }

  private get accessToken(): string {
    return this.configService.get<string>('WHATSAPP_ACCESS_TOKEN') || '';
  }

  private get apiVersion(): string {
    return this.configService.get<string>('WHATSAPP_API_VERSION') || 'v21.0';
  }

  private get defaultOtpTemplate(): string {
    return (
      this.configService.get<string>('WHATSAPP_TEMPLATE_NAME') || 'auth_otp'
    );
  }

  private get defaultOtpLanguage(): string {
    return (
      this.configService.get<string>('WHATSAPP_TEMPLATE_LANG') || 'en_US'
    );
  }

  isConfigured(): boolean {
    return Boolean(
      this.phoneNumberId &&
        this.accessToken &&
        !this.phoneNumberId.includes('placeholder') &&
        !this.accessToken.includes('placeholder'),
    );
  }

  async getRuntimeStatus(): Promise<{
    status: WhatsAppConnectionStatus;
    connectedPhone: string | null;
    displayName: string | null;
    deviceJid: string | null;
    lastError: string | null;
  }> {
    if (!this.isConfigured()) {
      return {
        status: 'DISCONNECTED',
        connectedPhone: null,
        displayName: 'Meta WhatsApp Cloud API',
        deviceJid: null,
        lastError:
          'Meta Cloud API credentials (WHATSAPP_PHONE_NUMBER_ID / WHATSAPP_ACCESS_TOKEN) are not configured.',
      };
    }

    return {
      status: 'CONNECTED',
      connectedPhone: this.phoneNumberId,
      displayName: 'Meta WhatsApp Cloud API',
      deviceJid: `meta:${this.phoneNumberId}`,
      lastError: null,
    };
  }

  async requestPairingQr(): Promise<WhatsAppQrPairingResult> {
    const runtime = await this.getRuntimeStatus();
    return {
      status: runtime.status,
      qrCodeDataUrl: null,
      qrExpiresAt: null,
      connectedPhone: runtime.connectedPhone,
      displayName: runtime.displayName,
      lastError:
        runtime.status === 'CONNECTED'
          ? null
          : 'QR pairing is not used by Meta Cloud API. Configure Meta Cloud API environment credentials.',
    };
  }

  async reconnect(): Promise<{
    status: WhatsAppConnectionStatus;
    connectedPhone: string | null;
    displayName: string | null;
    lastError: string | null;
  }> {
    const runtime = await this.getRuntimeStatus();
    return {
      status: runtime.status,
      connectedPhone: runtime.connectedPhone,
      displayName: runtime.displayName,
      lastError: runtime.lastError,
    };
  }

  async disconnect(): Promise<void> {
    // Cloud API is stateless via Graph API bearer token
  }

  async sendTextMessage(
    input: WhatsAppSendMessageInput,
  ): Promise<WhatsAppSendMessageResult> {
    if (!this.isConfigured()) {
      return {
        success: false,
        providerType: this.providerType,
        error: 'Meta WhatsApp Cloud API credentials are not configured.',
        retryable: false,
      };
    }

    const recipient = input.toPhone.replace(/^\+/, '');
    const endpoint = `https://graph.facebook.com/${this.apiVersion}/${this.phoneNumberId}/messages`;

    const payload = {
      messaging_product: 'whatsapp',
      recipient_type: 'individual',
      to: recipient,
      type: 'text',
      text: {
        preview_url: false,
        body: input.body,
      },
    };

    return this.executeGraphRequest(endpoint, payload);
  }

  async sendTemplateMessage(
    input: WhatsAppSendMessageInput,
  ): Promise<WhatsAppSendMessageResult> {
    if (!this.isConfigured()) {
      return {
        success: false,
        providerType: this.providerType,
        error: 'Meta WhatsApp Cloud API credentials are not configured.',
        retryable: false,
      };
    }

    const recipient = input.toPhone.replace(/^\+/, '');
    const endpoint = `https://graph.facebook.com/${this.apiVersion}/${this.phoneNumberId}/messages`;

    const templateName =
      input.templateName ||
      (input.isOtp ? this.defaultOtpTemplate : 'general_notification');
    const languageCode =
      input.templateLanguage ||
      (input.isOtp ? this.defaultOtpLanguage : 'ar');

    const params =
      input.isOtp && input.otpCode
        ? [{ type: 'text', text: input.otpCode }]
        : (input.templateVariables || []).map((text) => ({
            type: 'text',
            text,
          }));

    const components: Array<Record<string, unknown>> = [];
    if (params.length > 0) {
      components.push({ type: 'body', parameters: params });
    }

    const includeCopyBtn =
      this.configService.get<boolean>('WHATSAPP_INCLUDE_COPY_BUTTON', true) ??
      true;
    if (input.isOtp && input.otpCode && includeCopyBtn) {
      components.push({
        type: 'button',
        sub_type: 'url',
        index: '0',
        parameters: [{ type: 'text', text: input.otpCode }],
      });
    }

    const payload = {
      messaging_product: 'whatsapp',
      recipient_type: 'individual',
      to: recipient,
      type: 'template',
      template: {
        name: templateName,
        language: { code: languageCode },
        ...(components.length > 0 ? { components } : {}),
      },
    };

    return this.executeGraphRequest(endpoint, payload);
  }

  private async executeGraphRequest(
    endpoint: string,
    payload: Record<string, unknown>,
  ): Promise<WhatsAppSendMessageResult> {
    try {
      const response = await fetch(endpoint, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${this.accessToken}`,
          'Content-Type': 'application/json',
        },
        signal: AbortSignal.timeout(10_000),
        body: JSON.stringify(payload),
      });

      const data = (await response.json()) as {
        messages?: Array<{ id?: string }>;
        error?: { message?: string; code?: number };
      };

      if (!response.ok || !data?.messages?.[0]?.id) {
        const errMsg =
          data?.error?.message || `Meta Cloud API HTTP ${response.status}`;
        this.logger.error(`Meta Cloud API send failed: ${errMsg}`);
        return {
          success: false,
          providerType: this.providerType,
          error: errMsg,
          retryable: response.status >= 500 || response.status === 429,
        };
      }

      return {
        success: true,
        providerType: this.providerType,
        providerMessageId: data.messages[0].id,
      };
    } catch (err: any) {
      this.logger.error(
        `Meta Cloud API network error: ${err?.message || 'unknown'}`,
      );
      return {
        success: false,
        providerType: this.providerType,
        error: err?.message || 'Network error calling Meta Cloud API',
        retryable: true,
      };
    }
  }
}
