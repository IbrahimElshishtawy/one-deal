import React from 'react';
import { AlertCircle, Info } from 'lucide-react';
import { Card } from '../../../components/ui';
import { useI18n } from '../../../core/i18n/I18nContext';
import type { InterestConversionBreakdown } from '../api/intelligenceApi';

const STAGE_META: Array<{
  key: keyof InterestConversionBreakdown['stages'];
  labelAr: string;
  labelEn: string;
  color: string;
}> = [
  { key: 'INTERESTED', labelAr: 'مهتم', labelEn: 'Interested', color: '#3B82F6' },
  { key: 'REVIEWING', labelAr: 'قيد المراجعة', labelEn: 'Reviewing', color: '#F59E0B' },
  { key: 'CONTACTED', labelAr: 'تم التواصل', labelEn: 'Contacted', color: '#06B6D4' },
  { key: 'SHORTLISTED', labelAr: 'القائمة المختصرة', labelEn: 'Shortlisted', color: '#8B5CF6' },
  { key: 'PURCHASED', labelAr: 'تم الشراء (محدد بواسطة المشتري)', labelEn: 'Purchased (Buyer-Selected)', color: '#22C55E' },
  { key: 'NOT_INTERESTED', labelAr: 'غير مهتم', labelEn: 'Not Interested', color: '#94A3B8' },
];

export function InterestConversionWidget({
  data,
}: {
  data: InterestConversionBreakdown;
}) {
  const { locale } = useI18n();
  const isAr = locale === 'ar';

  const formatPct = (val: number | null) =>
    val === null ? (isAr ? 'غير متاح' : 'N/A') : `${val}%`;

  return (
    <Card className="p-5 space-y-4">
      <div data-testid="interest-conversion-widget" className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <div>
          <h2 className="text-base font-semibold">
            {isAr ? 'مراحل اهتمام المشترين والتحويل' : 'Buyer Interest Stages & Conversion'}
          </h2>
          <p className="text-xs text-muted-foreground">
            {isAr
              ? `إجمالي المحفوظات: ${data.totalFavorites} | مصنف: ${data.classifiedCount} | غير مصنف (سجلات تاريخية/جديدة): ${data.unclassifiedCount}`
              : `Total Favorites: ${data.totalFavorites} | Classified: ${data.classifiedCount} | Unclassified: ${data.unclassifiedCount}`}
          </p>
        </div>
      </div>

      {/* Three strictly separated conversion rates */}
      <div className="grid grid-cols-1 gap-3 sm:grid-cols-3">
        <div className="rounded-lg border bg-muted/30 p-3">
          <p className="text-xs text-muted-foreground">
            {isAr ? 'معدل التواصل (تم التواصل)' : 'Contact Rate (CONTACTED)'}
          </p>
          <p className="mt-1 text-xl font-bold text-cyan-500">
            {formatPct(data.rates.interestContactRatePct)}
          </p>
        </div>
        <div className="rounded-lg border bg-muted/30 p-3">
          <p className="text-xs text-muted-foreground">
            {isAr ? 'معدل نية الشراء (المختصرة)' : 'Purchase Intent Rate (SHORTLISTED)'}
          </p>
          <p className="mt-1 text-xl font-bold text-violet-500">
            {formatPct(data.rates.purchaseIntentRatePct)}
          </p>
        </div>
        <div className="rounded-lg border bg-muted/30 p-3">
          <p className="text-xs text-muted-foreground">
            {isAr ? 'معدل حالة تم الشراء' : 'Purchased Status Rate (PURCHASED)'}
          </p>
          <p className="mt-1 text-xl font-bold text-emerald-500">
            {formatPct(data.rates.purchasedStatusRatePct)}
          </p>
        </div>
      </div>

      {/* All 6 statuses + UNCLASSIFIED reported separately */}
      <div className="grid grid-cols-2 gap-2 sm:grid-cols-4 lg:grid-cols-7">
        {STAGE_META.map((s) => (
          <div
            key={s.key}
            className="rounded-lg border bg-card p-2.5 text-center"
          >
            <div className="flex items-center justify-center gap-1.5">
              <span
                className="h-2 w-2 rounded-full"
                style={{ backgroundColor: s.color }}
              />
              <span className="truncate text-[11px] text-muted-foreground">
                {isAr ? s.labelAr : s.labelEn}
              </span>
            </div>
            <p className="mt-1 text-lg font-bold">{data.stages[s.key]}</p>
          </div>
        ))}
        <div className="rounded-lg border border-dashed bg-muted/20 p-2.5 text-center">
          <span className="text-[11px] text-muted-foreground">
            {isAr ? 'غير مصنف (NULL)' : 'Unclassified (NULL)'}
          </span>
          <p className="mt-1 text-lg font-bold">{data.unclassifiedCount}</p>
        </div>
      </div>

      {/* Explicit PURCHASED self-reported disclaimer */}
      <div
        data-testid="purchased-status-disclaimer"
        className="flex items-start gap-2 rounded-lg border border-amber-500/30 bg-amber-500/5 px-3 py-2 text-xs text-amber-700 dark:text-amber-300"
      >
        <Info className="mt-0.5 h-4 w-4 shrink-0" />
        <span>
          {isAr
            ? 'تنبيه: حالة "تم الشراء (PURCHASED)" هي حالة يحددها المشتري بنفسه ولا تُعد إثباتاً مستقلاً لإتمام معاملة أو عملية دفع.'
            : data.disclaimers.purchasedStatus}
        </span>
      </div>
      </div>
    </Card>
  );
}

export function UnavailableMetricCard({
  testId,
  titleAr,
  titleEn,
  reasonAr,
  reasonEn,
}: {
  testId: string;
  titleAr: string;
  titleEn: string;
  reasonAr: string;
  reasonEn: string;
}) {
  const { locale } = useI18n();
  const isAr = locale === 'ar';

  return (
    <Card className="border-dashed border-muted-foreground/30 bg-muted/20 p-4">
      <div data-testid={testId} className="flex items-start gap-3">
        <AlertCircle className="mt-0.5 h-5 w-5 shrink-0 text-muted-foreground" />
        <div className="space-y-1">
          <div className="flex items-center gap-2">
            <h3 className="text-sm font-semibold">
              {isAr ? titleAr : titleEn}
            </h3>
            <span className="rounded-full border px-2 py-0.5 text-[10px] font-semibold uppercase text-muted-foreground">
              {isAr ? 'غير متاح' : 'Unavailable'}
            </span>
          </div>
          <p className="text-xs text-muted-foreground">
            {isAr ? reasonAr : reasonEn}
          </p>
        </div>
      </div>
    </Card>
  );
}
