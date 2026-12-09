import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { GripVertical, Pencil, Plus, Power, Trash2 } from 'lucide-react';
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
} from '../../components/ui';
import { ImageUploadField } from '../../components/ImageUploadField';
import { useToast } from '../../components/ToastContext';

interface HomeShortcut {
  id: string;
  titleAr: string;
  titleEn: string;
  subtitleAr: string | null;
  subtitleEn: string | null;
  iconName: string;
  imageUrl: string | null;
  imageStorageKey: string | null;
  backgroundColor: string;
  textColor: string;
  destinationType: string;
  destinationRoute: string;
  destinationSlug: string | null;
  size: string;
  sortOrder: number;
  isEnabled: boolean;
  audience: string;
}

const DESTINATION_PRESETS = [
  { label: 'Real Estate Section', type: 'section', route: '/real-estate', slug: 'real-estate' },
  { label: 'Cars Section', type: 'section', route: '/cars', slug: 'cars' },
  { label: 'Services Section', type: 'section', route: '/home-services', slug: 'home-services' },
  { label: 'Building Materials', type: 'section', route: '/building-materials', slug: 'building-materials' },
  { label: 'Appliances & Furniture', type: 'section', route: '/home-appliances', slug: 'home-appliances' },
  { label: 'Fashion & Accessories', type: 'section', route: '/fashion', slug: 'fashion' },
  { label: 'Favorites', type: 'route', route: '/favorites', slug: '' },
  { label: 'My Listings (Seller Center)', type: 'route', route: '/seller-center', slug: '' },
  { label: 'Global Search', type: 'search', route: '/search', slug: '' },
];

const ICON_OPTIONS = [
  'home_work',
  'directions_car',
  'handyman',
  'construction',
  'chair',
  'checkroom',
  'favorite',
  'storefront',
  'history',
  'search',
  'local_offer',
  'verified',
  'category',
];

const EMPTY_FORM = {
  titleEn: '',
  titleAr: '',
  subtitleEn: '',
  subtitleAr: '',
  iconName: 'category',
  imageUrl: '',
  imageStorageKey: null as string | null,
  backgroundColor: '#EEF4FF',
  textColor: '#0F2A56',
  destinationType: 'section',
  destinationRoute: '/real-estate',
  destinationSlug: 'real-estate',
  size: 'medium',
  isEnabled: true,
  audience: 'all',
};

