import { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { apiClient } from '../../core/api/client';

interface PaymentIntentRecord {
  id: string;
  transactionId: string;
  provider: string;
  paymentMode: string;
  status: string;
  amount: string | number;
  currency: string;
  idempotencyKey?: string;
  failureReason?: string | null;
  createdAt?: string;
}

export function TransactionPaymentsPage() {
  const [transactionId, setTransactionId] = useState('');
  const [activeTxId, setActiveTxId] = useState('');
  const [statusFilter, setStatusFilter] = useState('ALL');

  const paymentsQuery = useQuery({
    queryKey: ['admin-transaction-payments', activeTxId],
    enabled: activeTxId.trim().length > 0,
    queryFn: () =>
      apiClient.get<PaymentIntentRecord[]>(`/transactions/${activeTxId.trim()}/payments`),
  });

  const rows = (paymentsQuery.data ?? []).filter(
    (p) => statusFilter === 'ALL' || p.status === statusFilter,
  );

  return (
    <div className="space-y-6 p-6">
      <div>
        <h1 className="text-2xl font-bold">Payments Management</h1>
        <p className="text-sm text-slate-500">
          Inspect live payment intents, provider status, idempotency keys, and safe failure diagnostics.
        </p>
      </div>

      <form
        className="flex flex-wrap gap-3 rounded-xl border bg-white p-4 shadow-sm"
        onSubmit={(e) => {
          e.preventDefault();
          setActiveTxId(transactionId.trim());
        }}
      >
        <input
          type="text"
          value={transactionId}
          onChange={(e) => setTransactionId(e.target.value)}
          placeholder="Enter Transaction ID (UUID)..."
          className="min-w-[260px] flex-1 rounded-lg border px-3 py-2 text-sm"
        />
        <select
          value={statusFilter}
          onChange={(e) => setStatusFilter(e.target.value)}
          className="rounded-lg border px-3 py-2 text-sm"
        >
          <option value="ALL">All Statuses</option>
          <option value="SUCCEEDED">SUCCEEDED</option>
          <option value="REQUIRES_ACTION">REQUIRES_ACTION</option>
          <option value="FAILED">FAILED</option>
          <option value="CANCELLED">CANCELLED</option>
        </select>
        <button
          type="submit"
          className="rounded-lg bg-indigo-600 px-4 py-2 text-sm font-medium text-white hover:bg-indigo-700"
        >
          Load Payments
        </button>
      </form>

      {paymentsQuery.isLoading && (
        <div className="rounded-xl border bg-white p-6 text-sm text-slate-500">
          Loading payment intents...
        </div>
      )}

      {paymentsQuery.isError && (
        <div className="rounded-xl border border-rose-200 bg-rose-50 p-4 text-sm text-rose-700">
          Failed to load payment intents for this transaction.
        </div>
      )}

      {activeTxId && !paymentsQuery.isLoading && !paymentsQuery.isError && rows.length === 0 && (
        <div className="rounded-xl border bg-white p-6 text-sm text-slate-500">
          No payment intents found matching the current filter.
        </div>
      )}

      {rows.length > 0 && (
        <div className="overflow-x-auto rounded-xl border bg-white shadow-sm">
          <table className="min-w-full divide-y divide-slate-200 text-sm">
            <thead className="bg-slate-50 text-left text-xs font-semibold uppercase text-slate-500">
              <tr>
                <th className="px-4 py-3">Payment ID</th>
                <th className="px-4 py-3">Provider</th>
                <th className="px-4 py-3">Amount</th>
                <th className="px-4 py-3">Status</th>
                <th className="px-4 py-3">Failure Reason</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100">
              {rows.map((row) => (
                <tr key={row.id}>
                  <td className="px-4 py-3 font-mono text-xs">{row.id}</td>
                  <td className="px-4 py-3">{row.provider}</td>
                  <td className="px-4 py-3 font-medium">
                    {row.amount} {row.currency}
                  </td>
                  <td className="px-4 py-3">
                    <span className="rounded-full bg-slate-100 px-2.5 py-0.5 text-xs font-semibold">
                      {row.status}
                    </span>
                  </td>
                  <td className="px-4 py-3 text-xs text-rose-600">
                    {row.failureReason || '—'}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </div>
  );
}
