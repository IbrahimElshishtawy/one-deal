import React from 'react';
import { Sparkles, Globe, ArrowRight } from 'lucide-react';
import type { WelcomeComponent } from './welcomeScreenApi';

interface WelcomeScreenPreviewProps {
  components: WelcomeComponent[];
  locale: 'ar' | 'en';
  title?: string;
}

function pickLocalized(
  locale: 'ar' | 'en',
  ar?: string | null,
  en?: string | null,
): string {
  if (locale === 'ar') return ar?.trim() || en?.trim() || '';
  return en?.trim() || ar?.trim() || '';
}

function ComponentPreviewCard({
  component,
  locale,
}: {
  component: WelcomeComponent;
  locale: 'ar' | 'en';
}) {
  const title = pickLocalized(locale, component.titleAr, component.titleEn);
  const subtitle = pickLocalized(
    locale,
    component.subtitleAr,
    component.subtitleEn,
  );
  const body = pickLocalized(locale, component.bodyAr, component.bodyEn);
  const cta = pickLocalized(locale, component.ctaLabelAr, component.ctaLabelEn);
  const primaryImage = component.media?.[0]?.url;
  const style = component.styleConfig ?? {};
  const content = component.contentConfig ?? {};
  const bgColor =
    typeof style.backgroundColor === 'string' ? style.backgroundColor : undefined;
  const textColor =
    typeof style.textColor === 'string' ? style.textColor : undefined;
  const accentColor =
    typeof style.accentColor === 'string' ? style.accentColor : '#4285F4';

  switch (component.type) {
    case 'HEADER':
      return (
        <div
          className="flex items-center justify-between rounded-xl px-3.5 py-2.5"
          style={{
            backgroundColor: bgColor ?? '#0A1628',
            color: textColor ?? '#FFFFFF',
          }}
        >
          <div className="flex items-center gap-2">
            {primaryImage ? (
              <img
                src={primaryImage}
                alt={title}
                className="h-7 w-7 rounded-lg object-cover"
              />
            ) : (
              <div
                className="flex h-7 w-7 items-center justify-center rounded-lg text-xs font-bold text-white"
                style={{ backgroundColor: accentColor }}
              >
                D1
              </div>
            )}
            <div>
              <p className="text-xs font-bold leading-tight">
                {title || 'Deal One'}
              </p>
              {subtitle && (
                <p className="text-[10px] opacity-75">{subtitle}</p>
              )}
            </div>
          </div>
          {content.showSkip !== false && cta && (
            <span className="rounded-full bg-white/15 px-2.5 py-0.5 text-[10px] font-semibold">
              {cta}
            </span>
          )}
        </div>
      );

    case 'HERO_BANNER':
      return (
        <div
          className="relative overflow-hidden rounded-2xl p-4"
          style={{
            backgroundColor: bgColor ?? '#0B1B34',
            color: textColor ?? '#FFFFFF',
            minHeight: 155,
          }}
        >
          {primaryImage && (
            <img
              src={primaryImage}
              alt={title}
              className="absolute inset-0 h-full w-full object-cover opacity-45"
            />
          )}
          <div className="relative z-10 flex flex-col gap-1.5">
            {title && <h4 className="text-sm font-extrabold leading-snug">{title}</h4>}
            {subtitle && (
              <p className="text-[11px] leading-relaxed opacity-90">
                {subtitle}
              </p>
            )}
            {cta && (
              <div className="pt-2">
                <span
                  className="inline-flex items-center gap-1 rounded-lg px-3 py-1.5 text-[11px] font-bold text-white"
                  style={{ backgroundColor: accentColor }}
                >
                  {cta}
                  <ArrowRight className="h-3 w-3" />
                </span>
              </div>
            )}
          </div>
        </div>
      );

    case 'ANNOUNCEMENT':
      return (
        <div
          className="flex items-start gap-2 rounded-xl px-3 py-2.5"
          style={{
            backgroundColor: bgColor ?? '#132744',
            color: textColor ?? '#E2ECFF',
          }}
        >
          <Sparkles
            className="mt-0.5 h-4 w-4 shrink-0"
            style={{ color: accentColor }}
          />
          <div className="min-w-0">
            {title && <p className="text-xs font-bold">{title}</p>}
            {subtitle && <p className="text-[11px] opacity-85">{subtitle}</p>}
          </div>
        </div>
      );

    case 'CATEGORIES_PREVIEW': {
      const items = Array.isArray(content.items)
        ? (content.items as Array<{
            slug?: string;
            labelAr?: string;
            labelEn?: string;
          }>)
        : [];
      return (
        <div className="space-y-2 rounded-xl bg-slate-800/70 p-3 text-white">
          {title && <p className="text-xs font-bold">{title}</p>}
          <div className="flex flex-wrap gap-1.5">
            {(items.length > 0
              ? items
              : [
                  { labelAr: 'عقارات', labelEn: 'Real Estate' },
                  { labelAr: 'سيارات', labelEn: 'Cars' },
                ]
            ).map((item, idx) => (
              <span
                key={item.slug ?? idx}
                className="rounded-full bg-white/10 px-2.5 py-1 text-[10px] font-medium"
              >
                {pickLocalized(locale, item.labelAr, item.labelEn)}
              </span>
            ))}
          </div>
        </div>
      );
    }

    case 'PROMO_CARDS':
    case 'FEATURED_ITEMS': {
      const list = Array.isArray(content.cards)
        ? (content.cards as Array<Record<string, unknown>>)
        : Array.isArray(content.items)
          ? (content.items as Array<Record<string, unknown>>)
          : [];
      return (
        <div className="space-y-2 rounded-xl bg-slate-800/70 p-3 text-white">
          {title && <p className="text-xs font-bold">{title}</p>}
          {subtitle && <p className="text-[10px] opacity-75">{subtitle}</p>}
          {primaryImage && (
            <img
              src={primaryImage}
              alt={title}
              className="h-20 w-full rounded-lg object-cover"
            />
          )}
          {list.length > 0 && (
            <div className="grid grid-cols-2 gap-1.5">
              {list.slice(0, 4).map((item, idx) => (
                <div
                  key={idx}
                  className="rounded-lg bg-white/10 p-2 text-[10px]"
                >
                  <p className="truncate font-semibold">
                    {pickLocalized(
                      locale,
                      item.titleAr as string | undefined,
                      item.titleEn as string | undefined,
                    )}
                  </p>
                </div>
              ))}
            </div>
          )}
        </div>
      );
    }

    case 'CTA_BUTTONS': {
      const registerLabel = pickLocalized(
        locale,
        (content.registerLabelAr as string) ?? 'إنشاء حساب',
        (content.registerLabelEn as string) ?? 'Create Account',
      );
      const loginLabel = pickLocalized(
        locale,
        (content.loginLabelAr as string) ?? 'تسجيل الدخول',
        (content.loginLabelEn as string) ?? 'Sign In',
      );
      const guestLabel = pickLocalized(
        locale,
        (content.guestLabelAr as string) ?? 'تصفح كزائر',
        (content.guestLabelEn as string) ?? 'Browse as Guest',
      );
      return (
        <div className="space-y-2 rounded-xl bg-slate-900/80 p-3 text-white">
          {title && <p className="text-center text-xs font-bold">{title}</p>}
          {content.showRegister !== false && (
            <div
              className="w-full rounded-lg py-2 text-center text-xs font-bold text-white"
              style={{ backgroundColor: accentColor }}
            >
              {registerLabel}
            </div>
          )}
          {content.showLogin !== false && (
            <div className="w-full rounded-lg border border-white/25 py-1.5 text-center text-xs font-semibold">
              {loginLabel}
            </div>
          )}
          {content.showGuest !== false && (
            <div className="w-full py-1 text-center text-[11px] text-slate-300 underline">
              {guestLabel}
            </div>
          )}
        </div>
      );
    }

    case 'FOOTER':
      return (
        <div className="space-y-1 border-t border-white/10 pt-2.5 text-center text-[10px] text-slate-400">
          <p>
            {pickLocalized(
              locale,
              content.copyrightAr as string | undefined,
              content.copyrightEn as string | undefined,
            ) || '© Deal One'}
          </p>
          {typeof content.contactEmail === 'string' && content.contactEmail && (
            <p className="inline-flex items-center gap-1">
              <Globe className="h-3 w-3" />
              {content.contactEmail}
            </p>
          )}
        </div>
      );

    default:
      return (
        <div
          className="space-y-1.5 rounded-xl p-3"
          style={{
            backgroundColor: bgColor ?? '#1E293B',
            color: textColor ?? '#FFFFFF',
          }}
        >
          {title && <p className="text-xs font-bold">{title}</p>}
          {subtitle && <p className="text-[11px] opacity-85">{subtitle}</p>}
          {body && <p className="text-[10px] opacity-80">{body}</p>}
          {primaryImage && (
            <img
              src={primaryImage}
              alt={title}
              className="h-20 w-full rounded-lg object-cover"
            />
          )}
        </div>
      );
  }
}

export function WelcomeScreenPreview({
  components,
  locale,
  title,
}: WelcomeScreenPreviewProps) {
  const visible = components.filter((c) => c.isEnabled && c.isVisible);

  return (
    <div className="flex flex-col items-center">
      {title && (
        <p className="mb-2 text-xs font-semibold text-muted-foreground">
          {title}
        </p>
      )}
      <div
        dir={locale === 'ar' ? 'rtl' : 'ltr'}
        className="w-full max-w-[330px] rounded-[28px] border-4 border-slate-800 bg-[#0A0F1C] p-3 text-white shadow-xl"
      >
        <div className="mx-auto mb-3 h-1.5 w-16 rounded-full bg-slate-700" />
        <div className="max-h-[540px] space-y-2.5 overflow-y-auto pe-0.5">
          {visible.length === 0 ? (
            <div className="py-12 text-center text-xs text-slate-400">
              {locale === 'ar'
                ? 'لا توجد مكونات مفعّلة للمعاينة'
                : 'No enabled visible components to preview'}
            </div>
          ) : (
            visible.map((comp) => (
              <ComponentPreviewCard
                key={comp.id}
                component={comp}
                locale={locale}
              />
            ))
          )}
        </div>
      </div>
    </div>
  );
}
