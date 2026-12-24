import { Link } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import { apiClient } from '../../core/api/client';
import { PermissionGate } from '../../core/auth/PermissionGate';

export function TransactionControlCenterPage() {
  const overviewQuery = useQuery({
    queryKey: ['admin-commerce-overview'],
    queryFn: () =>
      apiClient.get<{
        totalTransactions: number;
        activeTransactions: number;
        completedTransactions: number;
        disputedTransactions: number;
      }>('/admin/commerce/overview'),
  });

  const stats = overviewQuery.data;

  return (
    <div className="space-y-6 p-6">
      <div>
        <h1 className="text-2xl font-bold">Unified Transaction Control Center</h1>
        <p className="text-sm text-slate-500">
          Central operational control for workflows, statuses, policies, payments, agreements, and disputes.
        </p>
      </div>

      <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <div className="rounded-xl border bg-white p-4 shadow-sm">
          <p className="text-xs text-slate-500">Total Transactions</p>
          <p className="mt-1 text-2xl font-bold">{stats?.totalTransactions ?? '—'}</p>
        </div>
        <div className="rounded-xl border bg-white p-4 shadow-sm">
          <p className="text-xs text-slate-500">Active Transactions</p>
          <p className="mt-1 text-2xl font-bold text-indigo-600">{stats?.activeTransactions ?? '—'}</p>
        </div>
        <div className="rounded-xl border bg-white p-4 shadow-sm">
          <p className="text-xs text-slate-500">Completed</p>
          <p className="mt-1 text-2xl font-bold text-emerald-600">{stats?.completedTransactions ?? '—'}</p>
        </div>
        <div className="rounded-xl border bg-white p-4 shadow-sm">
          <p className="text-xs text-slate-500">Open Disputes</p>
          <p className="mt-1 text-2xl font-bold text-rose-600">{stats?.disputedTransactions ?? '—'}</p>
        </div>
      </div>

      <div className="grid gap-4 md:grid-cols-3">
        <PermissionGate permission="transactions.workflow.read">
          <Link
            to="/transactions/workflows"
            className="block rounded-xl border bg-white p-5 shadow-sm transition hover:border-indigo-400"
          >
            <h2 className="font-semibold">Domain Workflow Management</h2>
            <p className="mt-1 text-xs text-slate-500">
              Configure versioned steps, transitions, preview impact, and publish workflows for all 6 domains.
            </p>
          </Link>
        </PermissionGate>

        <PermissionGate permission="transactions.workflow.read">
          <Link
            to="/transactions/statuses"
            className="block rounded-xl border bg-white p-5 shadow-sm transition hover:border-indigo-400"
          >
            <h2 className="font-semibold">Transaction Status Management</h2>
            <p className="mt-1 text-xs text-slate-500">
              Manage AR/EN status labels, terminal flags, and domain availability.
            </p>
          </Link>
        </PermissionGate>

        <PermissionGate permission="transactions.read">
          <Link
            to="/transactions/agreements"
            className="block rounded-xl border bg-white p-5 shadow-sm transition hover:border-indigo-400"
          >
            <h2 className="font-semibold">Agreements Management</h2>
            <p className="mt-1 text-xs text-slate-500">
              Inspect live agreement versions, payment/delivery terms, and buyer/seller acceptance status.
            </p>
          </Link>
        </PermissionGate>

        <PermissionGate permission="transactions.read">
          <Link
            to="/transactions/payments"
            className="block rounded-xl border bg-white p-5 shadow-sm transition hover:border-indigo-400"
          >
            <h2 className="font-semibold">Payments Management</h2>
            <p className="mt-1 text-xs text-slate-500">
              Review payment intents, provider statuses, idempotency keys, and safe failure reasons.
            </p>
          </Link>
        </PermissionGate>

        <PermissionGate permission="transactions.read">
          <Link
            to="/transactions/disputes"
            className="block rounded-xl border bg-white p-5 shadow-sm transition hover:border-indigo-400"
          >
            <h2 className="font-semibold">Dispute Resolution Queue</h2>
            <p className="mt-1 text-xs text-slate-500">
              Review open disputes, assign staff investigators, and issue binding resolutions.
            </p>
          </Link>
        </PermissionGate>

        <PermissionGate permission="orders.read">
          <Link
            to="/commerce-operations"
            className="block rounded-xl border bg-white p-5 shadow-sm transition hover:border-indigo-400"
          >
            <h2 className="font-semibold">Live Transactions & Disputes</h2>
            <p className="mt-1 text-xs text-slate-500">
              Inspect live transaction timelines, audit trails, holds, and dispute resolution.
            </p>
          </Link>
        </PermissionGate>
      </div>
    </div>
  );
}
