import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  Activity,
  AlertTriangle,
  BarChart3,
  CheckCircle2,
  FileText,
  GitBranch,
  History,
  Layers,
  Plus,
  Rocket,
  RotateCcw,
  XCircle,
  Zap,
} from 'lucide-react';
import { apiClient, ApiClientError } from '../../core/api/client';
import { PermissionGate } from '../../core/auth/PermissionGate';
import { useI18n } from '../../core/i18n/I18nContext';
import {
  Button,
  Card,
  Input,
  LoadingState,
  Modal,
  Textarea,
} from '../../components/ui';

type TabKey = 'overview' | 'releases' | 'deploy' | 'patches' | 'analytics';
type OtaPlatform = 'ANDROID' | 'IOS';
type OtaTrack = 'STABLE' | 'STAGING' | 'BETA';

interface OtaRelease {
  id: string;
  platform: OtaPlatform;
  version: string;
  buildNumber: number;
  shorebirdReleaseId: string;
  shorebirdAppId: string;
  channel: string;
  gitCommitSha: string;
  status: string;
  createdAt: string;
  deployedAt: string | null;
  _count?: { patches: number };
}

interface OtaPatch {
  id: string;
  releaseId: string;
  patchNumber: number | null;
  platform: OtaPlatform;
  track: OtaTrack;
  environment: string;
  description: string;
  releaseNotes: string | null;
  sourceBranch: string;
  gitCommitSha: string;
  rolloutPercentage: number;
  deploymentStatus: string;
  rollbackStatus: string | null;
  cicdRunId: string | null;
  cicdWorkflowUrl: string | null;
  deploymentLogs: string | null;
  rollbackLogs: string | null;
  errorMessage: string | null;
  publishedAt: string | null;
  rolledBackAt: string | null;
  createdAt: string;
  release?: {
    id: string;
    version: string;
    buildNumber: number;
    platform: OtaPlatform;
    channel: string;
  };
}

interface OtaOverview {
  androidRelease: OtaRelease | null;
  iosRelease: OtaRelease | null;
  activePatchAndroid: OtaPatch | null;
  activePatchIos: OtaPatch | null;
  totalPublishedPatches: number;
  failedDeployments: number;
  rolledBackPatches: number;
  lastDeploymentDate: string | null;
  telemetry: {
    totalEvents: number;
    patchAppliedEvents: number;
    downloadFailedEvents: number;
    estimatedActiveDevices: number | null;
    note: string;
  };
}

interface OtaAnalytics {
  telemetryByPlatform: Array<{ platform: OtaPlatform; _count: { _all: number } }>;
  telemetryByEventType: Array<{ eventType: string; _count: { _all: number } }>;
  versionDistribution: Array<{
    platform: OtaPlatform;
    appVersion: string;
    patchNumber: number | null;
    _count: { _all: number };
  }>;
  rollbackHistory: OtaPatch[];
  estimatedActiveDevices: number | null;
  metricsDisclaimer: string;
}

const STATUS_STYLE: Record<string, string> = {
  PUBLISHED: 'bg-emerald-500/15 text-emerald-700 dark:text-emerald-300',
  QUEUED: 'bg-sky-500/15 text-sky-700 dark:text-sky-300',
  BUILDING: 'bg-amber-500/15 text-amber-700 dark:text-amber-300',
  UPLOADING: 'bg-amber-500/15 text-amber-700 dark:text-amber-300',
  ROLLING_BACK: 'bg-amber-500/15 text-amber-700 dark:text-amber-300',
  ROLLED_BACK: 'bg-purple-500/15 text-purple-700 dark:text-purple-300',
  FAILED: 'bg-destructive/15 text-destructive',
  CANCELLED: 'bg-muted text-muted-foreground',
};

