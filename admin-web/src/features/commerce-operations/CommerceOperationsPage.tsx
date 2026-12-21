import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { apiClient } from '../../core/api/client';
import { PermissionGate } from '../../core/auth/PermissionGate';

interface CommerceOverview {
  totalTransactions: number;
  activeTransactions: number;
  completedTransactions: number;
  cancelledTransactions: number;
  onHoldTransactions: number;
  disputedTransactions: number;
  pendingBookings: number;
  pendingPurchaseRequests: number;
  conversionRate: number;
  generatedAt: string;
}

interface CommerceTransactionItem {
  id: string;
  transactionType: string;
  buyerUserId: string | null;
  sellerAccountId: string;
  listingId: string | null;
  currentStatus: string;
  previousStatus: string | null;
  isOnHold: boolean;
  isDisputed: boolean;
  holdReason: string | null;
  assignedAdminId: string | null;
  createdAt: string;
  updatedAt: string;
}

interface AuditEntry {
  id: string;
  actorType: string;
  actorId: string | null;
  action: string;
  oldStatus: string | null;
  newStatus: string | null;
  requestId: string | null;
  diffPayload: Record<string, unknown> | null;
  createdAt: string;
}

export function CommerceOperationsPage() {
  const queryClient = useQueryClient();
  const [q, setQ] = useState('');
  const [transactionType, setTransactionType] = useState('');
  const [status, setStatus] = useState('');
  const [page, setPage] = useState(1);
  const [selectedTxId, setSelectedTxId] = useState<string | null>(null);
  const [actionType, setActionType] = useState<
    'HOLD' | 'RELEASE_HOLD' | 'MARK_DISPUTED' | 'RESOLVE_DISPUTE' | 'ADD_NOTE'
  >('ADD_NOTE');
  const [actionReason, setActionReason] = useState('');

  const overviewQuery = useQuery({
    queryKey: ['admin-commerce-overview'],
    queryFn: () => apiClient.get<CommerceOverview>('/admin/commerce/overview'),
  });

  const listQuery = useQuery({
    queryKey: ['admin-commerce-transactions', q, transactionType, status, page],
    queryFn: () => {
      const params = new URLSearchParams();
      params.set('page', String(page));
      params.set('limit', '20');
      if (q.trim()) params.set('q', q.trim());
      if (transactionType) params.set('transactionType', transactionType);
      if (status) params.set('status', status);
      return apiClient.get<{
        data: CommerceTransactionItem[];
        meta: { page: number; limit: number; total: number; totalPages: number };
      }>(`/admin/commerce/transactions?${params.toString()}`);
    },
  });

  const detailQuery = useQuery({
    queryKey: ['admin-commerce-tx-detail', selectedTxId],
    enabled: Boolean(selectedTxId),
    queryFn: () =>
      apiClient.get<{
        transaction: CommerceTransactionItem;
        auditTrail: AuditEntry[];
      }>(`/admin/commerce/transactions/${selectedTxId}`),
  });

  const actionMutation = useMutation({
    mutationFn: () =>
      apiClient.post(`/admin/commerce/transactions/${selectedTxId}/actions`, {
        action: actionType,
        reason: actionReason.trim(),
      }),
    onSuccess: () => {
      setActionReason('');
      queryClient.invalidateQueries({ queryKey: ['admin-commerce-overview'] });
      queryClient.invalidateQueries({
        queryKey: ['admin-commerce-transactions'],
      });
      queryClient.invalidateQueries({
        queryKey: ['admin-commerce-tx-detail', selectedTxId],
      });
    },
  });

  const overview = overviewQuery.data;
  const rows = listQuery.data?.data ?? [];
  const meta = listQuery.data?.meta;

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold text-slate-900 dark:text-white">
            Commerce Operations Control Center
          </h1>
          <p className="text-sm text-slate-500 dark:text-slate-400">
            Unified Transaction Explorer, Live Overview, and Immutable Audit Trail
          </p>
        </div>
      </div>

      {/* Live Overview KPIs */}
      <div className="grid grid-cols-2 gap-4 md:grid-cols-4">
        {[
          { label: 'Total Transactions', value: overview?.totalTransactions ?? 0 },
          { label: 'Active', value: overview?.activeTransactions ?? 0 },
          { label: 'Completed', value: overview?.completedTransactions ?? 0 },
          {
            label: 'Conversion Rate',
            value: `${overview?.conversionRate ?? 0}%`,
          },
          { label: 'Pending Bookings', value: overview?.pendingBookings ?? 0 },
          {
            label: 'Pending Offers/Requests',
            value: overview?.pendingPurchaseRequests ?? 0,
          },
          { label: 'On Hold', value: overview?.onHoldTransactions ?? 0 },
          { label: 'Disputed', value: overview?.disputedTransactions ?? 0 },
        ].map((kpi) => (
          <div
            key={kpi.label}
            className="rounded-xl border border-slate-200 bg-white p-4 shadow-sm dark:border-slate-800 dark:bg-slate-900"
          >
            <div className="text-xs font-medium text-slate-500 dark:text-slate-400">
              {kpi.label}
            </div>
            <div className="mt-1 text-2xl font-bold text-slate-900 dark:text-white">
              {kpi.value}
            </div>
          </div>
        ))}
      </div>

      {/* Filters */}
      <div className="flex flex-wrap gap-3 rounded-xl border border-slate-200 bg-white p-4 dark:border-slate-800 dark:bg-slate-900">
        <input
          type="text"
          value={q}
          onChange={(e) => {
            setQ(e.target.value);
            setPage(1);
          }}
          placeholder="Search by Transaction UUID, Buyer, Seller, or Listing UUID..."
          className="min-w-[260px] flex-1 rounded-lg border border-slate-300 px-3 py-2 text-sm dark:border-slate-700 dark:bg-slate-800"
        />
        <select
          value={transactionType}
          onChange={(e) => {
            setTransactionType(e.target.value);
            setPage(1);
          }}
          className="rounded-lg border border-slate-300 px-3 py-2 text-sm dark:border-slate-700 dark:bg-slate-800"
        >
          <option value="">All Types</option>
          <option value="ORDER">Order</option>
          <option value="BOOKING">Booking</option>
          <option value="PURCHASE_REQUEST">Purchase Request</option>
          <option value="REAL_ESTATE_WORKFLOW">RE Workflow</option>
          <option value="SELLER_DEAL">Seller Deal</option>
        </select>
        <select
          value={status}
          onChange={(e) => {
            setStatus(e.target.value);
            setPage(1);
          }}
          className="rounded-lg border border-slate-300 px-3 py-2 text-sm dark:border-slate-700 dark:bg-slate-800"
        >
          <option value="">All Statuses</option>
          <option value="PENDING">Pending</option>
          <option value="CONFIRMED">Confirmed</option>
          <option value="COMPLETED">Completed</option>
          <option value="CANCELLED">Cancelled</option>
          <option value="REJECTED">Rejected</option>
        </select>
      </div>

      {/* Transaction Explorer Table */}
      <div className="overflow-x-auto rounded-xl border border-slate-200 bg-white dark:border-slate-800 dark:bg-slate-900">
        <table className="min-w-full divide-y divide-slate-200 text-sm dark:divide-slate-800">
          <thead className="bg-slate-50 dark:bg-slate-800/50">
            <tr>
              <th className="px-4 py-3 text-left font-semibold">Transaction ID</th>
              <th className="px-4 py-3 text-left font-semibold">Type</th>
              <th className="px-4 py-3 text-left font-semibold">Status</th>
              <th className="px-4 py-3 text-left font-semibold">Flags</th>
              <th className="px-4 py-3 text-left font-semibold">Last Activity</th>
              <th className="px-4 py-3 text-right font-semibold">Actions</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-slate-200 dark:divide-slate-800">
            {rows.length === 0 ? (
              <tr>
                <td
                  colSpan={6}
                  className="px-4 py-8 text-center text-slate-500"
                >
                  {listQuery.isLoading
                    ? 'Loading commerce transactions...'
                    : 'No commerce transactions match the current filters.'}
                </td>
              </tr>
            ) : (
              rows.map((tx) => (
                <tr key={tx.id} className="hover:bg-slate-50 dark:hover:bg-slate-800/40">
                  <td className="px-4 py-3 font-mono text-xs">{tx.id}</td>
                  <td className="px-4 py-3 font-medium">{tx.transactionType}</td>
                  <td className="px-4 py-3">
                    <span className="rounded-full bg-amber-100 px-2.5 py-0.5 text-xs font-semibold text-amber-800 dark:bg-amber-900/40 dark:text-amber-300">
                      {tx.currentStatus}
                    </span>
                  </td>
                  <td className="px-4 py-3 space-x-1">
                    {tx.isOnHold && (
                      <span className="rounded bg-red-100 px-2 py-0.5 text-xs font-semibold text-red-700">
                        HOLD
                      </span>
                    )}
                    {tx.isDisputed && (
                      <span className="rounded bg-purple-100 px-2 py-0.5 text-xs font-semibold text-purple-700">
                        DISPUTED
                      </span>
                    )}
                  </td>
                  <td className="px-4 py-3 text-xs text-slate-500">
                    {new Date(tx.updatedAt).toLocaleString()}
                  </td>
                  <td className="px-4 py-3 text-right">
                    <button
                      type="button"
                      onClick={() => setSelectedTxId(tx.id)}
                      className="rounded-lg bg-slate-900 px-3 py-1.5 text-xs font-semibold text-white hover:bg-slate-700 dark:bg-amber-500 dark:text-slate-950"
                    >
                      Inspect
                    </button>
                  </td>
                </tr>
              ))
            )}
          </tbody>
        </table>
        {meta && meta.totalPages > 1 && (
          <div className="flex items-center justify-between border-t border-slate-200 px-4 py-3 text-xs dark:border-slate-800">
            <span>
              Page {meta.page} of {meta.totalPages} ({meta.total} total)
            </span>
            <div className="space-x-2">
              <button
                type="button"
                disabled={page <= 1}
                onClick={() => setPage((p) => Math.max(1, p - 1))}
                className="rounded border px-2.5 py-1 disabled:opacity-40"
              >
                Previous
              </button>
              <button
                type="button"
                disabled={page >= meta.totalPages}
                onClick={() => setPage((p) => p + 1)}
                className="rounded border px-2.5 py-1 disabled:opacity-40"
              >
                Next
              </button>
            </div>
          </div>
        )}
      </div>

      {/* Transaction Detail & Governance Modal */}
      {selectedTxId && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/60 p-4">
          <div className="max-h-[85vh] w-full max-w-2xl overflow-y-auto rounded-2xl bg-white p-6 shadow-xl dark:bg-slate-900">
            <div className="flex items-center justify-between border-b pb-3 dark:border-slate-800">
              <h2 className="text-lg font-bold">Transaction Details</h2>
              <button
                type="button"
                onClick={() => setSelectedTxId(null)}
                className="rounded-lg px-2 py-1 text-sm text-slate-500 hover:bg-slate-100"
              >
                Close
              </button>
            </div>

            {detailQuery.isLoading ? (
              <p className="py-8 text-center text-sm text-slate-500">
                Loading transaction details...
              </p>
            ) : detailQuery.data ? (
              <div className="mt-4 space-y-5">
                <div className="grid grid-cols-2 gap-3 text-xs">
                  <div>
                    <span className="text-slate-500">UUID:</span>{' '}
                    <span className="font-mono">{detailQuery.data.transaction.id}</span>
                  </div>
                  <div>
                    <span className="text-slate-500">Status:</span>{' '}
                    <strong>{detailQuery.data.transaction.currentStatus}</strong>
                  </div>
                  <div>
                    <span className="text-slate-500">Buyer ID:</span>{' '}
                    <span className="font-mono">
                      {detailQuery.data.transaction.buyerUserId ?? '—'}
                    </span>
                  </div>
                  <div>
                    <span className="text-slate-500">Seller Account:</span>{' '}
                    <span className="font-mono">
                      {detailQuery.data.transaction.sellerAccountId}
                    </span>
                  </div>
                </div>

                {/* RBAC-Gated Admin Action with Mandatory Reason */}
                <PermissionGate permission="orders.hold">
                  <div className="rounded-xl border border-slate-200 p-4 dark:border-slate-800">
                    <h3 className="text-sm font-semibold">
                      Administrative Action (Audited)
                    </h3>
                    <div className="mt-3 flex flex-col gap-2">
                      <select
                        value={actionType}
                        onChange={(e) =>
                          setActionType(e.target.value as typeof actionType)
                        }
                        className="rounded-lg border px-3 py-2 text-sm dark:border-slate-700 dark:bg-slate-800"
                      >
                        <option value="ADD_NOTE">Add Internal Note</option>
                        <option value="HOLD">Place Transaction on Hold</option>
                        <option value="RELEASE_HOLD">Release Hold</option>
                        <option value="MARK_DISPUTED">Mark Disputed</option>
                        <option value="RESOLVE_DISPUTE">Resolve Dispute</option>
                      </select>
                      <textarea
                        rows={2}
                        value={actionReason}
                        onChange={(e) => setActionReason(e.target.value)}
                        placeholder="Mandatory operational reason (min 5 characters)..."
                        className="rounded-lg border px-3 py-2 text-sm dark:border-slate-700 dark:bg-slate-800"
                      />
                      <button
                        type="button"
                        disabled={
                          actionReason.trim().length < 5 ||
                          actionMutation.isPending
                        }
                        onClick={() => actionMutation.mutate()}
                        className="self-end rounded-lg bg-amber-500 px-4 py-2 text-xs font-bold text-slate-950 disabled:opacity-40"
                      >
                        {actionMutation.isPending
                          ? 'Recording...'
                          : 'Execute Audited Action'}
                      </button>
                    </div>
                  </div>
                </PermissionGate>

                {/* Immutable Audit Trail */}
                <div>
                  <h3 className="text-sm font-semibold">Immutable Audit Trail</h3>
                  <div className="mt-2 space-y-2">
                    {detailQuery.data.auditTrail.length === 0 ? (
                      <p className="text-xs text-slate-500">
                        No audit events recorded yet.
                      </p>
                    ) : (
                      detailQuery.data.auditTrail.map((ev) => (
                        <div
                          key={ev.id}
                          className="rounded-lg border border-slate-200 p-3 text-xs dark:border-slate-800"
                        >
                          <div className="flex justify-between font-semibold">
                            <span>{ev.action}</span>
                            <span className="text-slate-400">
                              {new Date(ev.createdAt).toLocaleString()}
                            </span>
                          </div>
                          <div className="mt-1 text-slate-500">
                            Actor: {ev.actorType} ({ev.actorId ?? 'system'})
                            {ev.requestId ? ` • Req: ${ev.requestId}` : ''}
                          </div>
                        </div>
                      ))
                    )}
                  </div>
                </div>
              </div>
            ) : null}
          </div>
        </div>
      )}
    </div>
  );
}
