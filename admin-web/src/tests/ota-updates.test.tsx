import React from 'react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { MemoryRouter } from 'react-router-dom';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import { I18nProvider } from '../core/i18n/I18nContext';
import { ThemeProvider } from '../core/theme/ThemeContext';
import { OtaUpdatesPage } from '../features/ota-updates/OtaUpdatesPage';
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
            <OtaUpdatesPage />
          </MemoryRouter>
        </I18nProvider>
      </ThemeProvider>
    </QueryClientProvider>,
  );
}

describe('Admin OtaUpdatesPage', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    mockPermissions = ['settings.read', 'settings.update'];
    vi.spyOn(apiClient, 'get').mockImplementation(async (path: string) => {
      if (path === '/admin/ota/overview') {
        return {
          androidRelease: {
            id: 'rel-1',
            platform: 'ANDROID',
            version: '1.0.0',
            buildNumber: 1,
            shorebirdReleaseId: 'sb-1',
            shorebirdAppId: 'app-1',
            channel: 'production',
            gitCommitSha: 'abcdef1234567',
            status: 'PUBLISHED',
            createdAt: '2026-12-01T00:00:00Z',
            deployedAt: '2026-12-01T00:00:00Z',
          },
          iosRelease: null,
          activePatchAndroid: {
            id: 'patch-1',
            patchNumber: 2,
          },
          activePatchIos: null,
          totalPublishedPatches: 2,
          failedDeployments: 0,
          rolledBackPatches: 0,
          lastDeploymentDate: '2026-12-01T01:00:00Z',
          telemetry: {
            totalEvents: 10,
            patchAppliedEvents: 8,
            downloadFailedEvents: 0,
            estimatedActiveDevices: null,
            note: 'Client telemetry',
          },
        };
      }
      if (path === '/admin/ota/releases') {
        return [
          {
            id: 'rel-1',
            platform: 'ANDROID',
            version: '1.0.0',
            buildNumber: 1,
            shorebirdReleaseId: 'sb-1',
            shorebirdAppId: 'app-1',
            channel: 'production',
            gitCommitSha: 'abcdef1234567',
            status: 'PUBLISHED',
            createdAt: '2026-12-01T00:00:00Z',
            deployedAt: '2026-12-01T00:00:00Z',
            _count: { patches: 1 },
          },
        ];
      }
      if (path === '/admin/ota/patches') {
        return [
          {
            id: 'patch-1',
            releaseId: 'rel-1',
            patchNumber: 2,
            platform: 'ANDROID',
            track: 'STABLE',
            environment: 'production',
            description: 'Fix checkout RTL',
            releaseNotes: null,
            sourceBranch: 'main',
            gitCommitSha: 'abcdef1234567',
            rolloutPercentage: 100,
            deploymentStatus: 'PUBLISHED',
            rollbackStatus: null,
            cicdRunId: 'run-1',
            cicdWorkflowUrl: null,
            deploymentLogs: 'Published patch #2',
            rollbackLogs: null,
            errorMessage: null,
            publishedAt: '2026-12-01T01:00:00Z',
            rolledBackAt: null,
            createdAt: '2026-12-01T01:00:00Z',
          },
        ];
      }
      return {};
    });
  });

  it('renders overview, patches table, and rollback confirmation modal', async () => {
    const user = userEvent.setup();
    renderPage();

    await waitFor(() => {
      expect(screen.getByText('Android Production')).toBeInTheDocument();
      expect(screen.getByText('#2')).toBeInTheDocument();
    });

    await user.click(screen.getByRole('button', { name: /patches & rollback/i }));
    await waitFor(() => {
      expect(screen.getByText('Fix checkout RTL')).toBeInTheDocument();
    });

    await user.click(screen.getByRole('button', { name: /^rollback$/i }));
    expect(
      screen.getByText('Confirm Shorebird Patch Rollback'),
    ).toBeInTheDocument();
  });

  it('hides Deploy Patch and Rollback actions when user lacks settings.update', async () => {
    mockPermissions = ['settings.read'];
    const user = userEvent.setup();
    renderPage();

    await waitFor(() => {
      expect(screen.getByText('Android Production')).toBeInTheDocument();
    });

    expect(
      screen.queryByRole('button', { name: /register release/i }),
    ).not.toBeInTheDocument();

    await user.click(screen.getByRole('button', { name: /patches & rollback/i }));
    await waitFor(() => {
      expect(screen.getByText('Fix checkout RTL')).toBeInTheDocument();
    });
    expect(
      screen.queryByRole('button', { name: /^rollback$/i }),
    ).not.toBeInTheDocument();
  });
});
