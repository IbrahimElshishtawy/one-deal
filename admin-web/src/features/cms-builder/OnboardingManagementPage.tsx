import React, { useMemo, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  Eye,
  GripVertical,
  Plus,
  Rocket,
  RotateCcw,
  Trash2,
  Power,
  Pencil,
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
  Textarea,
} from '../../components/ui';
import { ImageUploadField } from '../../components/ImageUploadField';
import { useToast } from '../../components/ToastContext';

interface OnboardingSlide {
  id: string;
  sortOrder: number;
  isEnabled: boolean;
  titleAr: string;
  titleEn: string;
  descriptionAr: string;
  descriptionEn: string;
  ctaLabelAr: string;
  ctaLabelEn: string;
  ctaAction: string;
  ctaRoute: string | null;
  showSkip: boolean;
  imageUrl: string;
  imageStorageKey: string | null;
  imageFit: string;
  imageAlignment: string;
  overlayColor: string;
  overlayOpacity: number;
  startsAt: string | null;
  endsAt: string | null;
}

interface OnboardingVersion {
  id: string;
  version: number;
  status: string;
  etag: string;
  changeNote: string | null;
  publishedAt: string | null;
  slides: OnboardingSlide[];
  _count?: { slides: number };
}

const EMPTY_FORM = {
  titleAr: '',
  titleEn: '',
  descriptionAr: '',
  descriptionEn: '',
  ctaLabelAr: 'التالي',
  ctaLabelEn: 'Next',
  ctaAction: 'next',
  ctaRoute: '',
  showSkip: true,
  imageUrl: '',
  imageStorageKey: null as string | null,
  imageFit: 'cover',
  imageAlignment: 'center',
  overlayColor: '#0B1B34',
  overlayOpacity: 0.55,
  isEnabled: true,
  startsAt: '',
  endsAt: '',
};

