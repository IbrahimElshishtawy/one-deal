import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  ArrowDown,
  ArrowUp,
  Eye,
  EyeOff,
  GripVertical,
  History,
  Pencil,
  Plus,
  Rocket,
  RotateCcw,
  Trash2,
} from 'lucide-react';
import {
  Button,
  Card,
  ConfirmDialog,
  EmptyState,
  ErrorState,
  Input,
  LoadingState,
  Modal,
  StatusBadge,
} from '../../components/ui';
import { useToast } from '../../components/ToastContext';
import { useAuth } from '../../core/auth/AuthContext';
import { PermissionGate } from '../../core/auth/PermissionGate';
import { useI18n } from '../../core/i18n/I18nContext';
import {
  welcomeScreenApi,
  type CreateWelcomeComponentPayload,
  type UpdateWelcomeComponentPayload,
  type WelcomeComponent,
} from './welcomeScreenApi';
import { WelcomeComponentEditor } from './WelcomeComponentEditor';
import { WelcomeScreenPreview } from './WelcomeScreenPreview';

const QUERY_KEY = ['welcome-screen-admin'] as const;
const VERSIONS_KEY = ['welcome-screen-versions'] as const;

export function WelcomeScreenPage() {
  const { locale } = useI18n();
  const { notify } = useToast();
  const { hasPermission } = useAuth();
  const qc = useQueryClient();

  const canUpdate = hasPermission('mobile_config.update');
  const canPublish = hasPermission('mobile_config.publish');

  const [previewLocale, setPreviewLocale] = useState<'ar' | 'en'>(locale);
  const [editorOpen, setEditorOpen] = useState(false);
  const [editingComponent, setEditingComponent] =
    useState<WelcomeComponent | null>(null);
  const [deleteTarget, setDeleteTarget] = useState<WelcomeComponent | null>(
    null,
  );
  const [publishModalOpen, setPublishModalOpen] = useState(false);
  const [changeNote, setChangeNote] = useState('');
  const [versionsOpen, setVersionsOpen] = useState(false);
  const [fullPreviewOpen, setFullPreviewOpen] = useState(false);
  const [dragId, setDragId] = useState<string | null>(null);

  const screenQuery = useQuery({
    queryKey: QUERY_KEY,
    queryFn: ({ signal }) => welcomeScreenApi.getAdminScreen(signal),
  });

  const versionsQuery = useQuery({
    queryKey: VERSIONS_KEY,
    enabled: versionsOpen,
    queryFn: ({ signal }) => welcomeScreenApi.listVersions(signal),
  });

  const refreshAll = () => {
    qc.invalidateQueries({ queryKey: QUERY_KEY });
    qc.invalidateQueries({ queryKey: VERSIONS_KEY });
  };

  const createMutation = useMutation({
    mutationFn: (payload: CreateWelcomeComponentPayload) =>
      welcomeScreenApi.createComponent(payload),
    onSuccess: () => {
      refreshAll();
      setEditorOpen(false);
      notify('Welcome component created in draft.', 'success');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  const updateMutation = useMutation({
    mutationFn: async ({
      id,
      payload,
      media,
    }: {
      id: string;
      payload: UpdateWelcomeComponentPayload;
      media?: {
        url: string;
        storageKey?: string | null;
        altAr?: string;
        altEn?: string;
      } | null;
    }) => {
      const updated = await welcomeScreenApi.updateComponent(id, payload);
      if (media?.url) {
        await welcomeScreenApi.attachMedia(id, {
          slot: 'primary',
          url: media.url,
          storageKey: media.storageKey,
          altAr: media.altAr,
          altEn: media.altEn,
          replaceSlot: true,
        });
      }
      return updated;
    },
    onSuccess: () => {
      refreshAll();
      setEditorOpen(false);
      setEditingComponent(null);
      notify('Welcome component updated.', 'success');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  const deleteMutation = useMutation({
    mutationFn: (id: string) => welcomeScreenApi.deleteComponent(id),
    onSuccess: () => {
      refreshAll();
      setDeleteTarget(null);
      notify('Component deleted from draft.', 'success');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  const reorderMutation = useMutation({
    mutationFn: (ids: string[]) => welcomeScreenApi.reorderComponents(ids),
    onSuccess: () => {
      refreshAll();
      notify('Component order updated.', 'success');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  const publishMutation = useMutation({
    mutationFn: (note: string) =>
      welcomeScreenApi.publish(note.trim() || undefined),
    onSuccess: (res) => {
      refreshAll();
      setPublishModalOpen(false);
      setChangeNote('');
      notify(`Welcome Screen v${res.version} published live!`, 'success');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  const rollbackMutation = useMutation({
    mutationFn: (versionId: string) => welcomeScreenApi.rollback(versionId),
    onSuccess: (res) => {
      refreshAll();
      setVersionsOpen(false);
      notify(`Rolled back to live version v${res.version}.`, 'success');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  if (screenQuery.isLoading) return <LoadingState />;
  if (screenQuery.isError) {
    return (
      <ErrorState
        message={
          screenQuery.error instanceof Error
            ? screenQuery.error.message
            : 'Failed to load Welcome Screen'
        }
        onRetry={() => screenQuery.refetch()}
      />
    );
  }

  const data = screenQuery.data!;
  const components = data.components;

  const moveComponent = (index: number, direction: -1 | 1) => {
    const target = index + direction;
    if (target < 0 || target >= components.length) return;
    const ids = components.map((c) => c.id);
    const [removed] = ids.splice(index, 1);
    ids.splice(target, 0, removed);
    reorderMutation.mutate(ids);
  };

  const handleDrop = (targetId: string) => {
    if (!dragId || dragId === targetId) return;
    const ids = components.map((c) => c.id);
    const fromIdx = ids.indexOf(dragId);
    const toIdx = ids.indexOf(targetId);
    if (fromIdx === -1 || toIdx === -1) return;
    const [removed] = ids.splice(fromIdx, 1);
    ids.splice(toIdx, 0, removed);
    setDragId(null);
    reorderMutation.mutate(ids);
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight">
            {locale === 'ar'
              ? 'إدارة الشاشة الترحيبية'
              : 'Welcome Screen Management'}
          </h1>
          <p className="text-sm text-muted-foreground">
            {locale === 'ar'
              ? 'إدارة مستقلة لكل مكون في الشاشة الترحيبية مع المعاينة والنشر الذري.'
              : 'Independently manage, reorder, preview, and publish Welcome Screen components.'}
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <Button
            variant="outline"
            size="sm"
            onClick={() => setFullPreviewOpen(true)}
          >
            <Eye className="me-1.5 h-4 w-4" />
            Preview Screen
          </Button>
          <Button
            variant="outline"
            size="sm"
            onClick={() => setVersionsOpen(true)}
          >
            <History className="me-1.5 h-4 w-4" />
            Versions
          </Button>
          <PermissionGate permission="mobile_config.update">
            <Button
              variant="secondary"
              size="sm"
              onClick={() => {
                setEditingComponent(null);
                setEditorOpen(true);
              }}
            >
              <Plus className="me-1.5 h-4 w-4" />
              Add Component
            </Button>
          </PermissionGate>
          <PermissionGate permission="mobile_config.publish">
            <Button
              size="sm"
              onClick={() => setPublishModalOpen(true)}
              disabled={publishMutation.isPending}
            >
              <Rocket className="me-1.5 h-4 w-4" />
              Publish Changes
            </Button>
          </PermissionGate>
        </div>
      </div>

      {/* Publication Status Summary */}
      <Card className="flex flex-wrap items-center justify-between gap-4 p-4">
        <div className="flex flex-wrap items-center gap-3">
          <StatusBadge
            status={data.hasUnpublishedChanges ? 'draft' : 'published'}
          />
          <span className="text-sm font-medium">
            Draft v{data.draft.version}
          </span>
          <span className="text-xs text-muted-foreground">
            {data.published
              ? `Live Published: v${data.published.version} (${data.published.componentCount} components)`
              : 'Not yet published'}
          </span>
        </div>
        <div className="flex items-center gap-2 text-xs">
          <span className="text-muted-foreground">Preview Language:</span>
          <Button
            size="sm"
            variant={previewLocale === 'en' ? 'primary' : 'outline'}
            onClick={() => setPreviewLocale('en')}
          >
            EN
          </Button>
          <Button
            size="sm"
            variant={previewLocale === 'ar' ? 'primary' : 'outline'}
            onClick={() => setPreviewLocale('ar')}
          >
            AR
          </Button>
        </div>
      </Card>

      <div className="grid gap-6 xl:grid-cols-3">
        {/* Independent Components List */}
        <div className="space-y-3 xl:col-span-2">
          {components.length === 0 ? (
            <EmptyState
              title="No Welcome Screen Components"
              description="Add your first component to build the mobile Welcome Screen."
            />
          ) : (
            components.map((comp, idx) => (
              <div
                key={comp.id}
                draggable={canUpdate}
                onDragStart={() => setDragId(comp.id)}
                onDragOver={(e: React.DragEvent<HTMLDivElement>) =>
                  e.preventDefault()
                }
                onDrop={() => handleDrop(comp.id)}
              >
                <Card className="flex flex-wrap items-center justify-between gap-3 p-4 transition-colors hover:border-primary/40">
                <div className="flex min-w-0 items-center gap-3">
                  {canUpdate && (
                    <GripVertical className="h-4 w-4 shrink-0 cursor-grab text-muted-foreground" />
                  )}
                  {comp.media?.[0]?.url && (
                    <img
                      src={comp.media[0].url}
                      alt={comp.titleEn ?? comp.stableKey}
                      className="h-12 w-16 shrink-0 rounded-md border object-cover"
                    />
                  )}
                  <div className="min-w-0">
                    <div className="flex flex-wrap items-center gap-2">
                      <span className="rounded bg-primary/10 px-2 py-0.5 text-[11px] font-semibold text-primary">
                        {comp.type}
                      </span>
                      <span className="truncate text-sm font-semibold">
                        {previewLocale === 'ar'
                          ? comp.titleAr || comp.titleEn || comp.stableKey
                          : comp.titleEn || comp.titleAr || comp.stableKey}
                      </span>
                      <StatusBadge
                        status={comp.isEnabled ? 'active' : 'inactive'}
                      />
                      {!comp.isVisible && (
                        <span className="rounded bg-muted px-1.5 py-0.5 text-[10px] text-muted-foreground">
                          Hidden
                        </span>
                      )}
                    </div>
                    <p className="mt-0.5 truncate text-xs text-muted-foreground">
                      Key: <code>{comp.stableKey}</code> · Order #{idx + 1} ·
                      Rev {comp.revision}
                      {comp.navigationTarget
                        ? ` · Target: ${comp.navigationTarget}`
                        : ''}
                    </p>
                  </div>
                </div>

                <div className="flex items-center gap-1.5">
                  {canUpdate && (
                    <>
                      <Button
                        size="sm"
                        variant="ghost"
                        aria-label="Move up"
                        disabled={idx === 0 || reorderMutation.isPending}
                        onClick={() => moveComponent(idx, -1)}
                      >
                        <ArrowUp className="h-4 w-4" />
                      </Button>
                      <Button
                        size="sm"
                        variant="ghost"
                        aria-label="Move down"
                        disabled={
                          idx === components.length - 1 ||
                          reorderMutation.isPending
                        }
                        onClick={() => moveComponent(idx, 1)}
                      >
                        <ArrowDown className="h-4 w-4" />
                      </Button>
                      <Button
                        size="sm"
                        variant="outline"
                        aria-label={
                          comp.isEnabled
                            ? 'Disable component'
                            : 'Enable component'
                        }
                        onClick={() =>
                          updateMutation.mutate({
                            id: comp.id,
                            payload: {
                              isEnabled: !comp.isEnabled,
                              expectedRevision: comp.revision,
                            },
                          })
                        }
                      >
                        {comp.isEnabled ? (
                          <Eye className="h-4 w-4" />
                        ) : (
                          <EyeOff className="h-4 w-4" />
                        )}
                      </Button>
                      <Button
                        size="sm"
                        variant="outline"
                        onClick={() => {
                          setEditingComponent(comp);
                          setEditorOpen(true);
                        }}
                      >
                        <Pencil className="me-1 h-3.5 w-3.5" />
                        Edit
                      </Button>
                      <Button
                        size="sm"
                        variant="destructive"
                        aria-label="Delete component"
                        onClick={() => setDeleteTarget(comp)}
                      >
                        <Trash2 className="h-4 w-4" />
                      </Button>
                    </>
                  )}
                </div>
              </Card>
              </div>
            ))
          )}
        </div>

        {/* Live Side-by-Side Mobile Preview */}
        <Card className="p-4">
          <WelcomeScreenPreview
            components={components}
            locale={previewLocale}
            title={`Live Draft Preview (${previewLocale.toUpperCase()})`}
          />
        </Card>
      </div>

      {/* Independent Component Editor */}
      <WelcomeComponentEditor
        open={editorOpen}
        component={editingComponent}
        locale={previewLocale}
        saving={createMutation.isPending || updateMutation.isPending}
        onClose={() => {
          setEditorOpen(false);
          setEditingComponent(null);
        }}
        onSave={async (payload, media) => {
          if (editingComponent) {
            await updateMutation.mutateAsync({
              id: editingComponent.id,
              payload: payload as UpdateWelcomeComponentPayload,
              media,
            });
          } else {
            await createMutation.mutateAsync(
              payload as CreateWelcomeComponentPayload,
            );
          }
        }}
      />

      {/* Delete Confirmation */}
      <ConfirmDialog
        open={Boolean(deleteTarget)}
        title="Delete Welcome Component"
        description={`Are you sure you want to remove "${deleteTarget?.stableKey}" from the draft Welcome Screen?`}
        confirmLabel="Delete"
        destructive
        loading={deleteMutation.isPending}
        onClose={() => setDeleteTarget(null)}
        onConfirm={() => {
          if (deleteTarget) deleteMutation.mutate(deleteTarget.id);
        }}
      />

      {/* Publish Confirmation Modal */}
      <Modal
        open={publishModalOpen}
        onClose={() => setPublishModalOpen(false)}
        title="Publish Welcome Screen"
      >
        <div className="space-y-4">
          <p className="text-sm text-muted-foreground">
            Publishing atomically promotes Draft v{data.draft.version} to live
            mobile clients and invalidates cached versions.
          </p>
          <div>
            <label className="mb-1 block text-xs font-semibold">
              Release Note (optional)
            </label>
            <Input
              value={changeNote}
              onChange={(e) => setChangeNote(e.target.value)}
              placeholder="e.g. Updated Ramadan hero banner and guest CTA"
            />
          </div>
          <div className="flex justify-end gap-2">
            <Button
              variant="outline"
              onClick={() => setPublishModalOpen(false)}
            >
              Cancel
            </Button>
            <Button
              disabled={publishMutation.isPending || !canPublish}
              onClick={() => publishMutation.mutate(changeNote)}
            >
              {publishMutation.isPending ? 'Publishing...' : 'Publish Now'}
            </Button>
          </div>
        </div>
      </Modal>

      {/* Full Screen Preview Modal */}
      <Modal
        open={fullPreviewOpen}
        onClose={() => setFullPreviewOpen(false)}
        title="Welcome Screen Full Preview"
      >
        <WelcomeScreenPreview
          components={components}
          locale={previewLocale}
          title={`Draft v${data.draft.version} (${previewLocale.toUpperCase()})`}
        />
      </Modal>

      {/* Version History Modal */}
      <Modal
        open={versionsOpen}
        onClose={() => setVersionsOpen(false)}
        title="Welcome Screen Version History"
        maxWidth="max-w-2xl"
      >
        {versionsQuery.isLoading ? (
          <LoadingState />
        ) : (
          <div className="space-y-2.5">
            {(versionsQuery.data ?? []).map((v) => (
              <div
                key={v.id}
                className="flex items-center justify-between rounded-lg border p-3"
              >
                <div>
                  <div className="flex items-center gap-2">
                    <span className="text-sm font-semibold">v{v.version}</span>
                    <StatusBadge status={v.status.toLowerCase()} />
                    <span className="text-xs text-muted-foreground">
                      {v.componentCount} components
                    </span>
                  </div>
                  <p className="text-xs text-muted-foreground">
                    {v.changeNote || 'No release note'}
                  </p>
                </div>
                {canPublish && v.status !== 'PUBLISHED' && (
                  <Button
                    size="sm"
                    variant="outline"
                    disabled={rollbackMutation.isPending}
                    onClick={() => rollbackMutation.mutate(v.id)}
                  >
                    <RotateCcw className="me-1 h-3.5 w-3.5" />
                    Rollback
                  </Button>
                )}
              </div>
            ))}
          </div>
        )}
      </Modal>
    </div>
  );
}
