import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { apiClient } from '../../core/api/client';
import { PermissionGate } from '../../core/auth/PermissionGate';
import { transactionsApi } from './transactions.api';

interface DisputeRecord {
  id: string;
  reference?: string;
  transactionId: string;
  category: string;
  status: string;
  reason: string;
  assignedStaffId?: string | null;
  resolutionDecision?: string | null;
  resolutionNotes?: string | null;
}

export function DisputeResolutionQueuePage() {
  const queryClient = useQueryClient();
  const [transactionId, setTransactionId] = useState('');
  const [activeTxId, setActiveTxId] = useState('');
  const [selectedDisputeId, setSelectedDisputeId] = useState('');
  const [staffId, setStaffId] = useState('');
  const [decision, setDecision] = useState<'FAVOR_BUYER' | 'FAVOR_SELLER' | 'SPLIT' | 'NO_ACTION'>('FAVOR_BUYER');
  const [resolutionNotes, setResolutionNotes] = useState('');
  const [feedback, setFeedback] = useState<string | null>(null);

  const disputesQuery = useQuery({
    queryKey: ['admin-transaction-disputes', activeTxId],
    enabled: activeTxId.trim().length > 0,
    queryFn: () =>
      apiClient.get<DisputeRecord[]>(`/transactions/${activeTxId.trim()}/disputes`),
  });

  const assignMutation = useMutation({
    mutationFn: () => transactionsApi.assignDispute(selectedDisputeId, staffId.trim()),
    onSuccess: () => {
      setFeedback('Dispute assigned successfully.');
      queryClient.invalidateQueries({ queryKey: ['admin-transaction-disputes', activeTxId] });
    },
    onError: () => setFeedback('Failed to assign dispute. Check permissions and staff UUID.'),
  });

  const resolveMutation = useMutation({
    mutationFn: () =>
      transactionsApi.resolveDispute(selectedDisputeId, {
        decision,
        resolutionNotes: resolutionNotes.trim(),
      }),
    onSuccess: () => {
      setFeedback('Dispute resolved successfully.');
      queryClient.invalidateQueries({ queryKey: ['admin-transaction-disputes', activeTxId] });
    },
    onError: () => setFeedback('Failed to resolve dispute. Ensure notes are at least 10 characters.'),
  });

  const disputes = disputesQuery.data ?? [];

  return (
    <div className="space-y-6 p-6">
      <div>
        <h1 className="text-2xl font-bold">Dispute Resolution Queue</h1>
        <p className="text-sm text-slate-500">
          Review live transaction disputes, assign investigators, and record binding resolution decisions.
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
        <button
          type="submit"
          className="rounded-lg bg-indigo-600 px-4 py-2 text-sm font-medium text-white hover:bg-indigo-700"
        >
          Load Disputes
        </button>
      </form>

      {feedback && (
        <div className="rounded-lg border border-indigo-200 bg-indigo-50 px-4 py-3 text-sm text-indigo-800">
          {feedback}
        </div>
      )}

      {disputesQuery.isLoading && (
        <div className="rounded-xl border bg-white p-6 text-sm text-slate-500">
          Loading disputes...
        </div>
      )}

      {disputes.length > 0 && (
        <div className="space-y-3">
          {disputes.map((d) => (
            <div
              key={d.id}
              className="flex flex-wrap items-center justify-between gap-4 rounded-xl border bg-white p-4 shadow-sm"
            >
              <div>
                <p className="font-semibold">
                  {d.category} — <span className="text-indigo-600">{d.status}</span>
                </p>
                <p className="text-sm text-slate-600">{d.reason}</p>
                <p className="mt-1 font-mono text-xs text-slate-400">ID: {d.id}</p>
              </div>
              <button
                type="button"
                onClick={() => setSelectedDisputeId(d.id)}
                className="rounded-lg border px-3 py-1.5 text-xs font-medium hover:bg-slate-50"
              >
                Manage
              </button>
            </div>
          ))}
        </div>
      )}

      {selectedDisputeId && (
        <PermissionGate permission="transactions.disputes.resolve">
          <div className="space-y-4 rounded-xl border bg-white p-5 shadow-sm">
            <h2 className="font-semibold">Admin Actions for Dispute {selectedDisputeId}</h2>
            <div className="flex flex-wrap gap-2">
              <input
                type="text"
                value={staffId}
                onChange={(e) => setStaffId(e.target.value)}
                placeholder="Staff UUID to assign..."
                className="flex-1 rounded-lg border px-3 py-2 text-sm"
              />
              <button
                type="button"
                disabled={!staffId.trim() || assignMutation.isPending}
                onClick={() => assignMutation.mutate()}
                className="rounded-lg bg-slate-800 px-4 py-2 text-sm font-medium text-white disabled:opacity-50"
              >
                Assign Staff
              </button>
            </div>

            <div className="grid gap-3 sm:grid-cols-2">
              <select
                value={decision}
                onChange={(e) => setDecision(e.target.value as typeof decision)}
                className="rounded-lg border px-3 py-2 text-sm"
              >
                <option value="FAVOR_BUYER">FAVOR_BUYER</option>
                <option value="FAVOR_SELLER">FAVOR_SELLER</option>
                <option value="SPLIT">SPLIT</option>
                <option value="NO_ACTION">NO_ACTION</option>
              </select>
              <input
                type="text"
                value={resolutionNotes}
                onChange={(e) => setResolutionNotes(e.target.value)}
                placeholder="Resolution notes (min 10 chars)..."
                className="rounded-lg border px-3 py-2 text-sm"
              />
            </div>

            <button
              type="button"
              disabled={resolutionNotes.trim().length < 10 || resolveMutation.isPending}
              onClick={() => resolveMutation.mutate()}
              className="rounded-lg bg-emerald-600 px-4 py-2 text-sm font-medium text-white disabled:opacity-50"
            >
              Confirm Resolution
            </button>
          </div>
        </PermissionGate>
      )}
    </div>
  );
}
