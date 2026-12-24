import { describe, expect, it, vi } from 'vitest';
import { render, screen } from '@testing-library/react';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { MemoryRouter } from 'react-router-dom';
import { TransactionAgreementsPage } from '../features/transactions/TransactionAgreementsPage';
import { TransactionPaymentsPage } from '../features/transactions/TransactionPaymentsPage';
import { DisputeResolutionQueuePage } from '../features/transactions/DisputeResolutionQueuePage';

vi.mock('../core/auth/AuthContext', () => ({
  useAuth: () => ({
    hasPermission: () => true,
    hasAnyPermission: () => true,
  }),
}));

function wrap(ui: React.ReactNode) {
  const qc = new QueryClient({ defaultOptions: { queries: { retry: false } } });
  return render(
    <QueryClientProvider client={qc}>
      <MemoryRouter>{ui}</MemoryRouter>
    </QueryClientProvider>,
  );
}

describe('Admin Transactions Operations Pages (Phase 25)', () => {
  it('renders Agreements Management lookup form and empty state', () => {
    wrap(<TransactionAgreementsPage />);
    expect(screen.getByText('Agreements Management')).toBeInTheDocument();
    expect(screen.getByText('Lookup Agreement')).toBeInTheDocument();
  });

  it('renders Payments Management lookup form and status filter', () => {
    wrap(<TransactionPaymentsPage />);
    expect(screen.getByText('Payments Management')).toBeInTheDocument();
    expect(screen.getByText('Load Payments')).toBeInTheDocument();
  });

  it('renders Dispute Resolution Queue lookup form', () => {
    wrap(<DisputeResolutionQueuePage />);
    expect(screen.getByText('Dispute Resolution Queue')).toBeInTheDocument();
    expect(screen.getByText('Load Disputes')).toBeInTheDocument();
  });
});
