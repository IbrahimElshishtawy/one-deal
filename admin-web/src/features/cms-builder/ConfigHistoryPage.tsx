import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { History, RotateCcw } from 'lucide-react';
import { apiClient } from '../../core/api/client';
import { PermissionGate } from '../../core/auth/PermissionGate';
import {
  Button,
  Card,
  ConfirmDialog,
  ErrorState,
  LoadingState,
  StatusBadge,
} from '../../components/ui';
import { useToast } from '../../components/ToastContext';

interface VersionSummary {
  id: string;
  domain: 'home' | 'onboarding';
  version: number;
  status: string;
  etag: string;
  changeNote: string | null;
  itemCount: number;
  publishedAt: string | null;
  createdAt: string;
}

export function ConfigHistoryPage() {
  const qc = useQueryClient();
  const { notify } = useToast();
  const [target, setTarget] = useState<VersionSummary | null>(null);

  const query = useQuery({
    queryKey: ['admin-config-history'],
    queryFn: ({ signal }) =>
      apiClient.get<{ home: VersionSummary[]; onboarding: VersionSummary[] }>(
        '/admin/config-history',
        undefined,
        { signal },
      ),
  });

  const rollbackMutation = useMutation({
    mutationFn: (v: VersionSummary) =>
      apiClient.post(
        v.domain === 'home'
          ? `/admin/home-builder/versions/${v.id}/rollback`
          : `/admin/onboarding/versions/${v.id}/rollback`,
      ),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-config-history'] });
      setTarget(null);
      notify('Configuration rolled back and published live');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  if (query.isLoading) return <LoadingState />;
  if (query.isError)
    return (
      <ErrorState
        message={(query.error as Error).message}
        onRetry={() => query.refetch()}
      />
    );

  const renderSection = (title: string, items: VersionSummary[]) => (
    <Card className="p-4 space-y-3">
      <h2 className="font-semibold flex items-center gap-2">
        <History className="h-4 w-4 text-primary" />
        {title}
      </h2>
      <div className="space-y-2">
        {items.map((v) => (
          <div
            key={v.id}
            className="flex flex-wrap items-center justify-between gap-2 rounded-lg border px-3 py-2.5 text-sm"
          >
            <div>
              <div className="flex items-center gap-2">
                <span className="font-bold">v{v.version}</span>
                <StatusBadge status={v.status} />
                <span className="text-xs text-muted-foreground">
                  {v.itemCount} items • ETag {v.etag.slice(0, 8)}
                </span>
              </div>
              {v.changeNote && (
                <p className="text-xs text-muted-foreground mt-0.5">
                  {v.changeNote}
                </p>
              )}
            </div>
            {v.status !== 'DRAFT' && v.status !== 'PUBLISHED' && (
              <PermissionGate permission="mobile_config.publish">
                <Button
                  size="sm"
                  variant="outline"
                  onClick={() => setTarget(v)}
                >
                  <RotateCcw className="me-1 h-3.5 w-3.5" />
                  Rollback
                </Button>
              </PermissionGate>
            )}
          </div>
        ))}
      </div>
    </Card>
  );

  return (
    <div className="space-y-6">
      <div>
        <h1 className="text-2xl font-bold tracking-tight">
          Configuration Publication History
        </h1>
        <p className="text-sm text-muted-foreground">
          Audit published snapshots and roll back Home Screen layouts or
          Onboarding releases with a single click.
        </p>
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        {renderSection('Home Screen Layouts', query.data?.home ?? [])}
        {renderSection('Onboarding Releases', query.data?.onboarding ?? [])}
      </div>

      <ConfirmDialog
        open={!!target}
        onClose={() => setTarget(null)}
        title="Confirm Configuration Rollback"
        description={`Restore ${target?.domain} configuration to v${target?.version}? This publishes a new live version and clears Redis caches.`}
        confirmLabel="Rollback & Publish"
        loading={rollbackMutation.isPending}
        onConfirm={() => {
          if (target) rollbackMutation.mutate(target);
        }}
      />
    </div>
  );
}
