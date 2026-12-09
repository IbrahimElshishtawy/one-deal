import React, { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  GripVertical,
  LayoutGrid,
  Palette,
  Pencil,
  Plus,
  Power,
  Save,
  Sparkles,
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
  Textarea,
} from '../../components/ui';
import { ImageUploadField } from '../../components/ImageUploadField';
import { useToast } from '../../components/ToastContext';

export type BannerTemplate =
  | 'hero_overlay'
  | 'split_card'
  | 'glass_card'
  | 'minimal_card'
  | 'image_only';

export type BannerGradientDirection = 'horizontal' | 'vertical' | 'diagonal';
export type BannerCtaStyle = 'pill' | 'rounded' | 'outline' | 'none';
export type BannerTextAlign = 'start' | 'center' | 'end';
export type BannerHeightPreset = 'compact' | 'standard' | 'tall';

export interface BannerStyleConfig {
  template: BannerTemplate;
  borderRadius: number;
  heightPreset: BannerHeightPreset;
  secondaryColor: string;
  gradientDirection: BannerGradientDirection;
  overlayOpacity: number;
  textColor: string;
  textAlign: BannerTextAlign;
  badgeAr: string;
  badgeEn: string;
  badgeColor: string;
  ctaStyle: BannerCtaStyle;
  ctaBgColor: string;
  ctaTextColor: string;
}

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
  styleConfig?: Partial<BannerStyleConfig> | null;
  sortOrder: number;
  isEnabled: boolean;
  startsAt: string | null;
  endsAt: string | null;
}

interface BannerSectionSettings {
  layout: 'carousel' | 'single' | 'compact_strip' | 'grid_2col';
  isEnabled: boolean;
  itemLimit: number;
  settings: {
    autoPlaySeconds?: number;
    showIndicators?: boolean;
    indicatorStyle?: 'pill' | 'dots' | 'bar' | 'none';
    heightPreset?: BannerHeightPreset;
    viewportFraction?: number;
  };
}

const DEFAULT_STYLE: BannerStyleConfig = {
  template: 'hero_overlay',
  borderRadius: 20,
  heightPreset: 'standard',
  secondaryColor: '#1E3A8A',
  gradientDirection: 'horizontal',
  overlayOpacity: 0.72,
  textColor: '#FFFFFF',
  textAlign: 'start',
  badgeAr: '',
  badgeEn: '',
  badgeColor: '#1E3A8A',
  ctaStyle: 'pill',
  ctaBgColor: '#FFFFFF',
  ctaTextColor: '#0F2A56',
};

const TEMPLATE_OPTIONS: {
  value: BannerTemplate;
  label: string;
  desc: string;
}[] = [
  {
    value: 'hero_overlay',
    label: 'Hero Overlay',
    desc: 'Full-bleed image with gradient overlay, badge & CTA',
  },
  {
    value: 'split_card',
    label: 'Split Card',
    desc: 'Half colored content panel + half product/promo image',
  },
  {
    value: 'glass_card',
    label: 'Glass Card',
    desc: 'Background image with frosted glass text card',
  },
  {
    value: 'minimal_card',
    label: 'Minimal Gradient',
    desc: 'Clean gradient card with badge, bold text & thumbnail',
  },
  {
    value: 'image_only',
    label: 'Image Only',
    desc: 'Pure artwork banner with optional floating CTA button',
  },
];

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
  styleConfig: { ...DEFAULT_STYLE },
  isEnabled: true,
  startsAt: '',
  endsAt: '',
};

function mergeStyle(raw?: Partial<BannerStyleConfig> | null): BannerStyleConfig {
  return {
    ...DEFAULT_STYLE,
    ...(raw ?? {}),
  };
}

