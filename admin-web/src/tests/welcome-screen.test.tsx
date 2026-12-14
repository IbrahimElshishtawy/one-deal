import React from 'react';
import { describe, it, expect, vi, beforeEach } from 'vitest';
import { render, screen, waitFor, fireEvent } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { I18nProvider } from '../core/i18n/I18nContext';
import { ToastProvider } from '../components/ToastContext';
import { WelcomeScreenPage } from '../features/welcome-screen/WelcomeScreenPage';
import {
  welcomeScreenApi,
  type WelcomeAdminScreenResponse,
} from '../features/welcome-screen/welcomeScreenApi';

const mockHasPermission = vi.fn();

vi.mock('../core/auth/AuthContext', () => ({
  useAuth: () => ({
    admin: {
      id: 'staff-1',
      email: 'admin@dealone.eg',
      fullName: 'Super Admin',
      role: 'super_admin',
      permissions: [
        'mobile_config.read',
        'mobile_config.update',
        'mobile_config.publish',
      ],
    },
    isAuthenticated: true,
    isLoading: false,
    hasPermission: (p: string) => mockHasPermission(p),
    hasAnyPermission: (ps: string[]) => ps.some((p) => mockHasPermission(p)),
    logout: vi.fn(),
  }),
}));

const sampleResponse: WelcomeAdminScreenResponse = {
  screen: {
    id: 'scr-1',
    slug: 'default',
    tenantId: null,
    nameAr: 'الشاشة الترحيبية',
    nameEn: 'Welcome Screen',
    activeVersionId: 'ver-1',
  },
  draft: {
    id: 'ver-2',
    version: 2,
    status: 'DRAFT',
    etag: 'etag-draft',
    changeNote: 'Draft v2',
    updatedAt: '2026-12-14T12:00:00Z',
  },
  published: {
    id: 'ver-1',
    version: 1,
    etag: 'etag-v1',
    publishedAt: '2026-12-14T10:00:00Z',
    changeNote: 'Initial',
    componentCount: 2,
  },
  hasUnpublishedChanges: true,
  components: [
    {
      id: 'comp-1',
      stableKey: 'welcome-header',
      type: 'HEADER',
      sortOrder: 0,
      isEnabled: true,
      isVisible: true,
      titleAr: 'ديل ون',
      titleEn: 'Deal One Header',
      subtitleAr: null,
      subtitleEn: null,
      bodyAr: null,
      bodyEn: null,
      ctaLabelAr: 'تخطي',
      ctaLabelEn: 'Skip',
      navigationTarget: '/',
      navigationType: 'route',
      styleConfig: {},
      contentConfig: {},
      startsAt: null,
      endsAt: null,
      revision: 1,
      media: [],
      updatedAt: '2026-12-14T12:00:00Z',
    },
    {
      id: 'comp-2',
      stableKey: 'welcome-hero',
      type: 'HERO_BANNER',
      sortOrder: 1,
      isEnabled: true,
      isVisible: true,
      titleAr: 'أهلاً بك',
      titleEn: 'Welcome Hero Banner',
      subtitleAr: null,
      subtitleEn: 'Best deals in Egypt',
      bodyAr: null,
      bodyEn: null,
      ctaLabelAr: 'ابدأ',
      ctaLabelEn: 'Get Started',
      navigationTarget: '/sign-up',
      navigationType: 'route',
      styleConfig: {},
      contentConfig: {},
      startsAt: null,
      endsAt: null,
      revision: 1,
      media: [],
      updatedAt: '2026-12-14T12:00:00Z',
    },
  ],
};

function renderPage() {
  const qc = new QueryClient({
    defaultOptions: { queries: { retry: false } },
  });
  return render(
    <QueryClientProvider client={qc}>
      <I18nProvider>
        <ToastProvider>
          <WelcomeScreenPage />
        </ToastProvider>
      </I18nProvider>
    </QueryClientProvider>,
  );
}

