import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { PermissionGate } from '../../core/auth/PermissionGate';
import {
  transactionsApi,
  WorkflowDefinitionDto,
  WorkflowPreviewResponse,
} from './transactions.api';

export function TransactionWorkflowsPage() {
  const queryClient = useQueryClient();
  const [sectionFilter, setSectionFilter] = useState('');
  const [previewData, setPreviewData] = useState<WorkflowPreviewResponse | null>(null);
  const [reason, setReason] = useState('');
  const [errorMsg, setErrorMsg] = useState<string | null>(null);

  const workflowsQuery = useQuery({
    queryKey: ['admin-tx-workflows', sectionFilter],
    queryFn: () => transactionsApi.listWorkflows(sectionFilter || undefined),
  });

  const toggleMutation = useMutation({
    mutationFn: ({ id, isEnabled, reasonText }: { id: string; isEnabled: boolean; reasonText: string }) =>
      transactionsApi.toggleWorkflow(id, isEnabled, reasonText),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['admin-tx-workflows'] });
      setReason('');
      setErrorMsg(null);
    },
    onError: (err: any) => setErrorMsg(err?.response?.data?.message || 'Toggle failed'),
  });

  const publishMutation = useMutation({
    mutationFn: ({ versionId, reasonText }: { versionId: string; reasonText: string }) =>
      transactionsApi.publishWorkflowVersion(versionId, reasonText),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['admin-tx-workflows'] });
      setPreviewData(null);
      setReason('');
      setErrorMsg(null);
    },
    onError: (err: any) => setErrorMsg(err?.response?.data?.message || 'Publish failed'),
  });

  const handlePreview = async (versionId: string) => {
    try {
      setErrorMsg(null);
      const data = await transactionsApi.previewWorkflowVersion(versionId);
      setPreviewData(data);
    } catch (err: any) {
      setErrorMsg(err?.response?.data?.message || 'Failed to load preview');
    }
  };

  return (
    <div className="space-y-6 p-6">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold">Transaction Workflow Management</h1>
          <p className="text-sm text-slate-500">
            Admin-controlled versioned workflows across all 6 commerce domains.
          </p>
        </div>
        <select
          className="rounded-lg border px-3 py-2 text-sm"
          value={sectionFilter}
          onChange={(e) => setSectionFilter(e.target.value)}
        >
          <option value="">All 6 Domains</option>
          <option value="real-estate">Real Estate & Lands</option>
          <option value="appliances-decor">Appliances & Decor</option>
          <option value="services">Services</option>
          <option value="building-materials">Building Materials</option>
          <option value="cars">Cars</option>
          <option value="fashion">Fashion & Clothing</option>
        </select>
      </div>

      {errorMsg && (
        <div className="rounded-lg border border-red-300 bg-red-50 p-3 text-sm text-red-700">
          {errorMsg}
        </div>
      )}

      {workflowsQuery.isLoading ? (
        <div className="p-8 text-center text-sm text-slate-500">Loading workflows...</div>
      ) : (
        <div className="grid gap-4 md:grid-cols-2">
          {(workflowsQuery.data ?? []).map((wf: WorkflowDefinitionDto) => (
            <div key={wf.id} className="rounded-xl border bg-white p-5 shadow-sm space-y-3">
              <div className="flex items-start justify-between">
                <div>
                  <span className="inline-block rounded bg-slate-100 px-2 py-0.5 text-xs font-medium text-slate-700">
                    {wf.sectionSlug} · {wf.transactionType}
                  </span>
                  <h2 className="mt-1 text-lg font-semibold">{wf.nameEn}</h2>
                  <p className="text-sm text-slate-500" dir="rtl">{wf.nameAr}</p>
                </div>
                <span
                  className={`rounded-full px-2.5 py-1 text-xs font-semibold ${
                    wf.isEnabled
                      ? 'bg-emerald-100 text-emerald-800'
                      : 'bg-slate-200 text-slate-700'
                  }`}
                >
                  {wf.isEnabled ? 'ENABLED' : 'DISABLED'}
                </span>
              </div>

              <div className="space-y-1.5 border-t pt-3">
                <p className="text-xs font-semibold uppercase text-slate-500">Versions</p>
                {wf.versions.map((ver) => (
                  <div
                    key={ver.id}
                    className="flex items-center justify-between rounded-lg bg-slate-50 px-3 py-2 text-xs"
                  >
                    <span>
                      v{ver.versionNumber} · <strong>{ver.status}</strong>
                    </span>
                    <button
                      type="button"
                      onClick={() => handlePreview(ver.id)}
                      className="rounded border px-2 py-1 font-medium text-indigo-700 hover:bg-indigo-50"
                    >
                      Preview & Validate
                    </button>
                  </div>
                ))}
              </div>

              <PermissionGate permission="transactions.workflow.manage">
                <div className="flex items-center gap-2 border-t pt-3">
                  <button
                    type="button"
                    onClick={() => {
                      const promptReason =
                        reason.trim().length >= 5
                          ? reason.trim()
                          : `Admin ${wf.isEnabled ? 'disabled' : 'enabled'} workflow ${wf.code}`;
                      toggleMutation.mutate({
                        id: wf.id,
                        isEnabled: !wf.isEnabled,
                        reasonText: promptReason,
                      });
                    }}
                    className="rounded-lg border px-3 py-1.5 text-xs font-medium hover:bg-slate-100"
                  >
                    {wf.isEnabled ? 'Disable Workflow' : 'Enable Workflow'}
                  </button>
                </div>
              </PermissionGate>
            </div>
          ))}
        </div>
      )}

      {previewData && (
        <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4">
          <div className="max-h-[90vh] w-full max-w-2xl overflow-y-auto rounded-xl bg-white p-6 shadow-xl space-y-4">
            <div className="flex items-center justify-between">
              <h3 className="text-lg font-bold">
                Workflow Preview — {previewData.version.definition.nameEn} (v
                {previewData.version.versionNumber})
              </h3>
              <button
                type="button"
                onClick={() => setPreviewData(null)}
                className="text-sm text-slate-500 hover:text-slate-800"
              >
                Close
              </button>
            </div>

            <div
              className={`rounded-lg p-3 text-sm ${
                previewData.validation.valid
                  ? 'bg-emerald-50 text-emerald-800'
                  : 'bg-red-50 text-red-800'
              }`}
            >
              <strong>
                {previewData.validation.valid ? 'Graph Valid' : 'Graph Invalid'}
              </strong>
              {previewData.validation.errors.length > 0 && (
                <ul className="mt-1 list-disc pl-5">
                  {previewData.validation.errors.map((e, idx) => (
                    <li key={idx}>{e}</li>
                  ))}
                </ul>
              )}
            </div>

            <div className="rounded-lg bg-amber-50 p-3 text-xs text-amber-900">
              Active transactions retaining previous version:{' '}
              <strong>
                {previewData.impact.activeTransactionsRetainingPreviousVersion}
              </strong>
              <p className="mt-1">{previewData.impact.policy}</p>
            </div>

            <div className="space-y-2">
              <h4 className="text-sm font-semibold">Steps</h4>
              <ol className="list-decimal space-y-1 pl-5 text-sm">
                {(previewData.version.steps ?? []).map((s) => (
                  <li key={s.id}>
                    <strong>{s.nameEn}</strong> ({s.nameAr}) —{' '}
                    <code className="text-xs">{s.mappedMainStatus}</code>
                    {s.isTerminal ? ' [TERMINAL]' : ''}
                  </li>
                ))}
              </ol>
            </div>

            {previewData.version.status === 'DRAFT' && previewData.validation.valid && (
              <PermissionGate permission="transactions.workflow.manage">
                <div className="space-y-2 border-t pt-3">
                  <input
                    type="text"
                    className="w-full rounded-lg border px-3 py-2 text-sm"
                    placeholder="Audit reason for publishing (min 5 chars)..."
                    value={reason}
                    onChange={(e) => setReason(e.target.value)}
                  />
                  <button
                    type="button"
                    disabled={reason.trim().length < 5 || publishMutation.isPending}
                    onClick={() =>
                      publishMutation.mutate({
                        versionId: previewData.version.id,
                        reasonText: reason.trim(),
                      })
                    }
                    className="rounded-lg bg-indigo-600 px-4 py-2 text-sm font-semibold text-white disabled:opacity-50"
                  >
                    Confirm & Publish Version
                  </button>
                </div>
              </PermissionGate>
            )}
          </div>
        </div>
      )}
    </div>
  );
}