export function OnboardingManagementPage() {
  const qc = useQueryClient();
  const { notify } = useToast();

  const [editingSlide, setEditingSlide] = useState<OnboardingSlide | null>(null);
  const [modalOpen, setModalOpen] = useState(false);
  const [form, setForm] = useState(EMPTY_FORM);
  const [dragId, setDragId] = useState<string | null>(null);
  const [previewIdx, setPreviewIdx] = useState(0);
  const [previewLocale, setPreviewLocale] = useState<'en' | 'ar'>('en');
  const [publishNote, setPublishNote] = useState('');
  const [publishModalOpen, setPublishModalOpen] = useState(false);
  const [deleteTarget, setDeleteTarget] = useState<OnboardingSlide | null>(null);
  const [rollbackTarget, setRollbackTarget] =
    useState<OnboardingVersion | null>(null);

  const draftQuery = useQuery({
    queryKey: ['admin-onboarding-draft'],
    queryFn: ({ signal }) =>
      apiClient.get<OnboardingVersion>('/admin/onboarding/draft', undefined, {
        signal,
      }),
  });

  const versionsQuery = useQuery({
    queryKey: ['admin-onboarding-versions'],
    queryFn: ({ signal }) =>
      apiClient.get<OnboardingVersion[]>(
        '/admin/onboarding/versions',
        undefined,
        { signal },
      ),
  });

  const invalidateAll = () => {
    qc.invalidateQueries({ queryKey: ['admin-onboarding-draft'] });
    qc.invalidateQueries({ queryKey: ['admin-onboarding-versions'] });
  };

  const saveSlideMutation = useMutation({
    mutationFn: async () => {
      const payload = {
        ...form,
        ctaRoute: form.ctaRoute.trim() || null,
        startsAt: form.startsAt ? new Date(form.startsAt).toISOString() : null,
        endsAt: form.endsAt ? new Date(form.endsAt).toISOString() : null,
      };
      if (editingSlide) {
        return apiClient.patch(
          `/admin/onboarding/draft/slides/${editingSlide.id}`,
          payload,
        );
      }
      return apiClient.post('/admin/onboarding/draft/slides', payload);
    },
    onSuccess: () => {
      invalidateAll();
      setModalOpen(false);
      notify(editingSlide ? 'Onboarding slide updated' : 'Slide added to draft');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  const toggleSlideMutation = useMutation({
    mutationFn: (slide: OnboardingSlide) =>
      apiClient.patch(`/admin/onboarding/draft/slides/${slide.id}`, {
        isEnabled: !slide.isEnabled,
      }),
    onSuccess: () => {
      invalidateAll();
      notify('Slide visibility updated');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  const deleteSlideMutation = useMutation({
    mutationFn: (id: string) =>
      apiClient.delete(`/admin/onboarding/draft/slides/${id}`),
    onSuccess: () => {
      invalidateAll();
      setDeleteTarget(null);
      notify('Slide deleted from draft');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  const reorderMutation = useMutation({
    mutationFn: (slideIds: string[]) =>
      apiClient.put('/admin/onboarding/draft/reorder', { slideIds }),
    onSuccess: () => {
      invalidateAll();
      notify('Slide order saved');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  const publishMutation = useMutation({
    mutationFn: () =>
      apiClient.post('/admin/onboarding/draft/publish', {
        changeNote: publishNote || undefined,
      }),
    onSuccess: () => {
      invalidateAll();
      setPublishModalOpen(false);
      setPublishNote('');
      notify('Onboarding published live to mobile apps!');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  const rollbackMutation = useMutation({
    mutationFn: (versionId: string) =>
      apiClient.post(`/admin/onboarding/versions/${versionId}/rollback`),
    onSuccess: () => {
      invalidateAll();
      setRollbackTarget(null);
      notify('Rolled back to selected onboarding version');
    },
    onError: (err: Error) => notify(err.message, 'error'),
  });

  const slides = useMemo(
    () => draftQuery.data?.slides ?? [],
    [draftQuery.data],
  );
  const enabledSlides = slides.filter((s) => s.isEnabled);
  const activePreview =
    enabledSlides[Math.min(previewIdx, Math.max(0, enabledSlides.length - 1))];

  const openCreate = () => {
    setEditingSlide(null);
    setForm(EMPTY_FORM);
    setModalOpen(true);
  };

  const openEdit = (slide: OnboardingSlide) => {
    setEditingSlide(slide);
    setForm({
      titleAr: slide.titleAr,
      titleEn: slide.titleEn,
      descriptionAr: slide.descriptionAr,
      descriptionEn: slide.descriptionEn,
      ctaLabelAr: slide.ctaLabelAr,
      ctaLabelEn: slide.ctaLabelEn,
      ctaAction: slide.ctaAction,
      ctaRoute: slide.ctaRoute ?? '',
      showSkip: slide.showSkip,
      imageUrl: slide.imageUrl,
      imageStorageKey: slide.imageStorageKey,
      imageFit: slide.imageFit,
      imageAlignment: slide.imageAlignment,
      overlayColor: slide.overlayColor,
      overlayOpacity: slide.overlayOpacity,
      isEnabled: slide.isEnabled,
      startsAt: slide.startsAt ? slide.startsAt.slice(0, 16) : '',
      endsAt: slide.endsAt ? slide.endsAt.slice(0, 16) : '',
    });
    setModalOpen(true);
  };

  const handleDrop = (targetId: string) => {
    if (!dragId || dragId === targetId) return;
    const ids = slides.map((s) => s.id);
    const from = ids.indexOf(dragId);
    const to = ids.indexOf(targetId);
    if (from < 0 || to < 0) return;
    ids.splice(from, 1);
    ids.splice(to, 0, dragId);
    setDragId(null);
    reorderMutation.mutate(ids);
  };

  if (draftQuery.isLoading) return <LoadingState />;
  if (draftQuery.isError)
    return (
      <ErrorState
        message={(draftQuery.error as Error).message}
        onRetry={() => draftQuery.refetch()}
      />
    );

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight">
            Onboarding Management
          </h1>
          <p className="text-sm text-muted-foreground">
            Manage mobile onboarding slides, real background imagery, overlay
            contrast, and live publication versions without releasing a new app
            build.
          </p>
        </div>
        <div className="flex items-center gap-2">
          <PermissionGate permission="mobile_config.update">
            <Button variant="outline" onClick={openCreate}>
              <Plus className="me-1.5 h-4 w-4" />
              Add Slide
            </Button>
          </PermissionGate>
          <PermissionGate permission="mobile_config.publish">
            <Button
              onClick={() => setPublishModalOpen(true)}
              disabled={slides.length === 0}
            >
              <Rocket className="me-1.5 h-4 w-4" />
              Publish v{draftQuery.data?.version}
            </Button>
          </PermissionGate>
        </div>
      </div>

      <div className="grid gap-6 lg:grid-cols-12">
        {/* Left: Slides List (Drag & Drop) */}
        <div className="space-y-4 lg:col-span-7">
          <Card className="p-4">
            <div className="mb-3 flex items-center justify-between">
              <div className="flex items-center gap-2">
                <h2 className="font-semibold">
                  Draft Slides (v{draftQuery.data?.version})
                </h2>
                <StatusBadge status="DRAFT" />
              </div>
              <span className="text-xs text-muted-foreground">
                Drag rows to reorder
              </span>
            </div>

            {slides.length === 0 ? (
              <p className="py-10 text-center text-sm text-muted-foreground">
                No onboarding slides yet. Click &ldquo;Add Slide&rdquo; to
                create your first slide.
              </p>
            ) : (
              <div className="space-y-2.5">
                {slides.map((slide, idx) => (
                  <div
                    key={slide.id}
                    draggable
                    onDragStart={() => setDragId(slide.id)}
                    onDragOver={(e) => e.preventDefault()}
                    onDrop={() => handleDrop(slide.id)}
                    className={`flex items-center gap-3 rounded-xl border p-3 transition ${
                      slide.isEnabled
                        ? 'bg-card hover:border-primary/40'
                        : 'bg-muted/40 opacity-70'
                    }`}
                  >
                    <GripVertical className="h-4 w-4 shrink-0 cursor-grab text-muted-foreground" />
                    <img
                      src={slide.imageUrl}
                      alt={slide.titleEn}
                      className="h-14 w-12 shrink-0 rounded-lg object-cover"
                    />
                    <div className="min-w-0 flex-1">
                      <div className="flex items-center gap-2">
                        <span className="rounded bg-muted px-1.5 py-0.5 text-[11px] font-semibold">
                          #{idx + 1}
                        </span>
                        <p className="truncate font-semibold text-sm">
                          {slide.titleEn}
                        </p>
                      </div>
                      <p className="truncate text-xs text-muted-foreground">
                        {slide.titleAr}
                      </p>
                      <div className="mt-1 flex flex-wrap gap-1.5 text-[11px] text-muted-foreground">
                        <span>CTA: {slide.ctaLabelEn}</span>
                        <span>•</span>
                        <span>Action: {slide.ctaAction}</span>
                        <span>•</span>
                        <span>Overlay: {Math.round(slide.overlayOpacity * 100)}%</span>
                      </div>
                    </div>
                    <div className="flex items-center gap-1">
                      <PermissionGate permission="mobile_config.update">
                        <Button
                          size="sm"
                          variant="ghost"
                          title={slide.isEnabled ? 'Disable' : 'Enable'}
                          onClick={() => toggleSlideMutation.mutate(slide)}
                        >
                          <Power
                            className={`h-4 w-4 ${
                              slide.isEnabled
                                ? 'text-emerald-600'
                                : 'text-muted-foreground'
                            }`}
                          />
                        </Button>
                        <Button
                          size="sm"
                          variant="ghost"
                          onClick={() => openEdit(slide)}
                        >
                          <Pencil className="h-4 w-4" />
                        </Button>
                        <Button
                          size="sm"
                          variant="ghost"
                          onClick={() => setDeleteTarget(slide)}
                        >
                          <Trash2 className="h-4 w-4 text-destructive" />
                        </Button>
                      </PermissionGate>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </Card>

          {/* Version History */}
          <Card className="p-4">
            <h2 className="mb-3 font-semibold">Published & Version History</h2>
            <div className="space-y-2">
              {(versionsQuery.data ?? []).map((v) => (
                <div
                  key={v.id}
                  className="flex items-center justify-between rounded-lg border px-3 py-2 text-sm"
                >
                  <div>
                    <div className="flex items-center gap-2">
                      <span className="font-semibold">v{v.version}</span>
                      <StatusBadge status={v.status} />
                      <span className="text-xs text-muted-foreground">
                        {v._count?.slides ?? 0} slides
                      </span>
                    </div>
                    {v.changeNote && (
                      <p className="text-xs text-muted-foreground">
                        {v.changeNote}
                      </p>
                    )}
                  </div>
                  {v.status !== 'DRAFT' && v.status !== 'PUBLISHED' && (
                    <PermissionGate permission="mobile_config.publish">
                      <Button
                        size="sm"
                        variant="outline"
                        onClick={() => setRollbackTarget(v)}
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
        </div>

        {/* Right: Live Mobile Phone Preview */}
        <div className="lg:col-span-5">
          <Card className="sticky top-6 p-4">
            <div className="mb-3 flex items-center justify-between">
              <div className="flex items-center gap-2 font-semibold text-sm">
                <Eye className="h-4 w-4 text-primary" />
                Live Mobile Preview
              </div>
              <div className="flex gap-1">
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
            </div>

            {activePreview ? (
              <div className="mx-auto w-[280px] overflow-hidden rounded-[32px] border-4 border-slate-800 bg-slate-950 shadow-xl">
                <div
                  dir={previewLocale === 'ar' ? 'rtl' : 'ltr'}
                  className="relative flex h-[500px] flex-col justify-between p-5 text-white"
                >
                  <img
                    src={activePreview.imageUrl}
                    alt={activePreview.titleEn}
                    className="absolute inset-0 h-full w-full"
                    style={{
                      objectFit: activePreview.imageFit as 'cover' | 'contain' | 'fill',
                      objectPosition: activePreview.imageAlignment,
                    }}
                  />
                  <div
                    className="absolute inset-0"
                    style={{
                      background: `linear-gradient(to bottom, ${activePreview.overlayColor}55 0%, ${activePreview.overlayColor}22 35%, ${activePreview.overlayColor}dd 75%, ${activePreview.overlayColor}f2 100%)`,
                      opacity: Math.max(0.35, activePreview.overlayOpacity + 0.25),
                    }}
                  />

                  <div className="relative z-10 flex justify-start">
                    {activePreview.showSkip && (
                      <span className="rounded-full bg-black/30 px-3 py-1 text-xs font-medium">
                        {previewLocale === 'ar' ? 'تخطي' : 'Skip'}
                      </span>
                    )}
                  </div>

                  <div className="relative z-10 space-y-3">
                    <h3 className="text-lg font-bold leading-snug">
                      {previewLocale === 'ar'
                        ? activePreview.titleAr
                        : activePreview.titleEn}
                    </h3>
                    <p className="text-xs leading-relaxed text-white/90">
                      {previewLocale === 'ar'
                        ? activePreview.descriptionAr
                        : activePreview.descriptionEn}
                    </p>
                    <div className="flex gap-1.5 pt-1">
                      {enabledSlides.map((s, i) => (
                        <button
                          key={s.id}
                          type="button"
                          onClick={() => setPreviewIdx(i)}
                          className={`h-1.5 rounded-full transition-all ${
                            i === previewIdx
                              ? 'w-6 bg-white'
                              : 'w-2 bg-white/40'
                          }`}
                        />
                      ))}
                    </div>
                    <div className="rounded-xl bg-blue-600 py-2.5 text-center text-xs font-bold">
                      {previewLocale === 'ar'
                        ? activePreview.ctaLabelAr
                        : activePreview.ctaLabelEn}
                    </div>
                  </div>
                </div>
              </div>
            ) : (
              <p className="py-12 text-center text-sm text-muted-foreground">
                Enable at least one slide to preview.
              </p>
            )}
          </Card>
        </div>
      </div>

      {/* Create / Edit Slide Modal */}
      <Modal
        open={modalOpen}
        onClose={() => setModalOpen(false)}
        title={editingSlide ? 'Edit Onboarding Slide' : 'Create Onboarding Slide'}
        maxWidth="max-w-2xl"
      >
        <div className="space-y-4">
          <ImageUploadField
            label="Background Image (Required)"
            value={form.imageUrl}
            folder="onboarding"
            helperText="Recommended portrait 1080×1920 JPEG/PNG/WebP (max 5 MB)."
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
              <label className="text-xs font-semibold">Title (English)</label>
              <Input
                value={form.titleEn}
                onChange={(e) => setForm({ ...form, titleEn: e.target.value })}
              />
            </div>
            <div>
              <label className="text-xs font-semibold">Title (Arabic)</label>
              <Input
                dir="rtl"
                value={form.titleAr}
                onChange={(e) => setForm({ ...form, titleAr: e.target.value })}
              />
            </div>
            <div>
              <label className="text-xs font-semibold">
                Description (English)
              </label>
              <Textarea
                rows={3}
                value={form.descriptionEn}
                onChange={(e) =>
                  setForm({ ...form, descriptionEn: e.target.value })
                }
              />
            </div>
            <div>
              <label className="text-xs font-semibold">
                Description (Arabic)
              </label>
              <Textarea
                dir="rtl"
                rows={3}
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
              <label className="text-xs font-semibold">CTA Action</label>
              <Select
                value={form.ctaAction}
                onChange={(e) =>
                  setForm({ ...form, ctaAction: e.target.value })
                }
              >
                <option value="next">Next Slide</option>
                <option value="get_started">Get Started (Sign Up)</option>
                <option value="login">Go to Login</option>
                <option value="home">Go to Home</option>
                <option value="route">Custom App Route</option>
              </Select>
            </div>
            <div>
              <label className="text-xs font-semibold">
                Custom Route (Optional)
              </label>
              <Input
                value={form.ctaRoute}
                placeholder="/sign-up"
                onChange={(e) => setForm({ ...form, ctaRoute: e.target.value })}
              />
            </div>
            <div>
              <label className="text-xs font-semibold">Image Fit</label>
              <Select
                value={form.imageFit}
                onChange={(e) => setForm({ ...form, imageFit: e.target.value })}
              >
                <option value="cover">Cover (Full Bleed)</option>
                <option value="contain">Contain</option>
                <option value="fill">Fill</option>
              </Select>
            </div>
            <div>
              <label className="text-xs font-semibold">Image Alignment</label>
              <Select
                value={form.imageAlignment}
                onChange={(e) =>
                  setForm({ ...form, imageAlignment: e.target.value })
                }
              >
                <option value="center">Center</option>
                <option value="top">Top</option>
                <option value="bottom">Bottom</option>
              </Select>
            </div>
            <div>
              <label className="text-xs font-semibold">Overlay Color</label>
              <div className="flex gap-2">
                <input
                  type="color"
                  value={form.overlayColor}
                  onChange={(e) =>
                    setForm({ ...form, overlayColor: e.target.value })
                  }
                  className="h-9 w-12 rounded border"
                />
                <Input
                  value={form.overlayColor}
                  onChange={(e) =>
                    setForm({ ...form, overlayColor: e.target.value })
                  }
                />
              </div>
            </div>
            <div>
              <label className="text-xs font-semibold">
                Overlay Opacity ({Math.round(form.overlayOpacity * 100)}%)
              </label>
              <input
                type="range"
                min={0.1}
                max={0.9}
                step={0.05}
                value={form.overlayOpacity}
                onChange={(e) =>
                  setForm({ ...form, overlayOpacity: Number(e.target.value) })
                }
                className="mt-2 w-full"
              />
            </div>
            <div>
              <label className="text-xs font-semibold">Publish Start Date</label>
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

          <div className="flex items-center gap-6">
            <label className="flex items-center gap-2 text-sm">
              <input
                type="checkbox"
                checked={form.showSkip}
                onChange={(e) =>
                  setForm({ ...form, showSkip: e.target.checked })
                }
              />
              Show Skip Button
            </label>
            <label className="flex items-center gap-2 text-sm">
              <input
                type="checkbox"
                checked={form.isEnabled}
                onChange={(e) =>
                  setForm({ ...form, isEnabled: e.target.checked })
                }
              />
              Enabled
            </label>
          </div>

          <div className="flex justify-end gap-2 pt-2">
            <Button variant="outline" onClick={() => setModalOpen(false)}>
              Cancel
            </Button>
            <Button
              disabled={
                !form.titleEn.trim() ||
                !form.titleAr.trim() ||
                !form.imageUrl.trim() ||
                saveSlideMutation.isPending
              }
              onClick={() => saveSlideMutation.mutate()}
            >
              {editingSlide ? 'Save Changes' : 'Create Slide'}
            </Button>
          </div>
        </div>
      </Modal>

      {/* Publish Confirmation Modal */}
      <Modal
        open={publishModalOpen}
        onClose={() => setPublishModalOpen(false)}
        title="Publish Onboarding Version"
      >
        <div className="space-y-4">
          <p className="text-sm text-muted-foreground">
            Publishing makes v{draftQuery.data?.version} immediately live for
            mobile users and invalidates the Redis cache.
          </p>
          <div>
            <label className="text-xs font-semibold">Release Note</label>
            <Input
              value={publishNote}
              onChange={(e) => setPublishNote(e.target.value)}
              placeholder="e.g. Updated Ramadan onboarding imagery"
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
        title="Delete Onboarding Slide"
        description={`Remove "${deleteTarget?.titleEn}" from the active draft?`}
        confirmLabel="Delete"
        destructive
        loading={deleteSlideMutation.isPending}
        onConfirm={() => {
          if (deleteTarget) deleteSlideMutation.mutate(deleteTarget.id);
        }}
      />

      <ConfirmDialog
        open={!!rollbackTarget}
        onClose={() => setRollbackTarget(null)}
        title="Rollback Onboarding Version"
        description={`Publish a new version restoring all slides from v${rollbackTarget?.version}?`}
        confirmLabel="Rollback & Publish"
        loading={rollbackMutation.isPending}
        onConfirm={() => {
          if (rollbackTarget) rollbackMutation.mutate(rollbackTarget.id);
        }}
      />
    </div>
  );
}