export function OtaUpdatesPage() {
  const { t } = useI18n();
  const qc = useQueryClient();
  const [tab, setTab] = useState<TabKey>('overview');
  const [feedback, setFeedback] = useState<{
    type: 'success' | 'error';
    message: string;
  } | null>(null);

  // Register release modal
  const [showRegisterModal, setShowRegisterModal] = useState(false);
  const [relForm, setRelForm] = useState({
    platform: 'ANDROID' as OtaPlatform,
    version: '1.0.0',
    buildNumber: 1,
    shorebirdReleaseId: '',
    shorebirdAppId: '',
    channel: 'production',
    gitCommitSha: '',
  });

  // Deploy patch form
  const [deployForm, setDeployForm] = useState({
    platform: 'ANDROID' as OtaPlatform,
    releaseId: '',
    track: 'STABLE' as OtaTrack,
    environment: 'production' as 'production' | 'staging',
    sourceBranch: 'main',
    gitCommitSha: '',
    description: '',
    releaseNotes: '',
    rolloutPercentage: 100,
  });

  // Logs & Rollback modals
  const [logsPatch, setLogsPatch] = useState<OtaPatch | null>(null);
  const [rollbackTarget, setRollbackTarget] = useState<OtaPatch | null>(null);
  const [rollbackReason, setRollbackReason] = useState('');

  const overviewQuery = useQuery({
    queryKey: ['ota-overview'],
    queryFn: ({ signal }) =>
      apiClient.get<OtaOverview>('/admin/ota/overview', undefined, { signal }),
  });

  const releasesQuery = useQuery({
    queryKey: ['ota-releases'],
    queryFn: ({ signal }) =>
      apiClient.get<OtaRelease[]>('/admin/ota/releases', undefined, { signal }),
  });

  const patchesQuery = useQuery({
    queryKey: ['ota-patches'],
    queryFn: ({ signal }) =>
      apiClient.get<OtaPatch[]>('/admin/ota/patches', undefined, { signal }),
  });

  const analyticsQuery = useQuery({
    queryKey: ['ota-analytics'],
    enabled: tab === 'analytics',
    queryFn: ({ signal }) =>
      apiClient.get<OtaAnalytics>('/admin/ota/analytics', undefined, { signal }),
  });

  const invalidateAll = () => {
    void qc.invalidateQueries({ queryKey: ['ota-overview'] });
    void qc.invalidateQueries({ queryKey: ['ota-releases'] });
    void qc.invalidateQueries({ queryKey: ['ota-patches'] });
    void qc.invalidateQueries({ queryKey: ['ota-analytics'] });
  };

  const registerReleaseMutation = useMutation({
    mutationFn: () =>
      apiClient.post<OtaRelease>('/admin/ota/releases', {
        ...relForm,
        buildNumber: Number(relForm.buildNumber),
      }),
    onSuccess: () => {
      setShowRegisterModal(false);
      setFeedback({ type: 'success', message: 'Shorebird release registered.' });
      invalidateAll();
    },
    onError: (err) =>
      setFeedback({
        type: 'error',
        message:
          err instanceof ApiClientError || err instanceof Error
            ? err.message
            : 'Failed to register release',
      }),
  });

  const deployPatchMutation = useMutation({
    mutationFn: () => {
      if (!deployForm.releaseId) {
        throw new Error('Select a target Shorebird release');
      }
      if (!/^[0-9a-f]{7,64}$/i.test(deployForm.gitCommitSha.trim())) {
        throw new Error('Enter a valid 7-64 character hex Git commit SHA');
      }
      return apiClient.post<OtaPatch>('/admin/ota/patches/deploy', {
        ...deployForm,
        rolloutPercentage: Number(deployForm.rolloutPercentage),
        idempotencyKey: `ota-${deployForm.platform.toLowerCase()}-${Date.now()}`,
      });
    },
    onSuccess: (created) => {
      setFeedback({
        type: 'success',
        message: `Patch deployment queued (${created.id}). CI/CD pipeline triggered.`,
      });
      setTab('patches');
      invalidateAll();
    },
    onError: (err) =>
      setFeedback({
        type: 'error',
        message:
          err instanceof ApiClientError || err instanceof Error
            ? err.message
            : 'Failed to trigger OTA deployment',
      }),
  });

  const rollbackMutation = useMutation({
    mutationFn: () => {
      if (!rollbackTarget) throw new Error('No patch selected');
      return apiClient.post(`/admin/ota/patches/${rollbackTarget.id}/rollback`, {
        reason: rollbackReason.trim(),
      });
    },
    onSuccess: () => {
      setRollbackTarget(null);
      setRollbackReason('');
      setFeedback({
        type: 'success',
        message: 'Shorebird rollback job dispatched to CI/CD.',
      });
      invalidateAll();
    },
    onError: (err) =>
      setFeedback({
        type: 'error',
        message:
          err instanceof ApiClientError || err instanceof Error
            ? err.message
            : 'Rollback dispatch failed',
      }),
  });

  const cancelMutation = useMutation({
    mutationFn: (patchId: string) =>
      apiClient.post(`/admin/ota/patches/${patchId}/cancel`, {}),
    onSuccess: () => {
      setFeedback({ type: 'success', message: 'Deployment cancelled.' });
      invalidateAll();
    },
    onError: (err) =>
      setFeedback({
        type: 'error',
        message:
          err instanceof ApiClientError || err instanceof Error
            ? err.message
            : 'Failed to cancel deployment',
      }),
  });

  const releases = releasesQuery.data ?? [];
  const filteredReleasesForDeploy = releases.filter(
    (r) => r.platform === deployForm.platform && r.status === 'PUBLISHED',
  );

  if (overviewQuery.isLoading) return <LoadingState />;
  const overview = overviewQuery.data;

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h2 className="text-2xl font-bold">{t.nav.otaUpdates}</h2>
          <p className="text-xs text-muted-foreground">
            Enterprise Shorebird Code Push management — releases, CI/CD patch
            deployments, rollbacks, and telemetry.
          </p>
        </div>
        <PermissionGate permission="settings.update">
          <div className="flex gap-2">
            <Button
              variant="outline"
              onClick={() => setShowRegisterModal(true)}
            >
              <Plus className="h-4 w-4" />
              Register Release
            </Button>
            <Button onClick={() => setTab('deploy')}>
              <Rocket className="h-4 w-4" />
              Deploy Patch
            </Button>
          </div>
        </PermissionGate>
      </div>

      {/* Navigation Tabs */}
      <div className="flex flex-wrap gap-2 border-b pb-2">
        {(
          [
            ['overview', 'Overview', Activity],
            ['releases', 'Releases', Layers],
            ['deploy', 'Deploy Patch', Rocket],
            ['patches', 'Patches & Rollback', History],
            ['analytics', 'Analytics', BarChart3],
          ] as const
        ).map(([key, label, Icon]) => (
          <Button
            key={key}
            size="sm"
            variant={tab === key ? 'primary' : 'outline'}
            onClick={() => setTab(key)}
          >
            <Icon className="h-4 w-4" />
            {label}
          </Button>
        ))}
      </div>

      {feedback && (
        <div
          className={`flex items-center gap-2 rounded-md border p-3 text-sm ${
            feedback.type === 'error'
              ? 'border-destructive/40 bg-destructive/10 text-destructive'
              : 'border-emerald-500/40 bg-emerald-500/10 text-emerald-700 dark:text-emerald-300'
          }`}
        >
          {feedback.type === 'error' ? (
            <AlertTriangle className="h-4 w-4 shrink-0" />
          ) : (
            <CheckCircle2 className="h-4 w-4 shrink-0" />
          )}
          <span>{feedback.message}</span>
        </div>
      )}

      {/* A. OVERVIEW */}
      {tab === 'overview' && overview && (
        <div className="space-y-4">
          <div className="grid gap-4 md:grid-cols-4">
            <Card className="p-4">
              <div className="text-xs text-muted-foreground">
                Published Patches
              </div>
              <div className="mt-1 text-2xl font-bold">
                {overview.totalPublishedPatches}
              </div>
            </Card>
            <Card className="p-4">
              <div className="text-xs text-muted-foreground">
                Failed Deployments
              </div>
              <div className="mt-1 text-2xl font-bold text-destructive">
                {overview.failedDeployments}
              </div>
            </Card>
            <Card className="p-4">
              <div className="text-xs text-muted-foreground">
                Rolled-Back Patches
              </div>
              <div className="mt-1 text-2xl font-bold">
                {overview.rolledBackPatches}
              </div>
            </Card>
            <Card className="p-4">
              <div className="text-xs text-muted-foreground">
                Last Deployment
              </div>
              <div className="mt-1 text-sm font-semibold">
                {overview.lastDeploymentDate
                  ? new Date(overview.lastDeploymentDate).toLocaleString()
                  : 'No patches yet'}
              </div>
            </Card>
          </div>

          <div className="grid gap-4 md:grid-cols-2">
            {[
              {
                title: 'Android Production',
                release: overview.androidRelease,
                activePatch: overview.activePatchAndroid,
              },
              {
                title: 'iOS Production',
                release: overview.iosRelease,
                activePatch: overview.activePatchIos,
              },
            ].map((item) => (
              <Card key={item.title} className="space-y-3 p-4">
                <div className="flex items-center justify-between">
                  <h3 className="font-semibold">{item.title}</h3>
                  <Zap className="h-4 w-4 text-primary" />
                </div>
                {item.release ? (
                  <div className="space-y-1 text-xs">
                    <div>
                      Release:{' '}
                      <span className="font-mono font-semibold">
                        v{item.release.version}+{item.release.buildNumber}
                      </span>
                    </div>
                    <div>
                      Active Patch:{' '}
                      <span className="font-mono font-semibold">
                        {item.activePatch
                          ? `#${item.activePatch.patchNumber ?? 'pending'}`
                          : 'None'}
                      </span>
                    </div>
                    <div className="font-mono text-muted-foreground">
                      Commit: {item.release.gitCommitSha.slice(0, 12)}
                    </div>
                  </div>
                ) : (
                  <p className="text-xs text-muted-foreground">
                    No Shorebird release registered yet.
                  </p>
                )}
              </Card>
            ))}
          </div>
        </div>
      )}

      {/* B. RELEASES */}
      {tab === 'releases' && (
        <Card className="overflow-x-auto p-4">
          <table className="w-full text-left text-sm">
            <thead>
              <tr className="border-b text-xs text-muted-foreground">
                <th className="py-2 pr-4">Platform</th>
                <th className="py-2 pr-4">Version</th>
                <th className="py-2 pr-4">Channel</th>
                <th className="py-2 pr-4">Shorebird ID</th>
                <th className="py-2 pr-4">Commit</th>
                <th className="py-2 pr-4">Patches</th>
                <th className="py-2">Status</th>
              </tr>
            </thead>
            <tbody>
              {releases.map((rel) => (
                <tr key={rel.id} className="border-b last:border-0">
                  <td className="py-2.5 pr-4 font-medium">{rel.platform}</td>
                  <td className="py-2.5 pr-4 font-mono">
                    {rel.version}+{rel.buildNumber}
                  </td>
                  <td className="py-2.5 pr-4">{rel.channel}</td>
                  <td className="py-2.5 pr-4 font-mono text-xs">
                    {rel.shorebirdReleaseId}
                  </td>
                  <td className="py-2.5 pr-4 font-mono text-xs">
                    {rel.gitCommitSha.slice(0, 10)}
                  </td>
                  <td className="py-2.5 pr-4">{rel._count?.patches ?? 0}</td>
                  <td className="py-2.5">
                    <span
                      className={`rounded-full px-2 py-0.5 text-xs font-medium ${
                        STATUS_STYLE[rel.status] ?? 'bg-muted'
                      }`}
                    >
                      {rel.status}
                    </span>
                  </td>
                </tr>
              ))}
              {releases.length === 0 && (
                <tr>
                  <td
                    colSpan={7}
                    className="py-6 text-center text-xs text-muted-foreground"
                  >
                    No Shorebird releases registered yet.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </Card>
      )}

      {/* C. DEPLOY PATCH */}
      {tab === 'deploy' && (
        <Card className="space-y-4 p-5">
          <div>
            <h3 className="text-base font-semibold">
              Trigger Shorebird OTA Patch Deployment
            </h3>
            <p className="text-xs text-muted-foreground">
              Submits an authenticated deployment request to GitHub Actions,
              checks out the exact commit SHA, and runs Shorebird CLI.
            </p>
          </div>

          <div className="grid gap-4 md:grid-cols-2">
            <div className="space-y-1.5">
              <label className="text-xs font-medium">Platform</label>
              <select
                className="w-full rounded-md border bg-background px-3 py-2 text-sm"
                value={deployForm.platform}
                onChange={(e) =>
                  setDeployForm({
                    ...deployForm,
                    platform: e.target.value as OtaPlatform,
                    releaseId: '',
                  })
                }
              >
                <option value="ANDROID">Android</option>
                <option value="IOS">iOS</option>
              </select>
            </div>

            <div className="space-y-1.5">
              <label className="text-xs font-medium">Target Release</label>
              <select
                className="w-full rounded-md border bg-background px-3 py-2 text-sm"
                value={deployForm.releaseId}
                onChange={(e) =>
                  setDeployForm({ ...deployForm, releaseId: e.target.value })
                }
              >
                <option value="">Select a published release...</option>
                {filteredReleasesForDeploy.map((r) => (
                  <option key={r.id} value={r.id}>
                    v{r.version}+{r.buildNumber} ({r.channel})
                  </option>
                ))}
              </select>
            </div>

            <div className="space-y-1.5">
              <label className="text-xs font-medium">Track</label>
              <select
                className="w-full rounded-md border bg-background px-3 py-2 text-sm"
                value={deployForm.track}
                onChange={(e) =>
                  setDeployForm({
                    ...deployForm,
                    track: e.target.value as OtaTrack,
                  })
                }
              >
                <option value="STABLE">STABLE</option>
                <option value="STAGING">STAGING</option>
                <option value="BETA">BETA</option>
              </select>
            </div>

            <div className="space-y-1.5">
              <label className="text-xs font-medium">Environment</label>
              <select
                className="w-full rounded-md border bg-background px-3 py-2 text-sm"
                value={deployForm.environment}
                onChange={(e) =>
                  setDeployForm({
                    ...deployForm,
                    environment: e.target.value as 'production' | 'staging',
                  })
                }
              >
                <option value="production">production</option>
                <option value="staging">staging</option>
              </select>
            </div>

            <div className="space-y-1.5">
              <label className="text-xs font-medium">
                Source Branch (production requires main or release/*)
              </label>
              <div className="flex items-center gap-2">
                <GitBranch className="h-4 w-4 text-muted-foreground" />
                <Input
                  value={deployForm.sourceBranch}
                  onChange={(e) =>
                    setDeployForm({
                      ...deployForm,
                      sourceBranch: e.target.value,
                    })
                  }
                />
              </div>
            </div>

            <div className="space-y-1.5">
              <label className="text-xs font-medium">Verified Git Commit SHA</label>
              <Input
                value={deployForm.gitCommitSha}
                onChange={(e) =>
                  setDeployForm({ ...deployForm, gitCommitSha: e.target.value })
                }
                placeholder="e.g. a1b2c3d4e5f6..."
              />
            </div>
          </div>

          <div className="space-y-1.5">
            <label className="text-xs font-medium">Patch Description</label>
            <Input
              value={deployForm.description}
              onChange={(e) =>
                setDeployForm({ ...deployForm, description: e.target.value })
              }
              placeholder="Short summary of the Dart-only fix"
            />
          </div>

          <div className="space-y-1.5">
            <label className="text-xs font-medium">Release Notes</label>
            <Textarea
              rows={3}
              value={deployForm.releaseNotes}
              onChange={(e) =>
                setDeployForm({ ...deployForm, releaseNotes: e.target.value })
              }
            />
          </div>

          <PermissionGate permission="settings.update">
            <div className="flex justify-end">
              <Button
                disabled={deployPatchMutation.isPending}
                onClick={() => deployPatchMutation.mutate()}
              >
                <Rocket className="h-4 w-4" />
                {deployPatchMutation.isPending
                  ? 'Dispatching CI/CD...'
                  : 'Dispatch Shorebird Patch'}
              </Button>
            </div>
          </PermissionGate>
        </Card>
      )}

      {/* D. PATCHES & ROLLBACK */}
      {tab === 'patches' && (
        <Card className="overflow-x-auto p-4">
          <table className="w-full text-left text-sm">
            <thead>
              <tr className="border-b text-xs text-muted-foreground">
                <th className="py-2 pr-4">Platform</th>
                <th className="py-2 pr-4">Release</th>
                <th className="py-2 pr-4">Patch #</th>
                <th className="py-2 pr-4">Track</th>
                <th className="py-2 pr-4">Description</th>
                <th className="py-2 pr-4">Status</th>
                <th className="py-2 text-right">Actions</th>
              </tr>
            </thead>
            <tbody>
              {(patchesQuery.data ?? []).map((patch) => (
                <tr key={patch.id} className="border-b last:border-0">
                  <td className="py-2.5 pr-4 font-medium">{patch.platform}</td>
                  <td className="py-2.5 pr-4 font-mono text-xs">
                    {patch.release
                      ? `v${patch.release.version}+${patch.release.buildNumber}`
                      : patch.releaseId.slice(0, 8)}
                  </td>
                  <td className="py-2.5 pr-4 font-mono">
                    {patch.patchNumber ? `#${patch.patchNumber}` : '—'}
                  </td>
                  <td className="py-2.5 pr-4 text-xs">{patch.track}</td>
                  <td className="py-2.5 pr-4 max-w-xs truncate">
                    {patch.description}
                  </td>
                  <td className="py-2.5 pr-4">
                    <span
                      className={`rounded-full px-2 py-0.5 text-xs font-medium ${
                        STATUS_STYLE[patch.deploymentStatus] ?? 'bg-muted'
                      }`}
                    >
                      {patch.deploymentStatus}
                    </span>
                  </td>
                  <td className="py-2.5 text-right">
                    <div className="flex justify-end gap-1.5">
                      <Button
                        size="sm"
                        variant="outline"
                        onClick={() => setLogsPatch(patch)}
                      >
                        <FileText className="h-3.5 w-3.5" />
                        Logs
                      </Button>
                      <PermissionGate permission="settings.update">
                        {patch.deploymentStatus === 'PUBLISHED' && (
                          <Button
                            size="sm"
                            variant="destructive"
                            onClick={() => setRollbackTarget(patch)}
                          >
                            <RotateCcw className="h-3.5 w-3.5" />
                            Rollback
                          </Button>
                        )}
                        {['DRAFT', 'PENDING_APPROVAL', 'APPROVED', 'QUEUED'].includes(
                          patch.deploymentStatus,
                        ) && (
                          <Button
                            size="sm"
                            variant="outline"
                            onClick={() => cancelMutation.mutate(patch.id)}
                          >
                            <XCircle className="h-3.5 w-3.5" />
                            Cancel
                          </Button>
                        )}
                      </PermissionGate>
                    </div>
                  </td>
                </tr>
              ))}
              {(patchesQuery.data ?? []).length === 0 && (
                <tr>
                  <td
                    colSpan={7}
                    className="py-6 text-center text-xs text-muted-foreground"
                  >
                    No OTA patches deployed yet.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </Card>
      )}

      {/* E. ANALYTICS */}
      {tab === 'analytics' && (
        <div className="space-y-4">
          {analyticsQuery.isLoading ? (
            <LoadingState />
          ) : (
            analyticsQuery.data && (
              <>
                <Card className="p-4 text-xs text-muted-foreground">
                  {analyticsQuery.data.metricsDisclaimer}
                </Card>
                <div className="grid gap-4 md:grid-cols-2">
                  <Card className="p-4 space-y-2">
                    <h3 className="text-sm font-semibold">
                      Client Telemetry by Event Type
                    </h3>
                    {analyticsQuery.data.telemetryByEventType.map((row) => (
                      <div
                        key={row.eventType}
                        className="flex justify-between text-xs"
                      >
                        <span className="font-mono">{row.eventType}</span>
                        <span className="font-bold">{row._count._all}</span>
                      </div>
                    ))}
                  </Card>
                  <Card className="p-4 space-y-2">
                    <h3 className="text-sm font-semibold">
                      Platform &amp; Version Distribution
                    </h3>
                    {analyticsQuery.data.versionDistribution.map((row, i) => (
                      <div key={i} className="flex justify-between text-xs">
                        <span className="font-mono">
                          {row.platform} v{row.appVersion} (patch{' '}
                          {row.patchNumber ?? 0})
                        </span>
                        <span className="font-bold">{row._count._all}</span>
                      </div>
                    ))}
                  </Card>
                </div>
              </>
            )
          )}
        </div>
      )}

      {/* Register Release Modal */}
      <Modal
        open={showRegisterModal}
        onClose={() => setShowRegisterModal(false)}
        title="Register Shorebird Release"
      >
        <div className="space-y-3">
          <div className="grid grid-cols-2 gap-3">
            <select
              className="rounded-md border bg-background px-3 py-2 text-sm"
              value={relForm.platform}
              onChange={(e) =>
                setRelForm({
                  ...relForm,
                  platform: e.target.value as OtaPlatform,
                })
              }
            >
              <option value="ANDROID">ANDROID</option>
              <option value="IOS">IOS</option>
            </select>
            <Input
              value={relForm.channel}
              onChange={(e) =>
                setRelForm({ ...relForm, channel: e.target.value })
              }
              placeholder="production"
            />
          </div>
          <div className="grid grid-cols-2 gap-3">
            <Input
              value={relForm.version}
              onChange={(e) =>
                setRelForm({ ...relForm, version: e.target.value })
              }
              placeholder="1.0.0"
            />
            <Input
              type="number"
              value={relForm.buildNumber}
              onChange={(e) =>
                setRelForm({
                  ...relForm,
                  buildNumber: Number(e.target.value) || 1,
                })
              }
              placeholder="1"
            />
          </div>
          <Input
            value={relForm.shorebirdReleaseId}
            onChange={(e) =>
              setRelForm({ ...relForm, shorebirdReleaseId: e.target.value })
            }
            placeholder="Shorebird Release ID"
          />
          <Input
            value={relForm.shorebirdAppId}
            onChange={(e) =>
              setRelForm({ ...relForm, shorebirdAppId: e.target.value })
            }
            placeholder="Shorebird App ID"
          />
          <Input
            value={relForm.gitCommitSha}
            onChange={(e) =>
              setRelForm({ ...relForm, gitCommitSha: e.target.value })
            }
            placeholder="Git Commit SHA"
          />
          <div className="flex justify-end gap-2 pt-2">
            <Button
              variant="outline"
              onClick={() => setShowRegisterModal(false)}
            >
              Cancel
            </Button>
            <Button
              disabled={registerReleaseMutation.isPending}
              onClick={() => registerReleaseMutation.mutate()}
            >
              Save Release
            </Button>
          </div>
        </div>
      </Modal>

      {/* Logs Modal */}
      <Modal
        open={logsPatch !== null}
        onClose={() => setLogsPatch(null)}
        title="CI/CD Deployment & Rollback Logs"
      >
        {logsPatch && (
          <div className="space-y-3">
            {logsPatch.errorMessage && (
              <div className="rounded bg-destructive/10 p-2 text-xs text-destructive">
                {logsPatch.errorMessage}
              </div>
            )}
            <pre className="max-h-72 overflow-auto rounded bg-muted p-3 text-xs">
              {logsPatch.deploymentLogs || 'No deployment logs recorded yet.'}
            </pre>
            {logsPatch.rollbackLogs && (
              <pre className="max-h-48 overflow-auto rounded bg-muted p-3 text-xs">
                {logsPatch.rollbackLogs}
              </pre>
            )}
          </div>
        )}
      </Modal>

      {/* Rollback Confirmation Modal */}
      <Modal
        open={rollbackTarget !== null}
        onClose={() => setRollbackTarget(null)}
        title="Confirm Shorebird Patch Rollback"
      >
        <div className="space-y-3">
          <p className="text-sm text-muted-foreground">
            This will trigger CI/CD to execute Shorebird rollback for patch{' '}
            <span className="font-mono font-bold">
              #{rollbackTarget?.patchNumber}
            </span>
            . Status will only become ROLLED_BACK after Shorebird confirms.
          </p>
          <Textarea
            rows={2}
            value={rollbackReason}
            onChange={(e) => setRollbackReason(e.target.value)}
            placeholder="Reason for rollback (required)"
          />
          <div className="flex justify-end gap-2">
            <Button
              variant="outline"
              onClick={() => setRollbackTarget(null)}
            >
              Cancel
            </Button>
            <Button
              variant="destructive"
              disabled={
                rollbackReason.trim().length < 3 || rollbackMutation.isPending
              }
              onClick={() => rollbackMutation.mutate()}
            >
              Confirm Rollback
            </Button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