function BannerLivePreview({
  form,
  previewArabic,
}: {
  form: typeof EMPTY_FORM;
  previewArabic: boolean;
}) {
  const s = form.styleConfig;
  const title = previewArabic
    ? form.titleAr || 'عنوان الإعلان الترويجي'
    : form.titleEn || 'Promotional Banner Title';
  const desc = previewArabic ? form.descriptionAr : form.descriptionEn;
  const badge = previewArabic ? s.badgeAr : s.badgeEn;
  const cta = previewArabic ? form.ctaLabelAr : form.ctaLabelEn;

  const heightPx =
    s.heightPreset === 'compact' ? 132 : s.heightPreset === 'tall' ? 210 : 172;
  const gradientAngle =
    s.gradientDirection === 'vertical'
      ? '180deg'
      : s.gradientDirection === 'diagonal'
        ? '135deg'
        : previewArabic
          ? '270deg'
          : '90deg';
  const alignClass =
    s.textAlign === 'center'
      ? 'items-center text-center'
      : s.textAlign === 'end'
        ? 'items-end text-end'
        : 'items-start text-start';

  const ctaElement =
    s.ctaStyle !== 'none' && cta.trim() ? (
      <span
        className="mt-2 inline-flex items-center px-3 py-1 text-xs font-bold shadow-sm"
        style={{
          borderRadius: s.ctaStyle === 'pill' ? 999 : 10,
          backgroundColor:
            s.ctaStyle === 'outline' ? 'transparent' : s.ctaBgColor,
          color: s.ctaStyle === 'outline' ? s.textColor : s.ctaTextColor,
          border:
            s.ctaStyle === 'outline' ? `1.5px solid ${s.textColor}` : 'none',
        }}
      >
        {cta}
      </span>
    ) : null;

  return (
    <div
      dir={previewArabic ? 'rtl' : 'ltr'}
      className="relative w-full overflow-hidden shadow-md transition-all"
      style={{
        height: `${heightPx}px`,
        borderRadius: `${s.borderRadius}px`,
        background: `linear-gradient(${gradientAngle}, ${form.backgroundColor}, ${s.secondaryColor})`,
      }}
    >
      {s.template === 'split_card' ? (
        <div className="flex h-full w-full">
          <div
            className={`flex w-3/5 flex-col justify-center p-4 ${alignClass}`}
            style={{ color: s.textColor }}
          >
            {badge.trim() && (
              <span
                className="mb-1.5 inline-block rounded-full px-2.5 py-0.5 text-[10px] font-bold text-white"
                style={{ backgroundColor: s.badgeColor }}
              >
                {badge}
              </span>
            )}
            <p className="line-clamp-2 text-sm font-extrabold leading-snug">
              {title}
            </p>
            {desc.trim() && (
              <p className="mt-1 line-clamp-2 text-[11px] opacity-90">{desc}</p>
            )}
            {ctaElement}
          </div>
          <div className="relative w-2/5 bg-black/15">
            {form.imageUrl.trim() ? (
              <img
                src={form.imageUrl}
                alt={title}
                className="h-full w-full object-cover"
              />
            ) : (
              <div className="flex h-full items-center justify-center text-[11px] text-white/60">
                Image
              </div>
            )}
          </div>
        </div>
      ) : s.template === 'minimal_card' ? (
        <div className="flex h-full items-center justify-between gap-3 p-4">
          <div
            className={`flex flex-1 flex-col justify-center ${alignClass}`}
            style={{ color: s.textColor }}
          >
            {badge.trim() && (
              <span
                className="mb-1.5 inline-block rounded-full px-2.5 py-0.5 text-[10px] font-bold text-white"
                style={{ backgroundColor: s.badgeColor }}
              >
                {badge}
              </span>
            )}
            <p className="line-clamp-2 text-sm font-extrabold leading-snug">
              {title}
            </p>
            {desc.trim() && (
              <p className="mt-1 line-clamp-2 text-[11px] opacity-90">{desc}</p>
            )}
            {ctaElement}
          </div>
          {form.imageUrl.trim() && (
            <img
              src={form.imageUrl}
              alt={title}
              className="h-24 w-24 shrink-0 rounded-2xl object-cover shadow-md ring-2 ring-white/25"
            />
          )}
        </div>
      ) : (
        <>
          {form.imageUrl.trim() && (
            <img
              src={form.imageUrl}
              alt={title}
              className="absolute inset-0 h-full w-full object-cover"
            />
          )}
          {s.template !== 'image_only' && (
            <div
              className="absolute inset-0"
              style={{
                background: `linear-gradient(${gradientAngle}, ${form.backgroundColor}, ${s.secondaryColor})`,
                opacity: s.overlayOpacity,
              }}
            />
          )}
          {s.template === 'image_only' ? (
            <div className="relative flex h-full flex-col justify-between p-3">
              <div>
                {badge.trim() && (
                  <span
                    className="inline-block rounded-full px-2.5 py-0.5 text-[10px] font-bold text-white shadow"
                    style={{ backgroundColor: s.badgeColor }}
                  >
                    {badge}
                  </span>
                )}
              </div>
              <div className="flex justify-end">{ctaElement}</div>
            </div>
          ) : s.template === 'glass_card' ? (
            <div className="relative flex h-full items-center p-3">
              <div
                className={`flex w-full flex-col justify-center rounded-2xl border border-white/20 bg-black/35 p-3 backdrop-blur-md ${alignClass}`}
                style={{ color: s.textColor }}
              >
                {badge.trim() && (
                  <span
                    className="mb-1 inline-block rounded-full px-2.5 py-0.5 text-[10px] font-bold text-white"
                    style={{ backgroundColor: s.badgeColor }}
                  >
                    {badge}
                  </span>
                )}
                <p className="line-clamp-2 text-sm font-extrabold leading-snug">
                  {title}
                </p>
                {desc.trim() && (
                  <p className="mt-0.5 line-clamp-2 text-[11px] opacity-90">
                    {desc}
                  </p>
                )}
                {ctaElement}
              </div>
            </div>
          ) : (
            <div
              className={`relative flex h-full flex-col justify-center p-4 ${alignClass}`}
              style={{ color: s.textColor }}
            >
              {badge.trim() && (
                <span
                  className="mb-1.5 inline-block rounded-full px-2.5 py-0.5 text-[10px] font-bold text-white shadow-sm"
                  style={{ backgroundColor: s.badgeColor }}
                >
                  {badge}
                </span>
              )}
              <p className="line-clamp-2 text-base font-extrabold leading-snug">
                {title}
              </p>
              {desc.trim() && (
                <p className="mt-1 line-clamp-2 text-xs opacity-90">{desc}</p>
              )}
              {ctaElement}
            </div>
          )}
        </>
      )}
    </div>
  );
}

