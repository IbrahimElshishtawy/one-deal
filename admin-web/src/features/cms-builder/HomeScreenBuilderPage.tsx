import React, { useEffect, useMemo, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  Eye,
  GripVertical,
  Layers,
  Plus,
  Power,
  Rocket,
  RotateCcw,
  Save,
  Trash2,
} from 'lucide-react';
import { apiClient } from '../../core/api/client';
import { PermissionGate } from '../../core/auth/PermissionGate';
import {
  Button,
  Card,
  ConfirmDialog,
  ErrorState,
  Input,
  LoadingState,
  Modal,
  Select,
  StatusBadge,
} from '../../components/ui';
import { useToast } from '../../components/ToastContext';

interface WidgetDefinition {
  key: string;
  nameAr: string;
  nameEn: string;
  descriptionAr: string;
  descriptionEn: string;
  category: string;
  supportedLayouts: string[];
  defaultSettings: Record<string, unknown>;
  isSystem: boolean;
  allowMultiple: boolean;
}

interface HomeWidgetConfig {
  id: string;
  widgetKey: string;
  titleAr: string;
  titleEn: string;
  subtitleAr: string | null;
  subtitleEn: string | null;
  sortOrder: number;
  isEnabled: boolean;
  layout: string;
  itemLimit: number;
  audience: string;
  settings: Record<string, unknown>;
  startsAt: string | null;
  endsAt: string | null;
  definition?: WidgetDefinition;
}

interface HomePageVersion {
  id: string;
  version: number;
  status: string;
  etag: string;
  changeNote: string | null;
  publishedAt: string | null;
  widgets: HomeWidgetConfig[];
}

