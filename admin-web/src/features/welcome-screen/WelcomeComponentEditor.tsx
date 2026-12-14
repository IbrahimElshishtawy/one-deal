import React, { useEffect, useState } from 'react';
import { Button, Input, Modal, Select, Textarea } from '../../components/ui';
import { ImageUploadField } from '../../components/ImageUploadField';
import {
  WELCOME_COMPONENT_TYPES,
  type CreateWelcomeComponentPayload,
  type UpdateWelcomeComponentPayload,
  type WelcomeComponent,
  type WelcomeComponentType,
} from './welcomeScreenApi';
import { WelcomeScreenPreview } from './WelcomeScreenPreview';

interface WelcomeComponentEditorProps {
  open: boolean;
  component: WelcomeComponent | null;
  locale: 'ar' | 'en';
  saving: boolean;
  onClose: () => void;
  onSave: (
    payload: CreateWelcomeComponentPayload | UpdateWelcomeComponentPayload,
    media?: { url: string; storageKey?: string | null; altAr?: string; altEn?: string } | null,
  ) => Promise<void>;
}

const HEX_REGEX = /^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/;

export function WelcomeComponentEditor({
  open,
  component,
  locale,
  saving,
  onClose,
  onSave,
}: WelcomeComponentEditorProps) {
  const isEdit = Boolean(component);

  const [type, setType] = useState<WelcomeComponentType>('HERO_BANNER');
  const [stableKey, setStableKey] = useState('');
  const [isEnabled, setIsEnabled] = useState(true);
  const [isVisible, setIsVisible] = useState(true);
  const [titleAr, setTitleAr] = useState('');
  const [titleEn, setTitleEn] = useState('');
  const [subtitleAr, setSubtitleAr] = useState('');
  const [subtitleEn, setSubtitleEn] = useState('');
  const [bodyAr, setBodyAr] = useState('');
  const [bodyEn, setBodyEn] = useState('');
  const [ctaLabelAr, setCtaLabelAr] = useState('');
  const [ctaLabelEn, setCtaLabelEn] = useState('');
  const [navigationType, setNavigationType] = useState<
    'route' | 'url' | 'action' | 'none'
  >('route');
  const [navigationTarget, setNavigationTarget] = useState('');
  const [bgColor, setBgColor] = useState('');
  const [textColor, setTextColor] = useState('');
  const [accentColor, setAccentColor] = useState('');
  const [startsAt, setStartsAt] = useState('');
  const [endsAt, setEndsAt] = useState('');
  const [mediaUrl, setMediaUrl] = useState('');
  const [mediaStorageKey, setMediaStorageKey] = useState<string | null>(null);
  const [mediaAltEn, setMediaAltEn] = useState('');
  const [contentJson, setContentJson] = useState('{}');
  const [dirty, setDirty] = useState(false);
  const [validationError, setValidationError] = useState<string | null>(null);

  useEffect(() => {
    if (!open) return;
    setValidationError(null);
    setDirty(false);
    if (component) {
      setType(component.type);
      setStableKey(component.stableKey);
      setIsEnabled(component.isEnabled);
      setIsVisible(component.isVisible);
      setTitleAr(component.titleAr ?? '');
      setTitleEn(component.titleEn ?? '');
      setSubtitleAr(component.subtitleAr ?? '');
      setSubtitleEn(component.subtitleEn ?? '');
      setBodyAr(component.bodyAr ?? '');
      setBodyEn(component.bodyEn ?? '');
      setCtaLabelAr(component.ctaLabelAr ?? '');
      setCtaLabelEn(component.ctaLabelEn ?? '');
      setNavigationType(component.navigationType ?? 'route');
      setNavigationTarget(component.navigationTarget ?? '');
      const style = component.styleConfig ?? {};
      setBgColor(
        typeof style.backgroundColor === 'string' ? style.backgroundColor : '',
      );
      setTextColor(
        typeof style.textColor === 'string' ? style.textColor : '',
      );
      setAccentColor(
        typeof style.accentColor === 'string' ? style.accentColor : '',
      );
      setStartsAt(component.startsAt ? component.startsAt.slice(0, 16) : '');
      setEndsAt(component.endsAt ? component.endsAt.slice(0, 16) : '');
      const primary = component.media?.[0];
      setMediaUrl(primary?.url ?? '');
      setMediaStorageKey(primary?.storageKey ?? null);
      setMediaAltEn(primary?.altEn ?? '');
      setContentJson(JSON.stringify(component.contentConfig ?? {}, null, 2));
    } else {
      setType('HERO_BANNER');
      setStableKey('');
      setIsEnabled(true);
      setIsVisible(true);
      setTitleAr('');
      setTitleEn('');
      setSubtitleAr('');
      setSubtitleEn('');
      setBodyAr('');
      setBodyEn('');
      setCtaLabelAr('');
      setCtaLabelEn('');
      setNavigationType('route');
      setNavigationTarget('/sign-up');
      setBgColor('');
      setTextColor('');
      setAccentColor('');
      setStartsAt('');
      setEndsAt('');
      setMediaUrl('');
      setMediaStorageKey(null);
      setMediaAltEn('');
      setContentJson('{}');
    }
  }, [open, component]);

  const handleClose = () => {
    if (dirty && !window.confirm('You have unsaved changes. Discard them?')) {
      return;
    }
    onClose();
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setValidationError(null);

    if (navigationType === 'route' && navigationTarget.trim()) {
      if (!navigationTarget.trim().startsWith('/')) {
        setValidationError('Route navigation target must start with "/".');
        return;
      }
    }
    if (navigationType === 'url' && navigationTarget.trim()) {
      if (!navigationTarget.trim().startsWith('https://')) {
        setValidationError('External URL target must start with "https://".');
        return;
      }
    }
    if (bgColor && !HEX_REGEX.test(bgColor.trim())) {
      setValidationError('Background color must be a valid hex (e.g. #0B1B34).');
      return;
    }
    if (textColor && !HEX_REGEX.test(textColor.trim())) {
      setValidationError('Text color must be a valid hex (e.g. #FFFFFF).');
      return;
    }
    if (accentColor && !HEX_REGEX.test(accentColor.trim())) {
      setValidationError('Accent color must be a valid hex (e.g. #4285F4).');
      return;
    }
    if (startsAt && endsAt && new Date(endsAt) <= new Date(startsAt)) {
      setValidationError('End schedule date must be after start date.');
      return;
    }

    let parsedContent: Record<string, unknown> = {};
    try {
      const raw = JSON.parse(contentJson || '{}');
      if (typeof raw !== 'object' || raw === null || Array.isArray(raw)) {
        throw new Error('Content config must be a JSON object');
      }
      parsedContent = raw as Record<string, unknown>;
    } catch (err) {
      setValidationError(
        err instanceof Error ? err.message : 'Invalid JSON in contentConfig',
      );
      return;
    }

    const styleConfig: Record<string, unknown> = {};
    if (bgColor.trim()) styleConfig.backgroundColor = bgColor.trim();
    if (textColor.trim()) styleConfig.textColor = textColor.trim();
    if (accentColor.trim()) styleConfig.accentColor = accentColor.trim();

    const basePayload: UpdateWelcomeComponentPayload = {
      type,
      isEnabled,
      isVisible,
      titleAr: titleAr.trim() || undefined,
      titleEn: titleEn.trim() || undefined,
      subtitleAr: subtitleAr.trim() || undefined,
      subtitleEn: subtitleEn.trim() || undefined,
      bodyAr: bodyAr.trim() || undefined,
      bodyEn: bodyEn.trim() || undefined,
      ctaLabelAr: ctaLabelAr.trim() || undefined,
      ctaLabelEn: ctaLabelEn.trim() || undefined,
      navigationType,
      navigationTarget:
        navigationType === 'none' ? undefined : navigationTarget.trim() || undefined,
      styleConfig,
      contentConfig: parsedContent,
      startsAt: startsAt ? new Date(startsAt).toISOString() : null,
      endsAt: endsAt ? new Date(endsAt).toISOString() : null,
      ...(component ? { expectedRevision: component.revision } : {}),
    };

    const mediaPayload = mediaUrl.trim()
      ? {
          url: mediaUrl.trim(),
          storageKey: mediaStorageKey,
          altEn: mediaAltEn.trim() || titleEn.trim() || undefined,
          altAr: titleAr.trim() || undefined,
        }
      : null;

    if (isEdit) {
      await onSave(basePayload, mediaPayload);
    } else {
      const createPayload: CreateWelcomeComponentPayload = {
        ...basePayload,
        type,
        stableKey: stableKey.trim() || undefined,
        ...(mediaPayload
          ? {
              media: [
                {
                  slot: 'primary',
                  url: mediaPayload.url,
                  storageKey: mediaPayload.storageKey ?? undefined,
                  altEn: mediaPayload.altEn,
                  altAr: mediaPayload.altAr,
                },
              ],
            }
          : {}),
      };
      await onSave(createPayload, mediaPayload);
    }
    setDirty(false);
  };

  let previewContent: Record<string, unknown> = {};
  try {
    previewContent = JSON.parse(contentJson || '{}');
  } catch {
    previewContent = {};
  }

  const previewComponent: WelcomeComponent = {
    id: component?.id ?? 'preview-draft',
    stableKey: stableKey || 'preview',
    type,
    sortOrder: component?.sortOrder ?? 0,
    isEnabled: true,
    isVisible: true,
    titleAr: titleAr || null,
    titleEn: titleEn || null,
    subtitleAr: subtitleAr || null,
    subtitleEn: subtitleEn || null,
    bodyAr: bodyAr || null,
    bodyEn: bodyEn || null,
    ctaLabelAr: ctaLabelAr || null,
    ctaLabelEn: ctaLabelEn || null,
    navigationTarget: navigationTarget || null,
    navigationType,
    styleConfig: {
      ...(bgColor && HEX_REGEX.test(bgColor) ? { backgroundColor: bgColor } : {}),
      ...(textColor && HEX_REGEX.test(textColor) ? { textColor } : {}),
      ...(accentColor && HEX_REGEX.test(accentColor) ? { accentColor } : {}),
    },
    contentConfig: previewContent,
    startsAt: null,
    endsAt: null,
    revision: component?.revision ?? 1,
    media: mediaUrl
      ? [
          {
            id: 'preview-media',
            slot: 'primary',
            url: mediaUrl,
            sortOrder: 0,
          },
        ]
      : [],
    updatedAt: new Date().toISOString(),
  };

  return (
    <Modal
      open={open}
      onClose={handleClose}
      title={
        isEdit
          ? `Edit Component: ${component?.stableKey}`
          : 'Create Welcome Screen Component'
      }
      maxWidth="max-w-4xl"
    >
      <form onSubmit={handleSubmit} className="space-y-4">
        {validationError && (
          <div
            role="alert"
            className="rounded-lg border border-destructive/40 bg-destructive/10 px-3 py-2 text-xs text-destructive"
          >
            {validationError}
          </div>
        )}

        <div className="grid gap-5 lg:grid-cols-3">
          <div className="space-y-4 lg:col-span-2">
            <div className="grid gap-3 sm:grid-cols-2">
              <div>
                <label className="mb-1 block text-xs font-semibold">
                  Component Type
                </label>
                <Select
                  value={type}
                  onChange={(e) => {
                    setType(e.target.value as WelcomeComponentType);
                    setDirty(true);
                  }}
                >
                  {WELCOME_COMPONENT_TYPES.map((item) => (
                    <option key={item.type} value={item.type}>
                      {locale === 'ar' ? item.labelAr : item.labelEn}
                    </option>
                  ))}
                </Select>
              </div>
              {!isEdit && (
                <div>
                  <label className="mb-1 block text-xs font-semibold">
                    Stable Key (optional)
                  </label>
                  <Input
                    value={stableKey}
                    placeholder="e.g. hero-banner-summer"
                    onChange={(e) => {
                      setStableKey(e.target.value);
                      setDirty(true);
                    }}
                  />
                </div>
              )}
            </div>

            <div className="flex flex-wrap items-center gap-5">
              <label className="flex items-center gap-2 text-xs font-medium">
                <input
                  type="checkbox"
                  checked={isEnabled}
                  onChange={(e) => {
                    setIsEnabled(e.target.checked);
                    setDirty(true);
                  }}
                />
                Enabled
              </label>
              <label className="flex items-center gap-2 text-xs font-medium">
                <input
                  type="checkbox"
                  checked={isVisible}
                  onChange={(e) => {
                    setIsVisible(e.target.checked);
                    setDirty(true);
                  }}
                />
                Visible on Mobile
              </label>
            </div>

            <div className="grid gap-3 sm:grid-cols-2">
              <div>
                <label className="mb-1 block text-xs font-semibold">
                  Title (English)
                </label>
                <Input
                  value={titleEn}
                  onChange={(e) => {
                    setTitleEn(e.target.value);
                    setDirty(true);
                  }}
                  placeholder="Welcome to Deal One"
                />
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold">
                  Title (Arabic)
                </label>
                <Input
                  dir="rtl"
                  value={titleAr}
                  onChange={(e) => {
                    setTitleAr(e.target.value);
                    setDirty(true);
                  }}
                  placeholder="مرحباً بك في ديل ون"
                />
              </div>
            </div>

            <div className="grid gap-3 sm:grid-cols-2">
              <div>
                <label className="mb-1 block text-xs font-semibold">
                  Subtitle (English)
                </label>
                <Input
                  value={subtitleEn}
                  onChange={(e) => {
                    setSubtitleEn(e.target.value);
                    setDirty(true);
                  }}
                />
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold">
                  Subtitle (Arabic)
                </label>
                <Input
                  dir="rtl"
                  value={subtitleAr}
                  onChange={(e) => {
                    setSubtitleAr(e.target.value);
                    setDirty(true);
                  }}
                />
              </div>
            </div>

            <div className="grid gap-3 sm:grid-cols-2">
              <div>
                <label className="mb-1 block text-xs font-semibold">
                  CTA Label (English)
                </label>
                <Input
                  value={ctaLabelEn}
                  onChange={(e) => {
                    setCtaLabelEn(e.target.value);
                    setDirty(true);
                  }}
                />
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold">
                  CTA Label (Arabic)
                </label>
                <Input
                  dir="rtl"
                  value={ctaLabelAr}
                  onChange={(e) => {
                    setCtaLabelAr(e.target.value);
                    setDirty(true);
                  }}
                />
              </div>
            </div>

            <div className="grid gap-3 sm:grid-cols-2">
              <div>
                <label className="mb-1 block text-xs font-semibold">
                  Navigation Type
                </label>
                <Select
                  value={navigationType}
                  onChange={(e) => {
                    setNavigationType(
                      e.target.value as 'route' | 'url' | 'action' | 'none',
                    );
                    setDirty(true);
                  }}
                >
                  <option value="route">App Route (/...)</option>
                  <option value="url">External HTTPS URL</option>
                  <option value="action">Built-in Action</option>
                  <option value="none">None</option>
                </Select>
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold">
                  Navigation Target
                </label>
                <Input
                  value={navigationTarget}
                  disabled={navigationType === 'none'}
                  placeholder={
                    navigationType === 'url'
                      ? 'https://dealone.eg'
                      : '/sign-up'
                  }
                  onChange={(e) => {
                    setNavigationTarget(e.target.value);
                    setDirty(true);
                  }}
                />
              </div>
            </div>

            <ImageUploadField
              label="Component Media Image"
              value={mediaUrl}
              folder="welcome"
              helperText="JPEG, PNG, or WebP up to 5 MB. Stored via Admin Media API."
              onChange={(url, key) => {
                setMediaUrl(url);
                setMediaStorageKey(key ?? null);
                setDirty(true);
              }}
            />

            <div className="grid gap-3 sm:grid-cols-3">
              <div>
                <label className="mb-1 block text-xs font-semibold">
                  Background Hex
                </label>
                <Input
                  value={bgColor}
                  placeholder="#0B1B34"
                  onChange={(e) => {
                    setBgColor(e.target.value);
                    setDirty(true);
                  }}
                />
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold">
                  Text Color Hex
                </label>
                <Input
                  value={textColor}
                  placeholder="#FFFFFF"
                  onChange={(e) => {
                    setTextColor(e.target.value);
                    setDirty(true);
                  }}
                />
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold">
                  Accent Color Hex
                </label>
                <Input
                  value={accentColor}
                  placeholder="#4285F4"
                  onChange={(e) => {
                    setAccentColor(e.target.value);
                    setDirty(true);
                  }}
                />
              </div>
            </div>

            <div className="grid gap-3 sm:grid-cols-2">
              <div>
                <label className="mb-1 block text-xs font-semibold">
                  Schedule Start (optional)
                </label>
                <Input
                  type="datetime-local"
                  value={startsAt}
                  onChange={(e) => {
                    setStartsAt(e.target.value);
                    setDirty(true);
                  }}
                />
              </div>
              <div>
                <label className="mb-1 block text-xs font-semibold">
                  Schedule End (optional)
                </label>
                <Input
                  type="datetime-local"
                  value={endsAt}
                  onChange={(e) => {
                    setEndsAt(e.target.value);
                    setDirty(true);
                  }}
                />
              </div>
            </div>

            <div>
              <label className="mb-1 block text-xs font-semibold">
                Type-Specific Content Config (JSON)
              </label>
              <Textarea
                rows={4}
                className="font-mono text-xs"
                value={contentJson}
                onChange={(e) => {
                  setContentJson(e.target.value);
                  setDirty(true);
                }}
              />
            </div>
          </div>

          <div className="flex flex-col items-center justify-start rounded-xl border bg-muted/30 p-3">
            <WelcomeScreenPreview
              components={[previewComponent]}
              locale={locale}
              title="Live Component Preview"
            />
          </div>
        </div>

        <div className="flex items-center justify-between border-t pt-3">
          <span className="text-xs text-muted-foreground">
            {dirty ? 'Unsaved changes' : 'All changes synced'}
          </span>
          <div className="flex gap-2">
            <Button type="button" variant="outline" onClick={handleClose}>
              Cancel
            </Button>
            <Button type="submit" disabled={saving}>
              {saving
                ? 'Saving...'
                : isEdit
                  ? 'Save Component'
                  : 'Create Component'}
            </Button>
          </div>
        </div>
      </form>
    </Modal>
  );
}
