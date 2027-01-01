import { describe, expect, it, vi, beforeEach } from 'vitest';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { MemoryRouter } from 'react-router-dom';
import { ReelsManagementPage } from '../features/reels/ReelsManagementPage';
import { apiClient } from '../core/api/client';

vi.mock('../core/api/client', () => ({
  apiClient: {
    get: vi.fn(),
    post: vi.fn(),
  },
}));

vi.mock('../core/i18n/I18nContext', () => ({
  useI18n: () => ({
    locale: 'en',
    t: { common: { loading: 'Loading...', retry: 'Retry', noData: 'No data' } },
  }),
}));

vi.mock('../components/ToastContext', () => ({
  useToast: () => ({ notify: vi.fn() }),
}));

vi.mock('../core/auth/AuthContext', () => ({
  useAuth: () => ({
    isAuthenticated: true,
    isLoading: false,
    hasPermission: () => true,
    hasAnyPermission: () => true,
    user: { id: 'staff-1', permissions: ['reels.read', 'reels.moderate'] },
  }),
}));

function renderPage() {
  const qc = new QueryClient({
    defaultOptions: { queries: { retry: false } },
  });
  return render(
    <QueryClientProvider client={qc}>
      <MemoryRouter>
        <ReelsManagementPage />
      </MemoryRouter>
    </QueryClientProvider>,
  );
}

describe('Admin ReelsManagementPage', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    (apiClient.get as any).mockImplementation((path: string) => {
      if (path === '/admin/reels/analytics/summary') {
        return Promise.resolve({
          totalReels: 12,
          publishedReels: 7,
          pendingReviewReels: 3,
          rejectedReels: 2,
          engagement: {
            views: 450,
            likes: 60,
            comments: 15,
            saves: 10,
            shares: 4,
          },
        });
      }
      return Promise.resolve({
        items: [
          {
            id: 'reel-1',
            title: 'BMW X5 Video Tour',
            sectionSlug: 'cars',
            moderationStatus: 'PENDING_REVIEW',
            publicationStatus: 'UNPUBLISHED',
            processingStatus: 'READY',
            createdAt: '2027-01-01T10:00:00.000Z',
            viewsCount: 120,
            likesCount: 25,
            commentsCount: 5,
            savesCount: 3,
            sharesCount: 1,
            account: { id: 'acc-1', displayName: 'Apex Motors' },
          },
        ],
        total: 1,
        page: 1,
        limit: 20,
      });
    });
    (apiClient.post as any).mockResolvedValue({ ok: true });
  });

  it('renders KPI summary and moderation queue item', async () => {
    renderPage();
    expect(await screen.findByText('BMW X5 Video Tour')).toBeTruthy();
    expect(await screen.findByText('450')).toBeTruthy();
    expect(screen.getByText('Apex Motors')).toBeTruthy();
  });

  it('calls approve endpoint after confirmation modal', async () => {
    renderPage();
    await screen.findByText('BMW X5 Video Tour');
    fireEvent.click(screen.getByRole('button', { name: /موافقة|Approve/i }));
    fireEvent.click(screen.getByRole('button', { name: /تأكيد|Confirm/i }));

    await waitFor(() => {
      expect(apiClient.post).toHaveBeenCalledWith(
        '/admin/reels/reel-1/moderate',
        { action: 'APPROVE', reason: undefined },
      );
    });
  });
});