export function HomeScreenBuilderPage() {
  const qc = useQueryClient();
  const { notify } = useToast();

  const [selectedId, setSelectedId] = useState<string | null>(null);
  const [dragId, setDragId] = useState<string | null>(null);
  const [previewOpen, setPreviewOpen] = useState(false);
  const [publishOpen, setPublishOpen] = useState(false);
  const [publishNote, setPublishNote] = useState('');
  const [deleteTarget, setDeleteTarget] = useState<HomeWidgetConfig | null>(
    null,
  );
  const [catalogSearch, setCatalogSearch] = useState('');

  // Local editable panel state for selected widget
  const [panelForm, setPanelForm] = useState<{
    titleEn: string;
    titleAr: string;
    subtitleEn: string;
    subtitleAr: string;
    isEnabled: boolean;
    layout: string;
    itemLimit: number;
    audience: string;
    startsAt: string;
    endsAt: string;
    featuredOnly: boolean;
    selectionStrategy: string;
  } | null>(null);

  const defsQuery = useQuery({
    queryKey: ['admin-home-definitions'],
    queryFn: ({ signal }) =>
      apiClient.get<WidgetDefinition[]>(
        '/admin/home-builder/definitions',
        undefined,
        { signal },
      ),
  });

  const draftQuery = useQuery({
    queryKey: ['admin-home-draft'],
    queryFn: ({ signal }) =>
      apiClient.get<HomePageVersion>('/admin/home-builder/draft', undefined, {
        signal,
      }),
  });

  const versionsQuery = useQuery({
    queryKey: ['admin-home-versions'],
    queryFn: ({ signal }) =>
      apiClient.get<HomePageVersion[]>(
        '/admin/home-builder/versions',
        undefined,
        { signal },
      ),
  });

  const widgets = useMemo(
    () => draftQuery.data?.widgets ?? [],
    [draftQuery.data],
  );

  const selectedWidget = useMemo(
    () => widgets.find((w) => w.id === selectedId) ?? widgets[0] ?? null,
    [widgets, selectedId],
  );

  useEffect(() => {
    if (!selectedWidget) {
      setPanelForm(null);
      return;
    }
    setPanelForm({
      titleEn: selectedWidget.titleEn,
      titleAr: selectedWidget.titleAr,
      subtitleEn: selectedWidget.subtitleEn ?? '',
      subtitleAr: selectedWidget.subtitleAr ?? '',
      isEnabled: selectedWidget.isEnabled,
      layout: selectedWidget.layout,
      itemLimit: selectedWidget.itemLimit,
      audience: selectedWidget.audience,
      startsAt: selectedWidget.startsAt
        ? selectedWidget.startsAt.slice(0, 16)
        : '',
      endsAt: selectedWidget.endsAt ? selectedWidget.endsAt.slice(0, 16) : '',
      featuredOnly: Boolean(selectedWidget.settings?.featuredOnly),
      selectionStrategy: String(
        selectedWidget.settings?.selectionStrategy ?? 'default',
      ),
    });
  }, [selectedWidget]);

  const invalidateAll = () => {
    qc.invalidateQueries({ queryKey: ['admin-home-draft'] });
    qc.invalidateQueries({ queryKey: ['admin-home-versions'] });
  };

  const addWidgetMutation = useMutation({
    mutationFn: (def: WidgetDefinition) =>
      apiClient.post<HomeWidgetConfig>('/admin/home-builder/draft/widgets', {
        widgetKey: def.key,
        titleEn: def.nameEn,
        titleAr: def.nameAr,
        layout: def.supportedLayouts[0] ?? 'default',
        itemLimit: 8,
        settings: def.defaultSettings ?? {},
      }),
    onSuccess: (created) => {
      invalidateAll();
      setSelectedId(created.id);
      notify(`Added "${created.titleEn}" to Home layout`);
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  const updateWidgetMutation = useMutation({
    mutationFn: (payload: { id: string; body: Record<string, unknown> }) =>
      apiClient.patch(
        `/admin/home-builder/draft/widgets/${payload.id}`,
        payload.body,
      ),
    onSuccess: () => {
      invalidateAll();
      notify('Widget configuration saved to draft');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  const removeWidgetMutation = useMutation({
    mutationFn: (id: string) =>
      apiClient.delete(`/admin/home-builder/draft/widgets/${id}`),
    onSuccess: () => {
      invalidateAll();
      setDeleteTarget(null);
      notify('Widget removed from draft');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  const reorderMutation = useMutation({
    mutationFn: (ids: string[]) =>
      apiClient.put('/admin/home-builder/draft/reorder', { ids }),
    onSuccess: () => {
      invalidateAll();
      notify('Home widget order saved');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  const publishMutation = useMutation({
    mutationFn: () =>
      apiClient.post('/admin/home-builder/draft/publish', {
        changeNote: publishNote || undefined,
      }),
    onSuccess: () => {
      invalidateAll();
      setPublishOpen(false);
      setPublishNote('');
      notify('Home layout published live to mobile apps!');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  const rollbackMutation = useMutation({
    mutationFn: (versionId: string) =>
      apiClient.post(`/admin/home-builder/versions/${versionId}/rollback`),
    onSuccess: () => {
      invalidateAll();
      notify('Rolled back Home layout successfully');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  const handleDrop = (targetId: string) => {
    if (!dragId || dragId === targetId) return;
    const ids = widgets.map((w) => w.id);
    const from = ids.indexOf(dragId);
    const to = ids.indexOf(targetId);
    if (from < 0 || to < 0) return;
    ids.splice(from, 1);
    ids.splice(to, 0, dragId);
    setDragId(null);
    reorderMutation.mutate(ids);
  };

  if (draftQuery.isLoading || defsQuery.isLoading) return <LoadingState />;
  if (draftQuery.isError)
    return (
      <ErrorState
        message={(draftQuery.error as Error).message}
        onRetry={() => draftQuery.refetch()}
      />
    );

  const usedKeys = new Set(widgets.map((w) => w.widgetKey));
  const filteredDefs = (defsQuery.data ?? []).filter(
    (d) =>
      d.nameEn.toLowerCase().includes(catalogSearch.toLowerCase()) ||
      d.nameAr.includes(catalogSearch) ||
      d.category.toLowerCase().includes(catalogSearch.toLowerCase()),
  );

  const previousPublished = (versionsQuery.data ?? []).find(
    (v) => v.status === 'ARCHIVED' || v.status === 'ROLLED_BACK',
  );

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight">
            Home Screen Builder
          </h1>
          <p className="text-sm text-muted-foreground">
            Assemble, reorder, configure, preview, and publish independent
            mobile Home Screen widgets without requiring an app update.
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-2">
          <Button variant="outline" onClick={() => setPreviewOpen(true)}>
            <Eye className="me-1.5 h-4 w-4" />
            Preview Layout
          </Button>
          {previousPublished && (
            <PermissionGate permission="mobile_config.publish">
              <Button
                variant="outline"
                disabled={rollbackMutation.isPending}
                onClick={() => rollbackMutation.mutate(previousPublished.id)}
              >
                <RotateCcw className="me-1.5 h-4 w-4" />
                Rollback to v{previousPublished.version}
              </Button>
            </PermissionGate>
          )}
          <PermissionGate permission="mobile_config.publish">
            <Button onClick={() => setPublishOpen(true)}>
              <Rocket className="me-1.5 h-4 w-4" />
              Publish v{draftQuery.data?.version}
            </Button>
          </PermissionGate>
        </div>
      </div>

      {/* 3-Pane Home Builder */}
      <div className="grid gap-5 lg:grid-cols-12">
        {/* Pane 1: Available Widgets */}
        <Card className="space-y-3 p-4 lg:col-span-3">
          <div className="flex items-center gap-2 font-semibold text-sm">
            <Layers className="h-4 w-4 text-primary" />
            Available Widgets
          </div>
          <Input
            placeholder="Search widgets..."
            value={catalogSearch}
            onChange={(e) => setCatalogSearch(e.target.value)}
          />
          <div className="max-h-[620px] space-y-2 overflow-y-auto pe-1">
            {filteredDefs.map((def) => {
              const alreadyAdded = !def.allowMultiple && usedKeys.has(def.key);
              return (
                <div
                  key={def.key}
                  className="rounded-lg border p-3 text-xs space-y-1.5"
                >
                  <div className="flex items-start justify-between gap-2">
                    <div>
                      <p className="font-semibold text-foreground">
                        {def.nameEn}
                      </p>
                      <p className="text-[11px] text-muted-foreground">
                        {def.descriptionEn}
                      </p>
                    </div>
                  </div>
                  <div className="flex items-center justify-between pt-1">
                    <span className="rounded bg-muted px-1.5 py-0.5 text-[10px] uppercase">
                      {def.category}
                    </span>
                    <PermissionGate permission="mobile_config.update">
                      <Button
                        size="sm"
                        variant="outline"
                        disabled={alreadyAdded || addWidgetMutation.isPending}
                        onClick={() => addWidgetMutation.mutate(def)}
                      >
                        <Plus className="me-1 h-3 w-3" />
                        {alreadyAdded ? 'Added' : 'Add'}
                      </Button>
                    </PermissionGate>
                  </div>
                </div>
              );
            })}
          </div>
        </Card>

        {/* Pane 2: Home Screen Layout (Drag & Drop) */}
        <Card className="space-y-3 p-4 lg:col-span-5">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-2">
              <h2 className="font-semibold text-sm">
                Home Screen Layout (v{draftQuery.data?.version})
              </h2>
              <StatusBadge status="DRAFT" />
            </div>
            <span className="text-xs text-muted-foreground">
              Drag to reorder
            </span>
          </div>

          <div className="space-y-2">
            {widgets.map((w, idx) => {
              const isSelected = selectedWidget?.id === w.id;
              return (
                <div
                  key={w.id}
                  draggable
                  onDragStart={() => setDragId(w.id)}
                  onDragOver={(e) => e.preventDefault()}
                  onDrop={() => handleDrop(w.id)}
                  onClick={() => setSelectedId(w.id)}
                  className={`flex cursor-pointer items-center gap-2.5 rounded-xl border p-3 transition ${
                    isSelected
                      ? 'border-primary bg-primary/5 ring-1 ring-primary/30'
                      : 'bg-card hover:border-primary/40'
                  } ${!w.isEnabled ? 'opacity-60' : ''}`}
                >
                  <GripVertical className="h-4 w-4 shrink-0 cursor-grab text-muted-foreground" />
                  <span className="w-6 text-center text-xs font-bold text-muted-foreground">
                    {idx + 1}
                  </span>
                  <div className="min-w-0 flex-1">
                    <p className="truncate text-sm font-semibold">
                      {w.titleEn}
                    </p>
                    <p className="truncate text-xs text-muted-foreground">
                      {w.widgetKey} • Layout: {w.layout} • Limit: {w.itemLimit}
                    </p>
                  </div>
                  <div
                    className="flex items-center gap-1"
                    onClick={(e) => e.stopPropagation()}
                  >
                    <PermissionGate permission="mobile_config.update">
                      <Button
                        size="sm"
                        variant="ghost"
                        title={w.isEnabled ? 'Disable widget' : 'Enable widget'}
                        onClick={() =>
                          updateWidgetMutation.mutate({
                            id: w.id,
                            body: { isEnabled: !w.isEnabled },
                          })
                        }
                      >
                        <Power
                          className={`h-4 w-4 ${
                            w.isEnabled
                              ? 'text-emerald-600'
                              : 'text-muted-foreground'
                          }`}
                        />
                      </Button>
                      <Button
                        size="sm"
                        variant="ghost"
                        onClick={() => setDeleteTarget(w)}
                      >
                        <Trash2 className="h-4 w-4 text-destructive" />
                      </Button>
                    </PermissionGate>
                  </div>
                </div>
              );
            })}
          </div>
        </Card>

        {/* Pane 3: Widget Configuration Panel */}
        <Card className="space-y-4 p-4 lg:col-span-4">
          <h2 className="font-semibold text-sm">Widget Configuration Panel</h2>
          {selectedWidget && panelForm ? (
            <div className="space-y-3">
              <div className="rounded-lg bg-muted/50 p-2.5 text-xs">
                <span className="font-semibold">
                  {selectedWidget.definition?.nameEn ?? selectedWidget.widgetKey}
                </span>
                <p className="mt-0.5 text-muted-foreground">
                  {selectedWidget.definition?.descriptionEn}
                </p>
              </div>

              <div>
                <label className="text-xs font-semibold">Title (English)</label>
                <Input
                  value={panelForm.titleEn}
                  onChange={(e) =>
                    setPanelForm({ ...panelForm, titleEn: e.target.value })
                  }
                />
              </div>
              <div>
                <label className="text-xs font-semibold">Title (Arabic)</label>
                <Input
                  dir="rtl"
                  value={panelForm.titleAr}
                  onChange={(e) =>
                    setPanelForm({ ...panelForm, titleAr: e.target.value })
                  }
                />
              </div>
              <div className="grid gap-3 sm:grid-cols-2">
                <div>
                  <label className="text-xs font-semibold">Display Layout</label>
                  <Select
                    value={panelForm.layout}
                    onChange={(e) =>
                      setPanelForm({ ...panelForm, layout: e.target.value })
                    }
                  >
                    {(
                      selectedWidget.definition?.supportedLayouts ?? ['default']
                    ).map((l) => (
                      <option key={l} value={l}>
                        {l}
                      </option>
                    ))}
                  </Select>
                </div>
                <div>
                  <label className="text-xs font-semibold">Item Limit</label>
                  <Input
                    type="number"
                    min={1}
                    max={50}
                    value={panelForm.itemLimit}
                    onChange={(e) =>
                      setPanelForm({
                        ...panelForm,
                        itemLimit: Number(e.target.value),
                      })
                    }
                  />
                </div>
              </div>

              <div>
                <label className="text-xs font-semibold">Target Audience</label>
                <Select
                  value={panelForm.audience}
                  onChange={(e) =>
                    setPanelForm({ ...panelForm, audience: e.target.value })
                  }
                >
                  <option value="all">All Users</option>
                  <option value="guest">Guests Only</option>
                  <option value="buyer">Buyers</option>
                  <option value="seller">Sellers</option>
                  <option value="verified_seller">Verified Sellers</option>
                </Select>
              </div>

              {selectedWidget.widgetKey.includes('listings') && (
                <div className="space-y-2 rounded-lg border p-3">
                  <label className="text-xs font-semibold">
                    Selection Strategy
                  </label>
                  <Select
                    value={panelForm.selectionStrategy}
                    onChange={(e) =>
                      setPanelForm({
                        ...panelForm,
                        selectionStrategy: e.target.value,
                      })
                    }
                  >
                    <option value="promoted_first">Promoted / Pinned First</option>
                    <option value="recommended">Recommended</option>
                    <option value="most_viewed">Most Viewed</option>
                    <option value="latest">Newest First</option>
                  </Select>
                  <label className="flex items-center gap-2 pt-1 text-xs">
                    <input
                      type="checkbox"
                      checked={panelForm.featuredOnly}
                      onChange={(e) =>
                        setPanelForm({
                          ...panelForm,
                          featuredOnly: e.target.checked,
                        })
                      }
                    />
                    Featured / Promoted listings only
                  </label>
                </div>
              )}

              <div className="grid gap-3 sm:grid-cols-2">
                <div>
                  <label className="text-xs font-semibold">Start Date</label>
                  <Input
                    type="datetime-local"
                    value={panelForm.startsAt}
                    onChange={(e) =>
                      setPanelForm({ ...panelForm, startsAt: e.target.value })
                    }
                  />
                </div>
                <div>
                  <label className="text-xs font-semibold">
                    Expiration Date
                  </label>
                  <Input
                    type="datetime-local"
                    value={panelForm.endsAt}
                    onChange={(e) =>
                      setPanelForm({ ...panelForm, endsAt: e.target.value })
                    }
                  />
                </div>
              </div>

              <label className="flex items-center gap-2 text-sm">
                <input
                  type="checkbox"
                  checked={panelForm.isEnabled}
                  onChange={(e) =>
                    setPanelForm({ ...panelForm, isEnabled: e.target.checked })
                  }
                />
                Widget Enabled
              </label>

              <PermissionGate permission="mobile_config.update">
                <Button
                  className="w-full"
                  disabled={updateWidgetMutation.isPending}
                  onClick={() =>
                    updateWidgetMutation.mutate({
                      id: selectedWidget.id,
                      body: {
                        titleEn: panelForm.titleEn,
                        titleAr: panelForm.titleAr,
                        subtitleEn: panelForm.subtitleEn || null,
                        subtitleAr: panelForm.subtitleAr || null,
                        isEnabled: panelForm.isEnabled,
                        layout: panelForm.layout,
                        itemLimit: panelForm.itemLimit,
                        audience: panelForm.audience,
                        startsAt: panelForm.startsAt
                          ? new Date(panelForm.startsAt).toISOString()
                          : null,
                        endsAt: panelForm.endsAt
                          ? new Date(panelForm.endsAt).toISOString()
                          : null,
                        settings: {
                          ...selectedWidget.settings,
                          featuredOnly: panelForm.featuredOnly,
                          selectionStrategy: panelForm.selectionStrategy,
                        },
                      },
                    })
                  }
                >
                  <Save className="me-1.5 h-4 w-4" />
                  Save Widget Settings
                </Button>
              </PermissionGate>
            </div>
          ) : (
            <p className="py-10 text-center text-sm text-muted-foreground">
              Select a widget from the layout to configure it.
            </p>
          )}
        </Card>
      </div>

      {/* Mobile Layout Preview Modal */}
      <Modal
        open={previewOpen}
        onClose={() => setPreviewOpen(false)}
        title="Home Screen Layout Preview"
      >
        <div className="mx-auto w-[300px] space-y-2.5 rounded-[28px] border-4 border-slate-800 bg-slate-50 p-4 dark:bg-slate-900">
          {widgets
            .filter((w) => w.isEnabled)
            .map((w) => (
              <div
                key={w.id}
                className="rounded-xl border bg-card p-3 shadow-sm"
              >
                <div className="flex items-center justify-between">
                  <span className="text-xs font-bold">{w.titleEn}</span>
                  <span className="rounded bg-primary/10 px-1.5 py-0.5 text-[10px] font-medium text-primary">
                    {w.layout}
                  </span>
                </div>
                <p className="mt-1 text-[11px] text-muted-foreground">
                  {w.widgetKey} • up to {w.itemLimit} items
                </p>
              </div>
            ))}
        </div>
      </Modal>

      {/* Publish Modal */}
      <Modal
        open={publishOpen}
        onClose={() => setPublishOpen(false)}
        title="Publish Home Screen Layout"
      >
        <div className="space-y-4">
          <p className="text-sm text-muted-foreground">
            Publishing makes v{draftQuery.data?.version} immediately live for
            all mobile apps and clears the Redis cache.
          </p>
          <div>
            <label className="text-xs font-semibold">Release Note</label>
            <Input
              value={publishNote}
              onChange={(e) => setPublishNote(e.target.value)}
              placeholder="e.g. Enabled Quick Shortcuts above Main Categories"
            />
          </div>
          <div className="flex justify-end gap-2">
            <Button variant="outline" onClick={() => setPublishOpen(false)}>
              Cancel
            </Button>
            <Button
              disabled={publishMutation.isPending}
              onClick={() => publishMutation.mutate()}
            >
              Confirm Publish
            </Button>
          </div>
        </div>
      </Modal>

      <ConfirmDialog
        open={!!deleteTarget}
        onClose={() => setDeleteTarget(null)}
        title="Remove Widget from Layout"
        description={`Remove "${deleteTarget?.titleEn}" from this Home draft?`}
        confirmLabel="Remove"
        destructive
        loading={removeWidgetMutation.isPending}
        onConfirm={() => {
          if (deleteTarget) removeWidgetMutation.mutate(deleteTarget.id);
        }}
      />
    </div>
  );
}
