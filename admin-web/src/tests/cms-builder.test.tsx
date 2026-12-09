import React from 'react';
import { describe, it, expect, vi, beforeEach } from 'vitest';
import { render, screen, waitFor, fireEvent } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { I18nProvider } from '../core/i18n/I18nContext';
import { ToastProvider } from '../components/ToastContext';
import { HomeScreenBuilderPage } from '../features/cms-builder/HomeScreenBuilderPage';
import { AuthSecuritySettingsPage } from '../features/cms-builder/AuthSecuritySettingsPage';
import { NativeBrandingPage } from '../features/cms-builder/NativeBrandingPage';
import { apiClient } from '../core/api/client';

vi.mock('../core/auth/AuthContext', () => ({
  useAuth: () => ({
    admin: { id: 'admin-1', email: 'admin@dealone.eg', fullName: 'Super Admin' },
    hasPermission: () => true,
    hasAnyPermission: () => true,
    isAuthenticated: true,
    isLoading: false,
  }),
}));

function renderWithProviders(ui: React.ReactElement) {
  const qc = new QueryClient({
    defaultOptions: { queries: { retry: false } },
  });
  return render(
    <QueryClientProvider client={qc}>
      <I18nProvider>
        <ToastProvider>{ui}</ToastProvider>
      </I18nProvider>
    </QueryClientProvider>,
  );
}

describe('Admin CMS & Home Builder Overhaul', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
  });

  it('renders 3-pane HomeScreenBuilderPage with widgets, preview, and publish controls', async () => {
    vi.spyOn(apiClient, 'get').mockImplementation(async (path: string) => {
      if (path === '/admin/home-builder/definitions') {
        return [
          {
            key: 'quick_shortcuts',
            nameAr: 'اختصارات',
            nameEn: 'Quick Shortcuts',
            descriptionAr: 'وصف',
            descriptionEn: 'Configurable shortcuts',
            category: 'navigation',
            supportedLayouts: ['horizontal', 'grid'],
            defaultSettings: {},
            isSystem: false,
            allowMultiple: false,
          },
          {
            key: 'featured_listings',
            nameAr: 'مميزة',
            nameEn: 'Featured Listings',
            descriptionAr: 'وصف',
            descriptionEn: 'Highlighted ads',
            category: 'listings',
            supportedLayouts: ['horizontal', 'grid'],
            defaultSettings: {},
            isSystem: false,
            allowMultiple: false,
          },
        ] as any;
      }
      if (path === '/admin/home-builder/draft') {
        return {
          id: 'draft-1',
          version: 2,
          status: 'DRAFT',
          etag: 'abc',
          changeNote: null,
          publishedAt: null,
          widgets: [
            {
              id: 'w1',
              widgetKey: 'quick_shortcuts',
              titleAr: 'اختصارات سريعة',
              titleEn: 'Quick Shortcuts',
              subtitleAr: null,
              subtitleEn: null,
              sortOrder: 0,
              isEnabled: true,
              layout: 'horizontal',
              itemLimit: 8,
              audience: 'all',
              settings: {},
              startsAt: null,
              endsAt: null,
            },
          ],
        } as any;
      }
      return [] as any;
    });

    renderWithProviders(<HomeScreenBuilderPage />);

    await waitFor(() => {
      expect(screen.getByText('Home Screen Builder')).toBeInTheDocument();
      expect(screen.getByText('Available Widgets')).toBeInTheDocument();
      expect(screen.getByText('Widget Configuration Panel')).toBeInTheDocument();
      expect(screen.getByText('Publish v2')).toBeInTheDocument();
    });

    fireEvent.click(screen.getByText('Preview Layout'));
    expect(screen.getByText('Home Screen Layout Preview')).toBeInTheDocument();
  });

  it('loads and saves AuthSecuritySettingsPage via /admin/auth-policy', async () => {
    const policy = {
      registrationEnabled: true,
      phoneOtpLoginEnabled: true,
      passwordLoginEnabled: true,
      emailVerificationRequired: false,
      phoneVerificationRequired: true,
      socialLoginGoogleEnabled: false,
      socialLoginAppleEnabled: false,
      passwordMinLength: 8,
      passwordRequireUppercase: true,
      passwordRequireLowercase: true,
      passwordRequireNumber: true,
      passwordRequireSymbol: false,
      accessTokenTtlMinutes: 15,
      refreshTokenTtlDays: 30,
      maxActiveSessionsPerUser: 5,
      maxFailedLoginAttempts: 5,
      lockoutDurationMinutes: 15,
      authMaintenanceMode: false,
      authMaintenanceMessageAr: 'صيانة',
      authMaintenanceMessageEn: 'Maintenance',
      securityNotificationsEnabled: true,
      discloseBlockReasonToUser: true,
      defaultSuspensionReasonAr: 'معلق',
      defaultSuspensionReasonEn: 'Suspended',
      supportContactEmail: 'support@dealone.eg',
      supportContactPhone: '+201000000000',
      supportContactUrl: 'https://dealone.eg/support',
    };

    vi.spyOn(apiClient, 'get').mockResolvedValue(policy as any);
    const putSpy = vi.spyOn(apiClient, 'put').mockResolvedValue(policy as any);

    renderWithProviders(<AuthSecuritySettingsPage />);

    await waitFor(() => {
      expect(screen.getByText('Authentication & Security Policy')).toBeInTheDocument();
    });

    fireEvent.click(screen.getByText('Save & Enforce Policy'));

    await waitFor(() => {
      expect(putSpy).toHaveBeenCalledWith('/admin/auth-policy', expect.objectContaining({
        registrationEnabled: true,
        passwordMinLength: 8,
      }));
    });
  });

  it('NativeBrandingPage clearly states native splash requires a new mobile build', () => {
    renderWithProviders(<NativeBrandingPage />);
    expect(
      screen.getByText(/Native Platform Limitation/i),
    ).toBeInTheDocument();
    expect(
      screen.getByText(/cannot be remotely replaced over the air/i),
    ).toBeInTheDocument();
  });
});
