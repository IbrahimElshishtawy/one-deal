import React from 'react';
import { describe, it, expect, vi, beforeEach } from 'vitest';
import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { MemoryRouter } from 'react-router-dom';
import { I18nProvider } from '../core/i18n/I18nContext';
import { apiClient } from '../core/api/client';
import { WhatsAppManagementPage } from '../features/whatsapp/WhatsAppManagementPage';

const mockPermissions = new Set([
  'whatsapp.read',
  'whatsapp.connect',
  'whatsapp.settings.manage',
  'whatsapp.templates.manage',
  'whatsapp.messages.send',
  'whatsapp.campaigns.manage',
]);

vi.mock('../core/auth/AuthContext', () => ({
  useAuth: () => ({
    admin: {
      id: 'staff-1',
      email: 'admin@dealone.eg',
      role: { name: 'super_admin' },
    },
    isAuthenticated: true,
    isLoading: false,
    hasPermission: (p: string) => mockPermissions.has(p),
    hasAnyPermission: (perms: string[]) =>
      perms.some((p) => mockPermissions.has(p)),
  }),
}));

function renderPage() {
  const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return render(
    <QueryClientProvider client={qc}>
      <I18nProvider>
        <MemoryRouter>
          <WhatsAppManagementPage />
        </MemoryRouter>
      </I18nProvider>
    </QueryClientProvider>,
  );
}

describe('Admin WhatsAppManagementPage', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    vi.spyOn(apiClient, 'get').mockImplementation(async (path: string) => {
      if (path === '/admin/whatsapp/overview') {
        return {
          connection: {
            providerType: 'BAILEYS_QR',
            status: 'CONNECTED',
            connectedPhone: '+201012345678',
            displayName: 'Deal One Ops',
            deviceJid: '201012345678@s.whatsapp.net',
            lastConnectedAt: '2026-12-14T10:00:00.000Z',
            lastDisconnectedAt: null,
            lastError: null,
            qrCodeDataUrl: null,
            qrExpiresAt: null,
            qrExpired: false,
            hasStoredSession: true,
          },
          metrics: {
            totalMessages: 42,
            sentCount: 40,
            deliveredCount: 38,
            failedCount: 2,
            queuedCount: 0,
            deliveryRate: 95.2,
          },
          otpStats: {
            last24hTotal: 18,
            last24hSent: 17,
            last24hFailed: 1,
            last24hVerified: 15,
          },
          recentActivity: [
            {
              id: 'msg-1',
              recipientPhone: '+201099887766',
              messageType: 'OTP',
              bodyPreview: '[REDACTED_OTP_MESSAGE]',
              providerType: 'BAILEYS_QR',
              status: 'SENT',
              attempts: 1,
              errorMessage: null,
              queuedAt: '2026-12-14T11:00:00.000Z',
              sentAt: '2026-12-14T11:00:02.000Z',
              deliveredAt: null,
              failedAt: null,
            },
          ],
        };
      }
      if (path === '/admin/whatsapp/connection') {
        return {
          providerType: 'BAILEYS_QR',
          status: 'PAIRING',
          connectedPhone: null,
          displayName: null,
          deviceJid: null,
          lastConnectedAt: null,
          lastDisconnectedAt: null,
          lastError: null,
          qrCodeDataUrl: 'data:image/png;base64,iVBORw0KGgo=',
          qrExpiresAt: new Date(Date.now() + 45_000).toISOString(),
          qrExpired: false,
          hasStoredSession: false,
        };
      }
      if (path === '/admin/whatsapp/otp-settings') {
        return {
          providerType: 'BAILEYS_QR',
          otpEnabled: true,
          otpExpirySeconds: 300,
          otpResendCooldownSeconds: 60,
          otpMaxAttempts: 5,
          otpPhoneRateLimitPer15m: 3,
          otpIpRateLimitPer15m: 10,
          otpAccountRateLimitPer15m: 5,
          fallbackToSms: true,
          isConnected: true,
          updatedAt: '2026-12-14T10:00:00.000Z',
        };
      }
      if (path === '/admin/whatsapp/templates') {
        return {
          items: [
            {
              id: 'tpl-1',
              key: 'welcome_customer',
              name: 'Welcome Customer',
              category: 'TRANSACTIONAL',
              language: 'ar',
              body: 'مرحباً {{name}}',
              variables: ['name'],
              providerTemplateName: null,
              isActive: true,
              updatedAt: '2026-12-14T10:00:00.000Z',
            },
          ],
        };
      }
      return { items: [], meta: { total: 0, page: 1, limit: 20, totalPages: 1 } };
    });
  });

  it('renders overview metrics, redacted OTP activity, and switches to Connect Device QR view', async () => {
    const user = userEvent.setup();
    renderPage();

    await waitFor(() => {
      expect(screen.getByText('+201012345678')).toBeInTheDocument();
    });
    expect(screen.getByText('[REDACTED_OTP_MESSAGE]')).toBeInTheDocument();

    const connectTab = screen.getByRole('button', {
      name: /^ربط الجهاز$|^Connect Device$/i,
    });
    await user.click(connectTab);

    await waitFor(() => {
      expect(
        screen.getByAltText('WhatsApp Pairing QR Code'),
      ).toBeInTheDocument();
    });
  });

  it('allows saving OTP settings via PUT /admin/whatsapp/otp-settings', async () => {
    const user = userEvent.setup();
    const putSpy = vi
      .spyOn(apiClient, 'put')
      .mockResolvedValue({ otpEnabled: true });

    renderPage();

    const otpTab = screen.getByRole('button', { name: /OTP/i });
    await user.click(otpTab);

    const saveBtn = await screen.findByRole('button', {
      name: /حفظ الإعدادات|Save OTP Settings/i,
    });
    await user.click(saveBtn);

    await waitFor(() => {
      expect(putSpy).toHaveBeenCalledWith(
        '/admin/whatsapp/otp-settings',
        expect.objectContaining({
          otpEnabled: true,
          otpExpirySeconds: 300,
          otpMaxAttempts: 5,
        }),
      );
    });
  });

  it('displays error banner instead of false success when QR generation returns lastError', async () => {
    const user = userEvent.setup();
    vi.spyOn(apiClient, 'post').mockResolvedValueOnce({
      status: 'FAILED',
      qrCodeDataUrl: null,
      qrExpiresAt: null,
      lastError: 'Timed out waiting for WhatsApp QR code from upstream gateway.',
    });

    renderPage();

    const connectTab = screen.getByRole('button', {
      name: /^ربط الجهاز$|^Connect Device$/i,
    });
    await user.click(connectTab);

    const qrBtn = await screen.findByRole('button', {
      name: /إنشاء \/ تحديث رمز QR|Generate \/ Refresh QR/i,
    });
    await user.click(qrBtn);

    await waitFor(() => {
      expect(
        screen.getByText(
          'Timed out waiting for WhatsApp QR code from upstream gateway.',
        ),
      ).toBeInTheDocument();
    });
  });
});
