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
  Textarea,
} from '../../components/ui';
import { ImageUploadField } from '../../components/ImageUploadField';
import { useToast } from '../../components/ToastContext';

interface HomeBanner {
  id: string;
  titleAr: string;
  titleEn: string;
  descriptionAr: string | null;
  descriptionEn: string | null;
  imageUrl: string;
  imageStorageKey: string | null;
  ctaLabelAr: string | null;
  ctaLabelEn: string | null;
  ctaRoute: string;
  ctaCategorySlug: string | null;
  backgroundColor: string;
  sortOrder: number;
  isEnabled: boolean;
  startsAt: string | null;
  endsAt: string | null;
}

const EMPTY_FORM = {
  titleEn: '',
  titleAr: '',
  descriptionEn: '',
  descriptionAr: '',
  imageUrl: '',
  imageStorageKey: null as string | null,
  ctaLabelEn: 'Explore Now',
  ctaLabelAr: 'تصفح الآن',
  ctaRoute: '/search',
  ctaCategorySlug: '',
  backgroundColor: '#0F2A56',
  isEnabled: true,
  startsAt: '',
  endsAt: '',
};

export function HomeBannersPage() {
  const qc = useQueryClient();
  const { notify } = useToast();
  const [modalOpen, setModalOpen] = useState(false);
  const [editing, setEditing] = useState<HomeBanner | null>(null);
  const [form, setForm] = useState(EMPTY_FORM);
  const [dragId, setDragId] = useState<string | null>(null);
  const [deleteTarget, setDeleteTarget] = useState<HomeBanner | null>(null);

  const query = useQuery({
    queryKey: ['admin-home-banners'],
    queryFn: ({ signal }) =>
      apiClient.get<HomeBanner[]>('/admin/home-banners', undefined, { signal }),
  });

  const saveMutation = useMutation({
    mutationFn: () => {
      const payload = {
        ...form,
        descriptionEn: form.descriptionEn.trim() || null,
        descriptionAr: form.descriptionAr.trim() || null,
        ctaLabelEn: form.ctaLabelEn.trim() || null,
        ctaLabelAr: form.ctaLabelAr.trim() || null,
        ctaCategorySlug: form.ctaCategorySlug.trim() || null,
        startsAt: form.startsAt ? new Date(form.startsAt).toISOString() : null,
        endsAt: form.endsAt ? new Date(form.endsAt).toISOString() : null,
      };
      if (editing) {
        return apiClient.patch(`/admin/home-banners/${editing.id}`, payload);
      }
      return apiClient.post('/admin/home-banners', payload);
    },
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-home-banners'] });
      setModalOpen(false);
      notify(editing ? 'Banner updated' : 'Promotional banner created');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  const toggleMutation = useMutation({
    mutationFn: (b: HomeBanner) =>
      apiClient.patch(`/admin/home-banners/${b.id}`, {
        isEnabled: !b.isEnabled,
      }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-home-banners'] });
      notify('Banner status updated');
    },
  });

  const deleteMutation = useMutation({
    mutationFn: (id: string) => apiClient.delete(`/admin/home-banners/${id}`),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-home-banners'] });
      setDeleteTarget(null);
      notify('Banner deleted');
    },
  });

  const reorderMutation = useMutation({
    mutationFn: (ids: string[]) =>
      apiClient.put('/admin/home-banners/reorder', { ids }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-home-banners'] });
      notify('Banner order saved');
    },
  });

  const banners = query.data ?? [];

  const handleDrop = (targetId: string) => {
    if (!dragId || dragId === targetId) return;
    const ids = banners.map((b) => b.id);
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
            Promotional Banners
          </h1>
          <p className="text-sm text-muted-foreground">
            Upload promotional hero banners, configure CTA destinations,
            schedule active campaigns, and drag to reorder.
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
            Add Banner
          </Button>
        </PermissionGate>
      </div>

      <Card className="p-4">
        <div className="space-y-3">
          {banners.map((b, idx) => (
            <div
              key={b.id}
              draggable
              onDragStart={() => setDragId(b.id)}
              onDragOver={(e) => e.preventDefault()}
              onDrop={() => handleDrop(b.id)}
              className={`flex items-center gap-3 rounded-xl border p-3 ${
                !b.isEnabled ? 'opacity-60' : ''
              }`}
            >
              <GripVertical className="h-4 w-4 cursor-grab text-muted-foreground" />
              <img
                src={b.imageUrl}
                alt={b.titleEn}
                className="h-14 w-24 shrink-0 rounded-lg object-cover"
              />
              <div className="min-w-0 flex-1">
                <p className="truncate text-sm font-semibold">
                  #{idx + 1} {b.titleEn}
                </p>
                <p className="truncate text-xs text-muted-foreground">
                  {b.titleAr} • CTA: {b.ctaLabelEn ?? 'None'} ({b.ctaRoute})
                </p>
              </div>
              <div className="flex items-center gap-1">
                <PermissionGate permission="mobile_config.update">
                  <Button
                    size="sm"
                    variant="ghost"
                    onClick={() => toggleMutation.mutate(b)}
                  >
                    <Power
                      className={`h-4 w-4 ${
                        b.isEnabled
                          ? 'text-emerald-600'
                          : 'text-muted-foreground'
                      }`}
                    />
                  </Button>
                  <Button
                    size="sm"
                    variant="ghost"
                    onClick={() => {
                      setEditing(b);
                      setForm({
                        titleEn: b.titleEn,
                        titleAr: b.titleAr,
                        descriptionEn: b.descriptionEn ?? '',
                        descriptionAr: b.descriptionAr ?? '',
                        imageUrl: b.imageUrl,
                        imageStorageKey: b.imageStorageKey,
                        ctaLabelEn: b.ctaLabelEn ?? '',
                        ctaLabelAr: b.ctaLabelAr ?? '',
                        ctaRoute: b.ctaRoute,
                        ctaCategorySlug: b.ctaCategorySlug ?? '',
                        backgroundColor: b.backgroundColor,
                        isEnabled: b.isEnabled,
                        startsAt: b.startsAt ? b.startsAt.slice(0, 16) : '',
                        endsAt: b.endsAt ? b.endsAt.slice(0, 16) : '',
                      });
                      setModalOpen(true);
                    }}
                  >
                    <Pencil className="h-4 w-4" />
                  </Button>
                  <Button
                    size="sm"
                    variant="ghost"
                    onClick={() => setDeleteTarget(b)}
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
        title={editing ? 'Edit Promotional Banner' : 'Create Promotional Banner'}
        maxWidth="max-w-2xl"
      >
        <div className="space-y-4">
          <ImageUploadField
            label="Banner Image (Required)"
            value={form.imageUrl}
            folder="banners"
            helperText="Recommended landscape 1200×520 JPEG/PNG/WebP."
            onChange={(url, key) =>
              setForm((f) => ({
                ...f,
                imageUrl: url,
                imageStorageKey: key ?? f.imageStorageKey,
              }))
            }
          />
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
              <label className="text-xs font-semibold">Description (EN)</label>
              <Textarea
                rows={2}
                value={form.descriptionEn}
                onChange={(e) =>
                  setForm({ ...form, descriptionEn: e.target.value })
                }
              />
            </div>
            <div>
              <label className="text-xs font-semibold">Description (AR)</label>
              <Textarea
                dir="rtl"
                rows={2}
                value={form.descriptionAr}
                onChange={(e) =>
                  setForm({ ...form, descriptionAr: e.target.value })
                }
              />
            </div>
            <div>
              <label className="text-xs font-semibold">CTA Label (EN)</label>
              <Input
                value={form.ctaLabelEn}
                onChange={(e) =>
                  setForm({ ...form, ctaLabelEn: e.target.value })
                }
              />
            </div>
            <div>
              <label className="text-xs font-semibold">CTA Label (AR)</label>
              <Input
                dir="rtl"
                value={form.ctaLabelAr}
                onChange={(e) =>
                  setForm({ ...form, ctaLabelAr: e.target.value })
                }
              />
            </div>
            <div>
              <label className="text-xs font-semibold">CTA Route</label>
              <Input
                value={form.ctaRoute}
                onChange={(e) => setForm({ ...form, ctaRoute: e.target.value })}
              />
            </div>
            <div>
              <label className="text-xs font-semibold">
                Category Slug (Optional)
              </label>
              <Input
                value={form.ctaCategorySlug}
                placeholder="real-estate"
                onChange={(e) =>
                  setForm({ ...form, ctaCategorySlug: e.target.value })
                }
              />
            </div>
            <div>
              <label className="text-xs font-semibold">Start Date</label>
              <Input
                type="datetime-local"
                value={form.startsAt}
                onChange={(e) => setForm({ ...form, startsAt: e.target.value })}
              />
            </div>
            <div>
              <label className="text-xs font-semibold">Expiration Date</label>
              <Input
                type="datetime-local"
                value={form.endsAt}
                onChange={(e) => setForm({ ...form, endsAt: e.target.value })}
              />
            </div>
          </div>

          <div className="flex justify-end gap-2">
            <Button variant="outline" onClick={() => setModalOpen(false)}>
              Cancel
            </Button>
            <Button
              disabled={
                !form.titleEn.trim() ||
                !form.titleAr.trim() ||
                !form.imageUrl.trim() ||
                saveMutation.isPending
              }
              onClick={() => saveMutation.mutate()}
            >
              {editing ? 'Save Banner' : 'Create Banner'}
            </Button>
          </div>
        </div>
      </Modal>

      <ConfirmDialog
        open={!!deleteTarget}
        onClose={() => setDeleteTarget(null)}
        title="Delete Promotional Banner"
        description={`Delete banner "${deleteTarget?.titleEn}"?`}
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
