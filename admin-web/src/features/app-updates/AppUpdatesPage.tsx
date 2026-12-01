import React, { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  AlertTriangle,
  CheckCircle2,
  Download,
  Eye,
  Save,
  ShieldAlert,
  Smartphone,
  Wrench,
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

type AppPlatform = 'android' | 'ios';

export interface AppUpdatePolicy {
  platform: AppPlatform;
  latestVersion: string;
  minimumRequiredVersion: string;
  latestBuildNumber: number;
  minimumRequiredBuildNumber: number;
  forceUpdate: boolean;
  updateEnabled: boolean;
  updateTitle: string;
  updateMessage: string;
  androidStoreUrl: string;
  iosStoreUrl: string;
  releaseNotes: string;
  maintenanceMode: boolean;
  maintenanceMessage: string;
  updatedAt: string;
  updatedByStaffId?: string | null;
}

const SEMVER_REGEX = /^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)$/;

function compareSemver(a: string, b: string): number {
  const pa = a.split('.').map(Number);
  const pb = b.split('.').map(Number);
  for (let i = 0; i < 3; i++) {
    if (pa[i] !== pb[i]) return pa[i] > pb[i] ? 1 : -1;
  }
  return 0;
}

export function AppUpdatesPage() {
  const { t } = useI18n();
  const qc = useQueryClient();

  const [activePlatform, setActivePlatform] = useState<AppPlatform>('android');
  const [form, setForm] = useState<AppUpdatePolicy | null>(null);
  const [errMsg, setErrMsg] = useState<string | null>(null);
  const [successMsg, setSuccessMsg] = useState<string | null>(null);
  const [previewMode, setPreviewMode] = useState<
    'optional' | 'mandatory' | 'maintenance' | null
  >(null);

  const query = useQuery({
    queryKey: ['admin-app-updates'],
    queryFn: ({ signal }) =>
      apiClient.get<Record<AppPlatform, AppUpdatePolicy>>(
        '/admin/app-updates',
        undefined,
        { signal },
      ),
  });

  useEffect(() => {
    if (query.data?.[activePlatform]) {
      setForm({ ...query.data[activePlatform] });
      setErrMsg(null);
      setSuccessMsg(null);
    }
  }, [query.data, activePlatform]);

  const saveMutation = useMutation({
    mutationFn: (payload: AppUpdatePolicy) => {
      if (!SEMVER_REGEX.test(payload.latestVersion.trim())) {
        throw new Error('Latest version must follow MAJOR.MINOR.PATCH (e.g. 1.2.0)');
      }
      if (!SEMVER_REGEX.test(payload.minimumRequiredVersion.trim())) {
        throw new Error(
          'Minimum required version must follow MAJOR.MINOR.PATCH (e.g. 1.0.0)',
        );
      }
      const verCmp = compareSemver(
        payload.latestVersion.trim(),
        payload.minimumRequiredVersion.trim(),
      );
      if (
        verCmp < 0 ||
        (verCmp === 0 &&
          payload.latestBuildNumber < payload.minimumRequiredBuildNumber)
      ) {
        throw new Error(
          'Latest version/build cannot be lower than minimum required version/build',
        );
      }
      for (const [label, url] of [
        ['Android Store URL', payload.androidStoreUrl],
        ['iOS Store URL', payload.iosStoreUrl],
      ] as const) {
        if (url.trim() && !url.trim().startsWith('https://')) {
          throw new Error(`${label} must start with https://`);
        }
      }

      return apiClient.put<AppUpdatePolicy>(
        `/admin/app-updates/${activePlatform}`,
        {
          latestVersion: payload.latestVersion.trim(),
          minimumRequiredVersion: payload.minimumRequiredVersion.trim(),
          latestBuildNumber: Number(payload.latestBuildNumber),
          minimumRequiredBuildNumber: Number(payload.minimumRequiredBuildNumber),
          forceUpdate: payload.forceUpdate,
          updateEnabled: payload.updateEnabled,
          updateTitle: payload.updateTitle.trim(),
          updateMessage: payload.updateMessage.trim(),
          androidStoreUrl: payload.androidStoreUrl.trim(),
          iosStoreUrl: payload.iosStoreUrl.trim(),
          releaseNotes: payload.releaseNotes.trim(),
          maintenanceMode: payload.maintenanceMode,
          maintenanceMessage: payload.maintenanceMessage.trim(),
        },
      );
    },
    onSuccess: (updated) => {
      setErrMsg(null);
      setSuccessMsg(`Published ${activePlatform.toUpperCase()} update policy.`);
      setForm(updated);
      void qc.invalidateQueries({ queryKey: ['admin-app-updates'] });
    },
    onError: (err) => {
      setSuccessMsg(null);
      setErrMsg(
        err instanceof ApiClientError || err instanceof Error
          ? err.message
          : 'Failed to publish update policy',
      );
    },
  });

  if (query.isLoading || !form) return <LoadingState />;

  const androidPolicy = query.data?.android;
  const iosPolicy = query.data?.ios;

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h2 className="text-2xl font-bold">{t.nav.appUpdates}</h2>
          <p className="text-xs text-muted-foreground">
            Remotely control Android &amp; iOS app versions, mandatory updates, and
            maintenance mode without redeploying.
          </p>
        </div>
        <div className="flex items-center gap-2">
          <Button
            variant="outline"
            onClick={() =>
              setPreviewMode(
                form.maintenanceMode
                  ? 'maintenance'
                  : form.forceUpdate
                    ? 'mandatory'
                    : 'optional',
              )
            }
          >
            <Eye className="h-4 w-4" />
            Preview Dialog
          </Button>
          <PermissionGate permission="settings.update">
            <Button
              disabled={saveMutation.isPending}
              onClick={() => saveMutation.mutate(form)}
            >
              <Save className="h-4 w-4" />
              {saveMutation.isPending ? 'Publishing...' : 'Save & Publish'}
            </Button>
          </PermissionGate>
        </div>
      </div>

      {/* Platform Status Overview */}
      <div className="grid gap-4 md:grid-cols-2">
        {[
          {
            key: 'android' as const,
            label: 'Android (Google Play)',
            bundleId: 'com.example.market_space',
            policy: androidPolicy,
          },
          {
            key: 'ios' as const,
            label: 'iOS (App Store)',
            bundleId: 'com.example.marketSpace',
            policy: iosPolicy,
          },
        ].map((item) => (
          <button
            key={item.key}
            type="button"
            className="text-left"
            onClick={() => setActivePlatform(item.key)}
          >
            <Card
              className={`p-4 transition-colors ${
                activePlatform === item.key
                  ? 'border-primary ring-1 ring-primary'
                  : 'hover:border-muted-foreground/40'
              }`}
            >
              <div className="flex items-start justify-between gap-2">
                <div className="flex items-center gap-2">
                  <Smartphone className="h-5 w-5 text-primary" />
                  <div>
                    <h3 className="text-sm font-semibold">{item.label}</h3>
                    <p className="font-mono text-xs text-muted-foreground">
                      {item.bundleId}
                    </p>
                  </div>
                </div>
                <div className="flex flex-wrap gap-1">
                  {item.policy?.maintenanceMode ? (
                    <span className="rounded-full bg-destructive/15 px-2 py-0.5 text-xs font-medium text-destructive">
                      Maintenance
                    </span>
                  ) : item.policy?.forceUpdate ? (
                    <span className="rounded-full bg-amber-500/15 px-2 py-0.5 text-xs font-medium text-amber-600 dark:text-amber-400">
                      Force Update
                    </span>
                  ) : item.policy?.updateEnabled ? (
                    <span className="rounded-full bg-emerald-500/15 px-2 py-0.5 text-xs font-medium text-emerald-600 dark:text-emerald-400">
                      Active
                    </span>
                  ) : (
                    <span className="rounded-full bg-muted px-2 py-0.5 text-xs font-medium text-muted-foreground">
                      Disabled
                    </span>
                  )}
                </div>
              </div>
              {item.policy && (
                <div className="mt-3 grid grid-cols-2 gap-2 text-xs">
                  <div className="rounded bg-muted/50 p-2">
                    <span className="text-muted-foreground">Latest:</span>{' '}
                    <span className="font-mono font-semibold">
                      {item.policy.latestVersion} ({item.policy.latestBuildNumber})
                    </span>
                  </div>
                  <div className="rounded bg-muted/50 p-2">
                    <span className="text-muted-foreground">Minimum:</span>{' '}
                    <span className="font-mono font-semibold">
                      {item.policy.minimumRequiredVersion} (
                      {item.policy.minimumRequiredBuildNumber})
                    </span>
                  </div>
                </div>
              )}
            </Card>
          </button>
        ))}
      </div>

      {errMsg && (
        <div className="flex items-center gap-2 rounded-md border border-destructive/40 bg-destructive/10 p-3 text-sm text-destructive">
          <AlertTriangle className="h-4 w-4 shrink-0" />
          <span>{errMsg}</span>
        </div>
      )}

      {successMsg && (
        <div className="flex items-center gap-2 rounded-md border border-emerald-500/40 bg-emerald-500/10 p-3 text-sm text-emerald-700 dark:text-emerald-300">
          <CheckCircle2 className="h-4 w-4 shrink-0" />
          <span>{successMsg}</span>
        </div>
      )}

      {/* Policy Editor */}
      <Card className="space-y-5 p-5">
        <div className="flex items-center justify-between border-b pb-3">
          <h3 className="text-base font-semibold">
            {activePlatform === 'android' ? 'Android' : 'iOS'} Update Policy
            Configuration
          </h3>
          <span className="text-xs text-muted-foreground">
            Last updated:{' '}
            {form.updatedAt && form.updatedAt !== new Date(0).toISOString()
              ? new Date(form.updatedAt).toLocaleString()
              : 'Default (not yet published)'}
          </span>
        </div>

        <div className="grid gap-4 md:grid-cols-2">
          <div className="space-y-1.5">
            <label className="text-xs font-medium">Latest Version (Semver)</label>
            <Input
              value={form.latestVersion}
              onChange={(e) =>
                setForm({ ...form, latestVersion: e.target.value })
              }
              placeholder="1.2.0"
            />
          </div>
          <div className="space-y-1.5">
            <label className="text-xs font-medium">Latest Build Number</label>
            <Input
              type="number"
              min={1}
              value={form.latestBuildNumber}
              onChange={(e) =>
                setForm({
                  ...form,
                  latestBuildNumber: Number(e.target.value) || 1,
                })
              }
            />
          </div>

          <div className="space-y-1.5">
            <label className="text-xs font-medium">
              Minimum Required Version (Semver)
            </label>
            <Input
              value={form.minimumRequiredVersion}
              onChange={(e) =>
                setForm({ ...form, minimumRequiredVersion: e.target.value })
              }
              placeholder="1.0.0"
            />
          </div>
          <div className="space-y-1.5">
            <label className="text-xs font-medium">
              Minimum Required Build Number
            </label>
            <Input
              type="number"
              min={1}
              value={form.minimumRequiredBuildNumber}
              onChange={(e) =>
                setForm({
                  ...form,
                  minimumRequiredBuildNumber: Number(e.target.value) || 1,
                })
              }
            />
          </div>
        </div>

        <div className="grid gap-4 md:grid-cols-3">
          <label className="flex items-center gap-2 rounded-md border p-3 text-sm">
            <input
              type="checkbox"
              checked={form.updateEnabled}
              onChange={(e) =>
                setForm({ ...form, updateEnabled: e.target.checked })
              }
            />
            <span>Update Checks Enabled</span>
          </label>
          <label className="flex items-center gap-2 rounded-md border p-3 text-sm">
            <input
              type="checkbox"
              checked={form.forceUpdate}
              onChange={(e) =>
                setForm({ ...form, forceUpdate: e.target.checked })
              }
            />
            <span>Force Update (Mandatory)</span>
          </label>
          <label className="flex items-center gap-2 rounded-md border border-amber-500/40 bg-amber-500/5 p-3 text-sm">
            <input
              type="checkbox"
              checked={form.maintenanceMode}
              onChange={(e) =>
                setForm({ ...form, maintenanceMode: e.target.checked })
              }
            />
            <span>Maintenance Mode (Mobile)</span>
          </label>
        </div>

        <div className="grid gap-4 md:grid-cols-2">
          <div className="space-y-1.5">
            <label className="text-xs font-medium">Update Title</label>
            <Input
              value={form.updateTitle}
              onChange={(e) => setForm({ ...form, updateTitle: e.target.value })}
              placeholder="New Update Available"
            />
          </div>
          <div className="space-y-1.5">
            <label className="text-xs font-medium">
              {activePlatform === 'android'
                ? 'Android Play Store URL'
                : 'iOS App Store URL'}
            </label>
            <Input
              value={
                activePlatform === 'android'
                  ? form.androidStoreUrl
                  : form.iosStoreUrl
              }
              onChange={(e) =>
                setForm(
                  activePlatform === 'android'
                    ? { ...form, androidStoreUrl: e.target.value }
                    : { ...form, iosStoreUrl: e.target.value },
                )
              }
              placeholder={
                activePlatform === 'android'
                  ? 'https://play.google.com/store/apps/details?id=com.example.market_space'
                  : 'https://apps.apple.com/app/id000000000'
              }
            />
          </div>
        </div>

        <div className="space-y-1.5">
          <label className="text-xs font-medium">Update Message</label>
          <Textarea
            rows={2}
            value={form.updateMessage}
            onChange={(e) => setForm({ ...form, updateMessage: e.target.value })}
          />
        </div>

        <div className="space-y-1.5">
          <label className="text-xs font-medium">Release Notes</label>
          <Textarea
            rows={3}
            value={form.releaseNotes}
            onChange={(e) => setForm({ ...form, releaseNotes: e.target.value })}
            placeholder="- Improved performance&#10;- Bug fixes"
          />
        </div>

        <div className="space-y-1.5">
          <label className="text-xs font-medium">Maintenance Message</label>
          <Textarea
            rows={2}
            value={form.maintenanceMessage}
            onChange={(e) =>
              setForm({ ...form, maintenanceMessage: e.target.value })
            }
          />
        </div>
      </Card>

      {/* Live Preview Modal */}
      <Modal
        open={previewMode !== null}
        onClose={() => setPreviewMode(null)}
        title="Mobile Update Prompt Preview"
      >
        <div className="space-y-4">
          <div className="flex gap-2">
            {(['optional', 'mandatory', 'maintenance'] as const).map((mode) => (
              <Button
                key={mode}
                size="sm"
                variant={previewMode === mode ? 'primary' : 'outline'}
                onClick={() => setPreviewMode(mode)}
              >
                {mode === 'optional'
                  ? 'Optional Dialog'
                  : mode === 'mandatory'
                    ? 'Mandatory Screen'
                    : 'Maintenance Screen'}
              </Button>
            ))}
          </div>

          <div className="mx-auto max-w-sm rounded-2xl border bg-background p-6 shadow-lg">
            <div className="mb-3 flex items-center gap-2">
              {previewMode === 'maintenance' ? (
                <Wrench className="h-6 w-6 text-amber-500" />
              ) : previewMode === 'mandatory' ? (
                <ShieldAlert className="h-6 w-6 text-destructive" />
              ) : (
                <Download className="h-6 w-6 text-primary" />
              )}
              <h4 className="text-base font-bold">
                {previewMode === 'maintenance'
                  ? 'Scheduled Maintenance'
                  : form.updateTitle || 'Update Available'}
              </h4>
            </div>
            <p className="text-sm text-muted-foreground">
              {previewMode === 'maintenance'
                ? form.maintenanceMessage
                : form.updateMessage}
            </p>
            {previewMode !== 'maintenance' && form.releaseNotes && (
              <div className="mt-3 rounded-lg bg-muted/60 p-3 text-xs whitespace-pre-line">
                {form.releaseNotes}
              </div>
            )}
            <div className="mt-5 flex justify-end gap-2">
              {previewMode === 'optional' && (
                <Button variant="outline" size="sm">
                  Later
                </Button>
              )}
              {previewMode !== 'maintenance' && (
                <Button size="sm">Update Now</Button>
              )}
            </div>
          </div>
        </div>
      </Modal>
    </div>
  );
}
