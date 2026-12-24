import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { PermissionGate } from '../../core/auth/PermissionGate';
import {
  transactionsApi,
  TransactionStatusConfigDto,
} from './transactions.api';

export function TransactionStatusesPage() {
  const queryClient = useQueryClient();
  const [editing, setEditing] = useState<TransactionStatusConfigDto | null>(null);
  const [reason, setReason] = useState('');

  const statusesQuery = useQuery({
    queryKey: ['admin-tx-statuses'],
    queryFn: () => transactionsApi.listStatusConfigs(),
  });

  const saveMutation = useMutation({
    mutationFn: (payload: Omit<TransactionStatusConfigDto, 'id'> & { reason: string }) =>
      transactionsApi.upsertStatusConfig(payload),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['admin-tx-statuses'] });
      setEditing(null);
      setReason('');
    },
  });

  return (
    <div className="space-y-6 p-6">
      <div>
        <h1 className="text-2xl font-bold">Transaction Status Management</h1>
        <p className="text-sm text-slate-500">
          Manage AR/EN labels, terminal flags, and domain visibility with full AuditLog tracking.
        </p>
      </div>

      <div className="overflow-x-auto rounded-xl border bg-white shadow-sm">
        <table className="w-full text-left text-sm">
          <thead className="border-b bg-slate-50 text-xs uppercase text-slate-600">
            <tr>
              <th className="px-4 py-3">Status Key</th>
              <th className="px-4 py-3">English Label</th>
              <th className="px-4 py-3">Arabic Label</th>
              <th className="px-4 py-3">Terminal</th>
              <th className="px-4 py-3">Actions</th>
            </tr>
          </thead>
          <tbody className="divide-y">
            {(statusesQuery.data ?? []).map((st) => (
              <tr key={st.id}>
                <td className="px-4 py-3 font-mono text-xs">{st.statusKey}</td>
                <td className="px-4 py-3">{st.labelEn}</td>
                <td className="px-4 py-3" dir="rtl">{st.labelAr}</td>
                <td className="px-4 py-3">{st.isTerminal ? 'Yes' : 'No'}</td>
                <td className="px-4 py-3">
                  <PermissionGate permission="transactions.workflow.manage">
                    <button
                      type="button"
                      onClick={() => setEditing(st)}
                      className="text-xs font-medium text-indigo-600 hover:underline"
                    >
                      Edit
                    </button>
                  </PermissionGate>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      {editing && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="w-full max-w-md rounded-xl bg-white p-6 shadow-xl space-y-4">
            <h3 className="text-lg font-bold">Edit Status: {editing.statusKey}</h3>
            <input
              className="w-full rounded-lg border px-3 py-2 text-sm"
              value={editing.labelEn}
              onChange={(e) => setEditing({ ...editing, labelEn: e.target.value })}
              placeholder="English Label"
            />
            <input
              className="w-full rounded-lg border px-3 py-2 text-sm"
              dir="rtl"
              value={editing.labelAr}
              onChange={(e) => setEditing({ ...editing, labelAr: e.target.value })}
              placeholder="Arabic Label"
            />
            <input
              className="w-full rounded-lg border px-3 py-2 text-sm"
              value={reason}
              onChange={(e) => setReason(e.target.value)}
              placeholder="Audit reason (min 5 chars)"
            />
            <div className="flex justify-end gap-2">
              <button
                type="button"
                onClick={() => setEditing(null)}
                className="rounded-lg border px-3 py-1.5 text-sm"
              >
                Cancel
              </button>
              <button
                type="button"
                disabled={reason.trim().length < 5 || saveMutation.isPending}
                onClick={() =>
                  saveMutation.mutate({
                    statusKey: editing.statusKey,
                    labelEn: editing.labelEn,
                    labelAr: editing.labelAr,
                    isTerminal: editing.isTerminal,
                    allowedDomains: editing.allowedDomains,
                    allowedRoles: editing.allowedRoles,
                    notifyTemplate: editing.notifyTemplate,
                    reason: reason.trim(),
                  })
                }
                className="rounded-lg bg-indigo-600 px-4 py-1.5 text-sm font-semibold text-white disabled:opacity-50"
              >
                Save Changes
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
