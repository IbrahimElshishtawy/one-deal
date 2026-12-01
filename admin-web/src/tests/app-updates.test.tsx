import React from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { MemoryRouter } from 'react-router-dom';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { I18nProvider } from '../core/i18n/I18nContext';
import { ThemeProvider } from '../core/theme/ThemeContext';
import { AppUpdatesPage } from '../features/app-updates/AppUpdatesPage';
import { apiClient } from '../core/api/client';

let mockPermissions: string[] = ['settings.read', 'settings.update'];

vi.mock('../core/auth/AuthContext', () => ({
  useAuth: () => ({
    admin: {
      id: 'admin-1',
      email: 'admin@dealone.eg',
      fullName: 'Admin User',
      role: 'super_admin',
      permissions: mockPermissions,
    },
    isAuthenticated: true,
    isLoading: false,
    login: vi.fn(),
    logout: vi.fn(),
    refreshProfile: vi.fn(),
    hasPermission: (perm: string) => mockPermissions.includes(perm),
  }),
}));

function renderPage() {
  const qc = new QueryClient({
    defaultOptions: { queries: { retry: false } },
  });
  return render(
    <QueryClientProvider client={qc}>
      <ThemeProvider>
        <I18nProvider>
          <MemoryRouter>
            <AppUpdatesPage />
          </MemoryRouter>
        </I18nProvider>
      </ThemeProvider>
    </QueryClientProvider>,
  );
}

const mockPolicies = {
  android: {
    platform: 'android',
    latestVersion: '1.2.0',
    minimumRequiredVersion: '1.0.0',
    latestBuildNumber: 12,
    minimumRequiredBuildNumber: 1,
    forceUpdate: false,
    updateEnabled: true,
    updateTitle: 'Update Available',
    updateMessage: 'Please update Deal One.',
    androidStoreUrl:
      'https://play.google.com/store/apps/details?id=com.example.market_space',
    iosStoreUrl: '',
    releaseNotes: '- Faster search',
    maintenanceMode: false,
    maintenanceMessage: 'Maintenance',
    updatedAt: '2026-12-01T00:00:00.000Z',
  },
  ios: {
    platform: 'ios',
    latestVersion: '1.1.0',
    minimumRequiredVersion: '1.0.0',
    latestBuildNumber: 10,
    minimumRequiredBuildNumber: 1,
    forceUpdate: false,
    updateEnabled: true,
    updateTitle: 'Update Available',
    updateMessage: 'Please update Deal One.',
    androidStoreUrl: '',
    iosStoreUrl: 'https://apps.apple.com/app/id123456',
    releaseNotes: '- Stability fixes',
    maintenanceMode: false,
    maintenanceMessage: 'Maintenance',
    updatedAt: '2026-12-01T00:00:00.000Z',
  },
};

describe('Admin AppUpdatesPage', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    mockPermissions = ['settings.read', 'settings.update'];
    vi.spyOn(apiClient, 'get').mockResolvedValue(mockPolicies);
  });

  it('renders Android and iOS policies and allows previewing the dialog', async () => {
    const user = userEvent.setup();
    renderPage();

    await waitFor(() => {
      expect(screen.getByText('Android (Google Play)')).toBeInTheDocument();
      expect(screen.getByText('iOS (App Store)')).toBeInTheDocument();
    });

    expect(
      screen.getByRole('button', { name: /save & publish/i }),
    ).toBeInTheDocument();

    await user.click(screen.getByRole('button', { name: /preview dialog/i }));
    expect(screen.getByText('Mobile Update Prompt Preview')).toBeInTheDocument();
  });

  it('hides Save & Publish when admin lacks settings.update permission', async () => {
    mockPermissions = ['settings.read'];
    renderPage();

    await waitFor(() => {
      expect(screen.getByText('Android (Google Play)')).toBeInTheDocument();
    });

    expect(
      screen.queryByRole('button', { name: /save & publish/i }),
    ).not.toBeInTheDocument();
  });
});