describe('WelcomeScreenPage', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    mockHasPermission.mockReturnValue(true);
  });

  it('loads and renders welcome components and publication status', async () => {
    vi.spyOn(welcomeScreenApi, 'getAdminScreen').mockResolvedValue(
      sampleResponse,
    );

    renderPage();

    await waitFor(() => {
      expect(screen.getByText('Draft v2')).toBeInTheDocument();
    });
    expect(screen.getByText('welcome-header')).toBeInTheDocument();
    expect(screen.getByText('welcome-hero')).toBeInTheDocument();
  });

  it('triggers reorder API when Move down is clicked', async () => {
    vi.spyOn(welcomeScreenApi, 'getAdminScreen').mockResolvedValue(
      sampleResponse,
    );
    const reorderSpy = vi
      .spyOn(welcomeScreenApi, 'reorderComponents')
      .mockResolvedValue(sampleResponse.components);

    renderPage();
    await waitFor(() => {
      expect(screen.getByText('welcome-header')).toBeInTheDocument();
    });

    const moveDownButtons = screen.getAllByLabelText('Move down');
    fireEvent.click(moveDownButtons[0]);

    await waitFor(() => {
      expect(reorderSpy).toHaveBeenCalledWith(['comp-2', 'comp-1']);
    });
  });

  it('toggles component enabled state via updateComponent', async () => {
    vi.spyOn(welcomeScreenApi, 'getAdminScreen').mockResolvedValue(
      sampleResponse,
    );
    const updateSpy = vi
      .spyOn(welcomeScreenApi, 'updateComponent')
      .mockResolvedValue({ ...sampleResponse.components[0], isEnabled: false });

    renderPage();
    await waitFor(() => {
      expect(screen.getByText('welcome-header')).toBeInTheDocument();
    });

    const disableButtons = screen.getAllByLabelText('Disable component');
    fireEvent.click(disableButtons[0]);

    await waitFor(() => {
      expect(updateSpy).toHaveBeenCalledWith('comp-1', {
        isEnabled: false,
        expectedRevision: 1,
      });
    });
  });

  it('publishes draft when Publish Now is confirmed', async () => {
    vi.spyOn(welcomeScreenApi, 'getAdminScreen').mockResolvedValue(
      sampleResponse,
    );
    const publishSpy = vi.spyOn(welcomeScreenApi, 'publish').mockResolvedValue({
      screenId: 'scr-1',
      versionId: 'ver-2',
      version: 2,
      status: 'PUBLISHED',
      etag: 'etag-v2',
      publishedAt: '2026-12-14T13:00:00Z',
    });

    renderPage();
    await waitFor(() => {
      expect(screen.getByText('Publish Changes')).toBeInTheDocument();
    });

    fireEvent.click(screen.getByText('Publish Changes'));
    fireEvent.click(screen.getByText('Publish Now'));

    await waitFor(() => {
      expect(publishSpy).toHaveBeenCalledTimes(1);
    });
  });

  it('hides write and publish controls for read-only administrators', async () => {
    mockHasPermission.mockImplementation(
      (p: string) => p === 'mobile_config.read',
    );
    vi.spyOn(welcomeScreenApi, 'getAdminScreen').mockResolvedValue(
      sampleResponse,
    );

    renderPage();
    await waitFor(() => {
      expect(screen.getByText('Draft v2')).toBeInTheDocument();
    });

    expect(screen.queryByText('Add Component')).not.toBeInTheDocument();
    expect(screen.queryByText('Publish Changes')).not.toBeInTheDocument();
    expect(screen.queryByLabelText('Delete component')).not.toBeInTheDocument();
  });

  it('renders error state when API fails', async () => {
    vi.spyOn(welcomeScreenApi, 'getAdminScreen').mockRejectedValue(
      new Error('Backend unavailable'),
    );

    renderPage();
    await waitFor(() => {
      expect(screen.getByText('Backend unavailable')).toBeInTheDocument();
    });
  });
});
