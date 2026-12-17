import React from 'react';
import { NavLink } from 'react-router-dom';
import {
  BarChart3,
  Briefcase,
  Database,
  FlaskConical,
  PackageSearch,
  RefreshCw,
  Users2,
} from 'lucide-react';
import { useI18n } from '../../../core/i18n/I18nContext';
import { cn } from '../../../components/ui';
import type { IntelligenceTimeframe } from '../api/intelligenceApi';

interface IntelligenceHeaderProps {
  titleAr: string;
  titleEn: string;
  subtitleAr: string;
  subtitleEn: string;
  timeframe?: IntelligenceTimeframe;
  onTimeframeChange?: (tf: IntelligenceTimeframe) => void;
  onRefresh?: () => void;
  isFetching?: boolean;
  isDemoOnly?: boolean;
  extraBadge?: React.ReactNode;
}

const SUB_TABS = [
  {
    to: '/intelligence',
    end: true,
    labelAr: 'نظرة عامة على السوق',
    labelEn: 'Market Overview',
    icon: BarChart3,
  },
  {
    to: '/intelligence/products',
    end: false,
    labelAr: 'ذكاء المنتجات',
    labelEn: 'Product Intelligence',
    icon: PackageSearch,
  },
  {
    to: '/intelligence/audience',
    end: false,
    labelAr: 'رؤى الجمهور',
    labelEn: 'Audience Insights',
    icon: Users2,
  },
  {
    to: '/intelligence/commercial',
    end: false,
    labelAr: 'العمليات التجارية',
    labelEn: 'Commercial Operations',
    icon: Briefcase,
  },
];

export function IntelligenceHeader({
  titleAr,
  titleEn,
  subtitleAr,
  subtitleEn,
  timeframe,
  onTimeframeChange,
  onRefresh,
  isFetching = false,
  isDemoOnly = false,
  extraBadge,
}: IntelligenceHeaderProps) {
  const { locale } = useI18n();
  const isAr = locale === 'ar';

  return (
    <div className="space-y-4">
      {isDemoOnly ? (
        <div
          data-testid="intelligence-demo-banner"
          className="flex flex-wrap items-center justify-between gap-2 rounded-xl border border-amber-500/30 bg-amber-500/10 px-4 py-2.5 text-xs"
        >
          <div className="flex items-center gap-2 text-amber-700 dark:text-amber-300">
            <FlaskConical className="h-4 w-4 shrink-0" />
            <span className="font-semibold">
              {isAr
                ? 'وضع العرض التوضيحي فقط (Demo-Only)'
                : 'Demonstrative Preview Only (Demo-Only)'}
            </span>
            <span className="hidden text-amber-800/80 dark:text-amber-200/80 sm:inline">
              {isAr
                ? '— العمليات التجارية تعمل كمعاينة فقط بدون أي حملات إعلانية حقيقية أو فوترة أو خصم على البائعين.'
                : '— Commercial Operations is strictly demo-only with zero real ad campaigns, billing, or seller charges.'}
            </span>
          </div>
          {extraBadge}
        </div>
      ) : (
        <div
          data-testid="intelligence-live-banner"
          className="flex flex-wrap items-center justify-between gap-2 rounded-xl border border-emerald-500/30 bg-emerald-500/10 px-4 py-2 text-xs"
        >
          <div className="flex items-center gap-2 text-emerald-700 dark:text-emerald-300">
            <Database className="h-4 w-4 shrink-0" />
            <span className="font-semibold">
              {isAr
                ? 'بيانات تحليلية حقيقية من قاعدة البيانات'
                : 'Live Aggregated Production Analytics'}
            </span>
            <span className="hidden text-emerald-800/80 dark:text-emerald-200/80 sm:inline">
              {isAr
                ? '— مجمعة ومجهولة الهوية بدون كشف الملاحظات الخاصة أو بيانات الأفراد.'
                : '— Aggregated, privacy-safe metrics with zero private buyer notes or PII.'}
            </span>
          </div>
          <div className="flex items-center gap-2">
            {extraBadge}
            {onRefresh && (
              <button
                type="button"
                onClick={onRefresh}
                disabled={isFetching}
                className="inline-flex items-center gap-1.5 rounded-lg border border-emerald-500/30 bg-background/70 px-2.5 py-1 text-xs font-medium text-foreground hover:bg-accent disabled:opacity-50"
              >
                <RefreshCw
                  className={cn('h-3.5 w-3.5', isFetching && 'animate-spin')}
                />
                <span>{isAr ? 'تحديث' : 'Refresh'}</span>
              </button>
            )}
          </div>
        </div>
      )}

      {/* Title & timeframe bar */}
      <div className="flex flex-col gap-3 sm:flex-row sm:items-end sm:justify-between">
        <div>
          <p className="text-xs font-semibold uppercase tracking-wider text-primary">
            {isAr ? 'ذكاء ديل ون • Deal One Intelligence' : 'Deal One Intelligence'}
          </p>
          <h1 className="mt-0.5 text-2xl font-bold tracking-tight">
            {isAr ? titleAr : titleEn}
          </h1>
          <p className="mt-1 text-sm text-muted-foreground">
            {isAr ? subtitleAr : subtitleEn}
          </p>
        </div>

        {timeframe && onTimeframeChange && (
          <div className="inline-flex rounded-lg border bg-card p-1">
            {(['7d', '30d', '90d'] as IntelligenceTimeframe[]).map((tf) => {
              const label =
                tf === '7d'
                  ? isAr
                    ? '٧ أيام'
                    : '7 Days'
                  : tf === '30d'
                    ? isAr
                      ? '٣٠ يوماً'
                      : '30 Days'
                    : isAr
                      ? '٩٠ يوماً'
                      : '90 Days';
              return (
                <button
                  key={tf}
                  type="button"
                  onClick={() => onTimeframeChange(tf)}
                  className={cn(
                    'rounded-md px-3 py-1.5 text-xs font-semibold transition-colors',
                    timeframe === tf
                      ? 'bg-primary text-primary-foreground'
                      : 'text-muted-foreground hover:text-foreground',
                  )}
                >
                  {label}
                </button>
              );
            })}
          </div>
        )}
      </div>

      {/* Sub-navigation across the 4 Intelligence screens */}
      <nav
        aria-label={isAr ? 'أقسام ذكاء ديل ون' : 'Deal One Intelligence Sections'}
        className="flex gap-2 overflow-x-auto pb-1"
      >
        {SUB_TABS.map((tab) => {
          const Icon = tab.icon;
          return (
            <NavLink
              key={tab.to}
              to={tab.to}
              end={tab.end}
              className={({ isActive }) =>
                cn(
                  'inline-flex shrink-0 items-center gap-2 rounded-lg border px-3.5 py-2 text-xs font-semibold transition-colors',
                  isActive
                    ? 'border-primary bg-primary text-primary-foreground'
                    : 'border-border bg-card text-muted-foreground hover:bg-accent hover:text-foreground',
                )
              }
            >
              <Icon className="h-3.5 w-3.5" />
              <span>{isAr ? tab.labelAr : tab.labelEn}</span>
            </NavLink>
          );
        })}
      </nav>
    </div>
  );
}