export function HomeShortcutsPage() {
  const qc = useQueryClient();
  const { notify } = useToast();
  const [modalOpen, setModalOpen] = useState(false);
  const [editing, setEditing] = useState<HomeShortcut | null>(null);
  const [form, setForm] = useState(EMPTY_FORM);
  const [dragId, setDragId] = useState<string | null>(null);
  const [deleteTarget, setDeleteTarget] = useState<HomeShortcut | null>(null);

  const query = useQuery({
    queryKey: ['admin-home-shortcuts'],
    queryFn: ({ signal }) =>
      apiClient.get<HomeShortcut[]>('/admin/home-shortcuts', undefined, {
        signal,
      }),
  });

  const saveMutation = useMutation({
    mutationFn: () => {
      const payload = {
        ...form,
        subtitleEn: form.subtitleEn.trim() || null,
        subtitleAr: form.subtitleAr.trim() || null,
        imageUrl: form.imageUrl.trim() || null,
        destinationSlug: form.destinationSlug.trim() || null,
      };
      if (editing) {
        return apiClient.patch(`/admin/home-shortcuts/${editing.id}`, payload);
      }
      return apiClient.post('/admin/home-shortcuts', payload);
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-home-shortcuts'] });
      setModalOpen(false);
      notify(editing ? 'Shortcut updated' : 'Shortcut created');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  const toggleMutation = useMutation({
    mutationFn: (sc: HomeShortcut) =>
      apiClient.patch(`/admin/home-shortcuts/${sc.id}`, {
        isEnabled: !sc.isEnabled,
      }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-home-shortcuts'] });
      notify('Shortcut visibility updated');
    },
  });

  const deleteMutation = useMutation({
    mutationFn: (id: string) => apiClient.delete(`/admin/home-shortcuts/${id}`),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-home-shortcuts'] });
      setDeleteTarget(null);
      notify('Shortcut deleted');
    },
  });

  const reorderMutation = useMutation({
    mutationFn: (ids: string[]) =>
      apiClient.put('/admin/home-shortcuts/reorder', { ids }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-home-shortcuts'] });
      notify('Shortcut order saved');
    },
  });

  const shortcuts = query.data ?? [];

  const handleDrop = (targetId: string) => {
    if (!dragId || dragId === targetId) return;
    const ids = shortcuts.map((s) => s.id);
    const from = ids.indexOf(dragId);
    const to = ids.indexOf(targetId);
    if (from < 0 || to < 0) return;
    ids.splice(from, 1);
    ids.splice(to, 0, dragId);
    setDragId(null);
    reorderMutation.mutate(ids);
  };

  if (query.isLoading) return <LoadingState />;
  if (query.isError)
    return (
      <ErrorState
        message={(query.error as Error).message}
        onRetry={() => query.refetch()}
      />
    );

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight">
            Home Shortcuts Management
          </h1>
          <p className="text-sm text-muted-foreground">
            Control which quick shortcuts appear on the Home Screen, their
            icons/images, colors, destinations, and display order.
          </p>
        </div>
        <PermissionGate permission="mobile_config.update">
          <Button
            onClick={() => {
              setEditing(null);
              setForm(EMPTY_FORM);
              setModalOpen(true);
            }}
          >
            <Plus className="me-1.5 h-4 w-4" />
            Add Shortcut
          </Button>
        </PermissionGate>
      </div>

      <Card className="p-4">
        <div className="space-y-2.5">
          {shortcuts.map((sc, idx) => (
            <div
              key={sc.id}
              draggable
              onDragStart={() => setDragId(sc.id)}
              onDragOver={(e) => e.preventDefault()}
              onDrop={() => handleDrop(sc.id)}
              className={`flex items-center gap-3 rounded-xl border p-3 ${
                !sc.isEnabled ? 'opacity-60' : ''
              }`}
            >
              <GripVertical className="h-4 w-4 cursor-grab text-muted-foreground" />
              <div
                className="flex h-11 w-11 shrink-0 items-center justify-center rounded-xl text-xs font-bold"
                style={{
                  backgroundColor: sc.backgroundColor,
                  color: sc.textColor,
                }}
              >
                {sc.imageUrl ? (
                  <img
                    src={sc.imageUrl}
                    alt={sc.titleEn}
                    className="h-full w-full rounded-xl object-cover"
                  />
                ) : (
                  sc.iconName.slice(0, 3).toUpperCase()
                )}
              </div>
              <div className="min-w-0 flex-1">
                <p className="text-sm font-semibold">
                  #{idx + 1} {sc.titleEn} / {sc.titleAr}
                </p>
                <p className="text-xs text-muted-foreground">
                  Destination: {sc.destinationRoute} • Size: {sc.size} •
                  Audience: {sc.audience}
                </p>
              </div>
              <div className="flex items-center gap-1">
                <PermissionGate permission="mobile_config.update">
                  <Button
                    size="sm"
                    variant="ghost"
                    onClick={() => toggleMutation.mutate(sc)}
                  >
                    <Power
                      className={`h-4 w-4 ${
                        sc.isEnabled
                          ? 'text-emerald-600'
                          : 'text-muted-foreground'
                      }`}
                    />
                  </Button>
                  <Button
                    size="sm"
                    variant="ghost"
                    onClick={() => {
                      setEditing(sc);
                      setForm({
                        titleEn: sc.titleEn,
                        titleAr: sc.titleAr,
                        subtitleEn: sc.subtitleEn ?? '',
                        subtitleAr: sc.subtitleAr ?? '',
                        iconName: sc.iconName,
                        imageUrl: sc.imageUrl ?? '',
                        imageStorageKey: sc.imageStorageKey,
                        backgroundColor: sc.backgroundColor,
                        textColor: sc.textColor,
                        destinationType: sc.destinationType,
                        destinationRoute: sc.destinationRoute,
                        destinationSlug: sc.destinationSlug ?? '',
                        size: sc.size,
                        isEnabled: sc.isEnabled,
                        audience: sc.audience,
                      });
                      setModalOpen(true);
                    }}
                  >
                    <Pencil className="h-4 w-4" />
                  </Button>
                  <Button
                    size="sm"
                    variant="ghost"
                    onClick={() => setDeleteTarget(sc)}
                  >
                    <Trash2 className="h-4 w-4 text-destructive" />
                  </Button>
                </PermissionGate>
              </div>
            </div>
          ))}
        </div>
      </Card>

      <Modal
        open={modalOpen}
        onClose={() => setModalOpen(false)}
        title={editing ? 'Edit Shortcut' : 'Add Shortcut'}
        maxWidth="max-w-xl"
      >
        <div className="space-y-4">
          <div>
            <label className="text-xs font-semibold">Quick Destination Preset</label>
            <Select
              value=""
              onChange={(e) => {
                const p = DESTINATION_PRESETS.find(
                  (d) => d.route === e.target.value,
                );
                if (p) {
                  setForm((f) => ({
                    ...f,
                    destinationType: p.type,
                    destinationRoute: p.route,
                    destinationSlug: p.slug,
                  }));
                }
              }}
            >
              <option value="">Select a preset destination...</option>
              {DESTINATION_PRESETS.map((p) => (
                <option key={p.route} value={p.route}>
                  {p.label} ({p.route})
                </option>
              ))}
            </Select>
          </div>
          <div className="grid gap-3 sm:grid-cols-2">
            <div>
              <label className="text-xs font-semibold">Title (EN)</label>
              <Input
                value={form.titleEn}
                onChange={(e) => setForm({ ...form, titleEn: e.target.value })}
              />
            </div>
            <div>
              <label className="text-xs font-semibold">Title (AR)</label>
              <Input
                dir="rtl"
                value={form.titleAr}
                onChange={(e) => setForm({ ...form, titleAr: e.target.value })}
              />
            </div>
            <div>
              <label className="text-xs font-semibold">Icon Name</label>
              <Select
                value={form.iconName}
                onChange={(e) => setForm({ ...form, iconName: e.target.value })}
              >
                {ICON_OPTIONS.map((ic) => (
                  <option key={ic} value={ic}>
                    {ic}
                  </option>
                ))}
              </Select>
            </div>
            <div>
              <label className="text-xs font-semibold">Item Size</label>
              <Select
                value={form.size}
                onChange={(e) => setForm({ ...form, size: e.target.value })}
              >
                <option value="small">Small</option>
                <option value="medium">Medium</option>
                <option value="large">Large</option>
              </Select>
            </div>
            <div>
              <label className="text-xs font-semibold">Background Color</label>
              <Input
                type="color"
                value={form.backgroundColor}
                onChange={(e) =>
                  setForm({ ...form, backgroundColor: e.target.value })
                }
              />
            </div>
            <div>
              <label className="text-xs font-semibold">Text / Icon Color</label>
              <Input
                type="color"
                value={form.textColor}
                onChange={(e) =>
                  setForm({ ...form, textColor: e.target.value })
                }
              />
            </div>
            <div className="sm:col-span-2">
              <label className="text-xs font-semibold">Destination Route</label>
              <Input
                value={form.destinationRoute}
                onChange={(e) =>
                  setForm({ ...form, destinationRoute: e.target.value })
                }
              />
            </div>
          </div>

          <ImageUploadField
            label="Custom Shortcut Image (Optional — overrides icon)"
            value={form.imageUrl}
            folder="shortcuts"
            onChange={(url, key) =>
              setForm((f) => ({
                ...f,
                imageUrl: url,
                imageStorageKey: key ?? f.imageStorageKey,
              }))
            }
          />

          <div className="flex justify-end gap-2">
            <Button variant="outline" onClick={() => setModalOpen(false)}>
              Cancel
            </Button>
            <Button
              disabled={
                !form.titleEn.trim() ||
                !form.titleAr.trim() ||
                !form.destinationRoute.trim() ||
                saveMutation.isPending
              }
              onClick={() => saveMutation.mutate()}
            >
              {editing ? 'Save Changes' : 'Create Shortcut'}
            </Button>
          </div>
        </div>
      </Modal>

      <ConfirmDialog
        open={!!deleteTarget}
        onClose={() => setDeleteTarget(null)}
        title="Delete Shortcut"
        description={`Delete shortcut "${deleteTarget?.titleEn}"?`}
        confirmLabel="Delete"
        destructive
        loading={deleteMutation.isPending}
        onConfirm={() => {
          if (deleteTarget) deleteMutation.mutate(deleteTarget.id);
        }}
      />
    </div>
  );
}