export function HomeBannersPage() {
  const qc = useQueryClient();
  const { notify } = useToast();
  const [modalOpen, setModalOpen] = useState(false);
  const [editing, setEditing] = useState<HomeBanner | null>(null);
  const [form, setForm] = useState(EMPTY_FORM);
  const [previewArabic, setPreviewArabic] = useState(true);
  const [modalTab, setModalTab] = useState<'content' | 'design'>('content');
  const [dragId, setDragId] = useState<string | null>(null);
  const [deleteTarget, setDeleteTarget] = useState<HomeBanner | null>(null);

  const [sectionForm, setSectionForm] = useState<BannerSectionSettings>({
    layout: 'carousel',
    isEnabled: true,
    itemLimit: 5,
    settings: {
      autoPlaySeconds: 5,
      showIndicators: true,
      indicatorStyle: 'pill',
      heightPreset: 'standard',
      viewportFraction: 0.92,
    },
  });

  const query = useQuery({
    queryKey: ['admin-home-banners'],
    queryFn: ({ signal }) =>
      apiClient.get<HomeBanner[]>('/admin/home-banners', undefined, { signal }),
  });

  const sectionQuery = useQuery({
    queryKey: ['admin-home-banners-section-settings'],
    queryFn: ({ signal }) =>
      apiClient.get<BannerSectionSettings>(
        '/admin/home-banners/section-settings',
        undefined,
        { signal },
      ),
  });

  useEffect(() => {
    if (sectionQuery.data) {
      setSectionForm({
        layout: sectionQuery.data.layout ?? 'carousel',
        isEnabled: sectionQuery.data.isEnabled ?? true,
        itemLimit: sectionQuery.data.itemLimit ?? 5,
        settings: {
          autoPlaySeconds: sectionQuery.data.settings?.autoPlaySeconds ?? 5,
          showIndicators: sectionQuery.data.settings?.showIndicators ?? true,
          indicatorStyle: sectionQuery.data.settings?.indicatorStyle ?? 'pill',
          heightPreset: sectionQuery.data.settings?.heightPreset ?? 'standard',
          viewportFraction:
            sectionQuery.data.settings?.viewportFraction ?? 0.92,
        },
      });
    }
  }, [sectionQuery.data]);

  const saveSectionMutation = useMutation({
    mutationFn: () =>
      apiClient.patch('/admin/home-banners/section-settings', sectionForm),
    onSuccess: () => {
      qc.invalidateQueries({
        queryKey: ['admin-home-banners-section-settings'],
      });
      notify('Banner section display settings saved & published');
    },
    onError: (err: Error) => notify(err.message, 'error'),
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
        styleConfig: form.styleConfig,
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

  const updateStyle = <K extends keyof BannerStyleConfig>(
    key: K,
    value: BannerStyleConfig[K],
  ) => {
    setForm((prev) => ({
      ...prev,
      styleConfig: {
        ...prev.styleConfig,
        [key]: value,
      },
    }));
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
            Promotional Banners & Design Studio
          </h1>
          <p className="text-sm text-muted-foreground">
            Control the Home Ads section layout, design templates, shapes,
            gradients, badges, and CTA buttons in real time.
          </p>
        </div>
        <PermissionGate permission="mobile_config.update">
          <Button
            onClick={() => {
              setEditing(null);
              setForm(EMPTY_FORM);
              setModalTab('content');
              setModalOpen(true);
            }}
          >
            <Plus className="me-1.5 h-4 w-4" />
            Add Banner
          </Button>
        </PermissionGate>
      </div>

      {/* Section Display & Layout Settings */}
      <Card className="p-4">
        <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
          <div className="flex items-center gap-2">
            <LayoutGrid className="h-4 w-4 text-primary" />
            <h2 className="text-sm font-bold">
              Home Ads Section Display Settings
            </h2>
          </div>
          <PermissionGate permission="mobile_config.update">
            <Button
              size="sm"
              disabled={saveSectionMutation.isPending}
              onClick={() => saveSectionMutation.mutate()}
            >
              <Save className="me-1.5 h-3.5 w-3.5" />
              Save Section Layout
            </Button>
          </PermissionGate>
        </div>

        <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-5">
          <div>
            <label className="text-xs font-semibold">Section Layout</label>
            <Select
              value={sectionForm.layout}
              onChange={(e) =>
                setSectionForm((prev) => ({
                  ...prev,
                  layout: e.target.value as BannerSectionSettings['layout'],
                }))
              }
            >
              <option value="carousel">Carousel Slider</option>
              <option value="single">Single Hero Banner</option>
              <option value="compact_strip">Compact Strip</option>
              <option value="grid_2col">2-Column Grid</option>
            </Select>
          </div>
          <div>
            <label className="text-xs font-semibold">Banner Height</label>
            <Select
              value={sectionForm.settings.heightPreset ?? 'standard'}
              onChange={(e) =>
                setSectionForm((prev) => ({
                  ...prev,
                  settings: {
                    ...prev.settings,
                    heightPreset: e.target.value as BannerHeightPreset,
                  },
                }))
              }
            >
              <option value="compact">Compact (132px)</option>
              <option value="standard">Standard (176px)</option>
              <option value="tall">Tall Hero (216px)</option>
            </Select>
          </div>
          <div>
            <label className="text-xs font-semibold">Auto-Play Interval</label>
            <Select
              value={String(sectionForm.settings.autoPlaySeconds ?? 5)}
              onChange={(e) =>
                setSectionForm((prev) => ({
                  ...prev,
                  settings: {
                    ...prev.settings,
                    autoPlaySeconds: Number(e.target.value),
                  },
                }))
              }
            >
              <option value="0">Off (Manual swipe)</option>
              <option value="3">Every 3 seconds</option>
              <option value="5">Every 5 seconds</option>
              <option value="8">Every 8 seconds</option>
            </Select>
          </div>
          <div>
            <label className="text-xs font-semibold">Indicator Style</label>
            <Select
              value={sectionForm.settings.indicatorStyle ?? 'pill'}
              onChange={(e) =>
                setSectionForm((prev) => ({
                  ...prev,
                  settings: {
                    ...prev.settings,
                    indicatorStyle: e.target.value as
                      | 'pill'
                      | 'dots'
                      | 'bar'
                      | 'none',
                    showIndicators: e.target.value !== 'none',
                  },
                }))
              }
            >
              <option value="pill">Animated Pill</option>
              <option value="dots">Minimal Dots</option>
              <option value="bar">Progress Bar</option>
              <option value="none">Hidden</option>
            </Select>
          </div>
          <div>
            <label className="text-xs font-semibold">Max Banners Shown</label>
            <Input
              type="number"
              min={1}
              max={20}
              value={sectionForm.itemLimit}
              onChange={(e) =>
                setSectionForm((prev) => ({
                  ...prev,
                  itemLimit: Math.max(1, Math.min(20, Number(e.target.value) || 5)),
                }))
              }
            />
          </div>
        </div>
      </Card>

      {/* Banners List */}
      <Card className="p-4">
        <div className="space-y-3">
          {banners.map((b, idx) => {
            const style = mergeStyle(b.styleConfig);
            return (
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
                <div
                  className="relative h-14 w-24 shrink-0 overflow-hidden"
                  style={{
                    borderRadius: `${Math.min(14, style.borderRadius)}px`,
                    backgroundColor: b.backgroundColor,
                  }}
                >
                  {b.imageUrl && (
                    <img
                      src={b.imageUrl}
                      alt={b.titleEn}
                      className="h-full w-full object-cover"
                    />
                  )}
                </div>
                <div className="min-w-0 flex-1">
                  <div className="flex flex-wrap items-center gap-2">
                    <p className="truncate text-sm font-semibold">
                      #{idx + 1} {b.titleEn}
                    </p>
                    <span className="rounded-full bg-primary/10 px-2 py-0.5 text-[10px] font-semibold text-primary">
                      {style.template.replace('_', ' ')}
                    </span>
                    <span className="rounded-full bg-muted px-2 py-0.5 text-[10px] text-muted-foreground">
                      radius {style.borderRadius}px
                    </span>
                  </div>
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
                          styleConfig: mergeStyle(b.styleConfig),
                          isEnabled: b.isEnabled,
                          startsAt: b.startsAt ? b.startsAt.slice(0, 16) : '',
                          endsAt: b.endsAt ? b.endsAt.slice(0, 16) : '',
                        });
                        setModalTab('content');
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
            );
          })}
        </div>
      </Card>

      {/* Add / Edit Banner Modal */}
      <Modal
        open={modalOpen}
        onClose={() => setModalOpen(false)}
        title={
          editing ? 'Edit Promotional Banner' : 'Create Promotional Banner'
        }
        maxWidth="max-w-3xl"
      >
        <div className="space-y-4">
          {/* Live Mobile Preview */}
          <div className="rounded-xl border bg-muted/30 p-3">
            <div className="mb-2 flex items-center justify-between">
              <span className="flex items-center gap-1.5 text-xs font-bold text-muted-foreground">
                <Sparkles className="h-3.5 w-3.5 text-primary" />
                Live Mobile Preview
              </span>
              <div className="flex gap-1">
                <Button
                  size="sm"
                  variant={previewArabic ? 'primary' : 'outline'}
                  onClick={() => setPreviewArabic(true)}
                >
                  AR (RTL)
                </Button>
                <Button
                  size="sm"
                  variant={!previewArabic ? 'primary' : 'outline'}
                  onClick={() => setPreviewArabic(false)}
                >
                  EN (LTR)
                </Button>
              </div>
            </div>
            <div className="mx-auto max-w-md">
              <BannerLivePreview form={form} previewArabic={previewArabic} />
            </div>
          </div>

          {/* Modal Tabs: Content vs Design & Shape */}
          <div className="flex gap-2 border-b pb-2">
            <Button
              size="sm"
              variant={modalTab === 'content' ? 'primary' : 'outline'}
              onClick={() => setModalTab('content')}
            >
              Content & Routing
            </Button>
            <Button
              size="sm"
              variant={modalTab === 'design' ? 'primary' : 'outline'}
              onClick={() => setModalTab('design')}
            >
              <Palette className="me-1.5 h-3.5 w-3.5" />
              Design & Shape
            </Button>
          </div>

          {modalTab === 'content' ? (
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
                    onChange={(e) =>
                      setForm({ ...form, titleEn: e.target.value })
                    }
                  />
                </div>
                <div>
                  <label className="text-xs font-semibold">Title (AR)</label>
                  <Input
                    dir="rtl"
                    value={form.titleAr}
                    onChange={(e) =>
                      setForm({ ...form, titleAr: e.target.value })
                    }
                  />
                </div>
                <div>
                  <label className="text-xs font-semibold">
                    Description (EN)
                  </label>
                  <Textarea
                    rows={2}
                    value={form.descriptionEn}
                    onChange={(e) =>
                      setForm({ ...form, descriptionEn: e.target.value })
                    }
                  />
                </div>
                <div>
                  <label className="text-xs font-semibold">
                    Description (AR)
                  </label>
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
                  <label className="text-xs font-semibold">
                    Badge Label (EN)
                  </label>
                  <Input
                    placeholder="e.g. Featured Offer"
                    value={form.styleConfig.badgeEn}
                    onChange={(e) => updateStyle('badgeEn', e.target.value)}
                  />
                </div>
                <div>
                  <label className="text-xs font-semibold">
                    Badge Label (AR)
                  </label>
                  <Input
                    dir="rtl"
                    placeholder="مثال: خامات التأسيس"
                    value={form.styleConfig.badgeAr}
                    onChange={(e) => updateStyle('badgeAr', e.target.value)}
                  />
                </div>
                <div>
                  <label className="text-xs font-semibold">
                    CTA Label (EN)
                  </label>
                  <Input
                    value={form.ctaLabelEn}
                    onChange={(e) =>
                      setForm({ ...form, ctaLabelEn: e.target.value })
                    }
                  />
                </div>
                <div>
                  <label className="text-xs font-semibold">
                    CTA Label (AR)
                  </label>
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
                    onChange={(e) =>
                      setForm({ ...form, ctaRoute: e.target.value })
                    }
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
                    onChange={(e) =>
                      setForm({ ...form, startsAt: e.target.value })
                    }
                  />
                </div>
                <div>
                  <label className="text-xs font-semibold">
                    Expiration Date
                  </label>
                  <Input
                    type="datetime-local"
                    value={form.endsAt}
                    onChange={(e) =>
                      setForm({ ...form, endsAt: e.target.value })
                    }
                  />
                </div>
              </div>
            </div>
          ) : (
            <div className="space-y-4">
              {/* Template Picker */}
              <div>
                <label className="mb-1.5 block text-xs font-semibold">
                  Card Shape & Design Template
                </label>
                <div className="grid gap-2 sm:grid-cols-3">
                  {TEMPLATE_OPTIONS.map((tpl) => {
                    const active = form.styleConfig.template === tpl.value;
                    return (
                      <button
                        key={tpl.value}
                        type="button"
                        onClick={() => updateStyle('template', tpl.value)}
                        className={`rounded-xl border p-2.5 text-start transition ${
                          active
                            ? 'border-primary bg-primary/10 ring-1 ring-primary'
                            : 'hover:bg-muted/50'
                        }`}
                      >
                        <p className="text-xs font-bold">{tpl.label}</p>
                        <p className="mt-0.5 text-[11px] text-muted-foreground">
                          {tpl.desc}
                        </p>
                      </button>
                    );
                  })}
                </div>
              </div>

              <div className="grid gap-3 sm:grid-cols-3">
                <div>
                  <label className="text-xs font-semibold">
                    Corner Radius ({form.styleConfig.borderRadius}px)
                  </label>
                  <input
                    type="range"
                    min={6}
                    max={32}
                    step={2}
                    value={form.styleConfig.borderRadius}
                    onChange={(e) =>
                      updateStyle('borderRadius', Number(e.target.value))
                    }
                    className="mt-2 w-full"
                  />
                </div>
                <div>
                  <label className="text-xs font-semibold">
                    Overlay Opacity (
                    {Math.round(form.styleConfig.overlayOpacity * 100)}%)
                  </label>
                  <input
                    type="range"
                    min={0}
                    max={95}
                    step={5}
                    value={Math.round(form.styleConfig.overlayOpacity * 100)}
                    onChange={(e) =>
                      updateStyle(
                        'overlayOpacity',
                        Number(e.target.value) / 100,
                      )
                    }
                    className="mt-2 w-full"
                  />
                </div>
                <div>
                  <label className="text-xs font-semibold">Card Height</label>
                  <Select
                    value={form.styleConfig.heightPreset}
                    onChange={(e) =>
                      updateStyle(
                        'heightPreset',
                        e.target.value as BannerHeightPreset,
                      )
                    }
                  >
                    <option value="compact">Compact (132px)</option>
                    <option value="standard">Standard (176px)</option>
                    <option value="tall">Tall Hero (216px)</option>
                  </Select>
                </div>

                <div>
                  <label className="text-xs font-semibold">Primary Color</label>
                  <div className="mt-1 flex items-center gap-2">
                    <input
                      type="color"
                      value={form.backgroundColor}
                      onChange={(e) =>
                        setForm({ ...form, backgroundColor: e.target.value })
                      }
                      className="h-9 w-11 cursor-pointer rounded border"
                    />
                    <Input
                      value={form.backgroundColor}
                      onChange={(e) =>
                        setForm({ ...form, backgroundColor: e.target.value })
                      }
                    />
                  </div>
                </div>
                <div>
                  <label className="text-xs font-semibold">
                    Gradient Secondary Color
                  </label>
                  <div className="mt-1 flex items-center gap-2">
                    <input
                      type="color"
                      value={form.styleConfig.secondaryColor}
                      onChange={(e) =>
                        updateStyle('secondaryColor', e.target.value)
                      }
                      className="h-9 w-11 cursor-pointer rounded border"
                    />
                    <Input
                      value={form.styleConfig.secondaryColor}
                      onChange={(e) =>
                        updateStyle('secondaryColor', e.target.value)
                      }
                    />
                  </div>
                </div>
                <div>
                  <label className="text-xs font-semibold">
                    Gradient Direction
                  </label>
                  <Select
                    value={form.styleConfig.gradientDirection}
                    onChange={(e) =>
                      updateStyle(
                        'gradientDirection',
                        e.target.value as BannerGradientDirection,
                      )
                    }
                  >
                    <option value="horizontal">Horizontal</option>
                    <option value="vertical">Vertical</option>
                    <option value="diagonal">Diagonal</option>
                  </Select>
                </div>

                <div>
                  <label className="text-xs font-semibold">Text Color</label>
                  <div className="mt-1 flex items-center gap-2">
                    <input
                      type="color"
                      value={form.styleConfig.textColor}
                      onChange={(e) => updateStyle('textColor', e.target.value)}
                      className="h-9 w-11 cursor-pointer rounded border"
                    />
                    <Input
                      value={form.styleConfig.textColor}
                      onChange={(e) => updateStyle('textColor', e.target.value)}
                    />
                  </div>
                </div>
                <div>
                  <label className="text-xs font-semibold">Badge Color</label>
                  <div className="mt-1 flex items-center gap-2">
                    <input
                      type="color"
                      value={form.styleConfig.badgeColor}
                      onChange={(e) =>
                        updateStyle('badgeColor', e.target.value)
                      }
                      className="h-9 w-11 cursor-pointer rounded border"
                    />
                    <Input
                      value={form.styleConfig.badgeColor}
                      onChange={(e) =>
                        updateStyle('badgeColor', e.target.value)
                      }
                    />
                  </div>
                </div>
                <div>
                  <label className="text-xs font-semibold">
                    Text Alignment
                  </label>
                  <Select
                    value={form.styleConfig.textAlign}
                    onChange={(e) =>
                      updateStyle(
                        'textAlign',
                        e.target.value as BannerTextAlign,
                      )
                    }
                  >
                    <option value="start">Start (Right in AR)</option>
                    <option value="center">Center</option>
                    <option value="end">End (Left in AR)</option>
                  </Select>
                </div>

                <div>
                  <label className="text-xs font-semibold">
                    CTA Button Style
                  </label>
                  <Select
                    value={form.styleConfig.ctaStyle}
                    onChange={(e) =>
                      updateStyle('ctaStyle', e.target.value as BannerCtaStyle)
                    }
                  >
                    <option value="pill">Pill Button</option>
                    <option value="rounded">Rounded Rectangle</option>
                    <option value="outline">Outline</option>
                    <option value="none">Hidden</option>
                  </Select>
                </div>
                <div>
                  <label className="text-xs font-semibold">
                    CTA Background
                  </label>
                  <div className="mt-1 flex items-center gap-2">
                    <input
                      type="color"
                      value={form.styleConfig.ctaBgColor}
                      onChange={(e) =>
                        updateStyle('ctaBgColor', e.target.value)
                      }
                      className="h-9 w-11 cursor-pointer rounded border"
                    />
                    <Input
                      value={form.styleConfig.ctaBgColor}
                      onChange={(e) =>
                        updateStyle('ctaBgColor', e.target.value)
                      }
                    />
                  </div>
                </div>
                <div>
                  <label className="text-xs font-semibold">
                    CTA Text Color
                  </label>
                  <div className="mt-1 flex items-center gap-2">
                    <input
                      type="color"
                      value={form.styleConfig.ctaTextColor}
                      onChange={(e) =>
                        updateStyle('ctaTextColor', e.target.value)
                      }
                      className="h-9 w-11 cursor-pointer rounded border"
                    />
                    <Input
                      value={form.styleConfig.ctaTextColor}
                      onChange={(e) =>
                        updateStyle('ctaTextColor', e.target.value)
                      }
                    />
                  </div>
                </div>
              </div>
            </div>
          )}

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
