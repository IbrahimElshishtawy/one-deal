import React, { useMemo, useState } from 'react';
import {
  Area,
  AreaChart,
  Bar,
  BarChart,
  CartesianGrid,
  Cell,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import { ShieldCheck } from 'lucide-react';
import { useI18n } from '../../../core/i18n/I18nContext';
import { Button, Card } from '../../../components/ui';
import { IntelligenceHeader } from '../components/IntelligenceHeader';
import {
  MARKETPLACE_CATEGORIES_INTEL,
  OPTIONAL_AGE_GROUPS_SYNTHETIC,
  REGIONAL_INTEREST_DATA,
  TIME_ACTIVITY_BY_RANGE,
  type IntelligenceTimeframe,
} from '../data/intelligenceMockData';

export function AudienceInsightsPage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';
  const [timeframe, setTimeframe] = useState<IntelligenceTimeframe>('30d');
  const [showOptionalAge, setShowOptionalAge] = useState(true);

  const engagementSeries = useMemo(
    () =>
      TIME_ACTIVITY_BY_RANGE[timeframe].map((pt) => ({
        label: isAr ? pt.labelAr : pt.labelEn,
        uniqueViewers: pt.uniqueViewers,
        favorites: pt.favorites,
      })),
    [timeframe, isAr],
  );

  const ageData = useMemo(
    () =>
      OPTIONAL_AGE_GROUPS_SYNTHETIC.map((a) => ({
        name: isAr ? a.labelAr : a.labelEn,
        sharePct: a.sharePct,
        engagementIndex: a.engagementIndex,
      })),
    [isAr],
  );

  const categoryData = useMemo(
    () =>
      MARKETPLACE_CATEGORIES_INTEL.map((c) => ({
        name: isAr ? c.nameAr : c.nameEn,
        viewers: c.uniqueViewers,
        color: c.color,
      })),
    [isAr],
  );

  return (
    <div className="space-y-6" data-testid="intelligence-audience-page">
      <IntelligenceHeader
        titleAr="رؤى الجمهور (تحليلات مجمّعة ومراعية للخصوصية)"
        titleEn="Audience Insights (Privacy-Conscious)"
        subtitleAr="توزيعات مجمّعة بالكامل للفئات والمحافظات واتجاهات التفاعل — بدون أي بيانات شخصية أو نشاط فردي."
        subtitleEn="Fully aggregated category, regional, and engagement analytics — zero individual buyer tracking."
        timeframe={timeframe}
        onTimeframeChange={setTimeframe}
      />

      {/* Explicit Privacy & Ethics Guardrail Banner */}
      <Card className="border-emerald-500/30 bg-emerald-500/5 p-4">
        <div className="flex items-start gap-3">
          <ShieldCheck className="mt-0.5 h-5 w-5 shrink-0 text-emerald-500" />
          <div className="space-y-1 text-xs">
            <p className="font-bold text-emerald-700 dark:text-emerald-300">
              {isAr
                ? 'ضمانات الخصوصية والبيانات الاصطناعية'
                : 'Privacy & Synthetic Data Safeguards'}
            </p>
            <p className="text-muted-foreground">
              {isAr
                ? 'جميع مؤشرات الجمهور في هذه الشاشة مجمّعة واصطناعية لأغراض العرض فقط. لا يتم عرض أي نشاط فردي للمشترين، ولا يتم استنتاج الفئة العمرية من السلوك أو الصور — شرائح العمر المعروضة أدناه اختيارية ومُصرّح بها طوعياً فقط.'
                : 'All audience metrics shown here are synthetic and strictly aggregated. No individual buyer activity is ever exposed, and age is never inferred from behavior or imagery — age bands reflect optional self-reported brackets only.'}
            </p>
          </div>
        </div>
      </Card>

      {/* Optional Self-Reported Age Group Distribution + Category Interests */}
      <div className="grid gap-6 lg:grid-cols-2">
        <Card className="p-5">
          <div className="mb-4 flex flex-wrap items-center justify-between gap-2">
            <div>
              <h2 className="text-base font-bold">
                {isAr ? 'الفئات العمرية الاختيارية (مُجمّعة)' : 'Optional Age-Group Distribution'}
              </h2>
              <p className="text-xs text-muted-foreground">
                {isAr
                  ? 'نِسب اصطناعية اختيارية بدون أي استنتاج سلوكي أو بصري'
                  : 'Opt-in synthetic brackets — never inferred from behavior or images'}
              </p>
            </div>
            <Button
              variant="outline"
              size="sm"
              onClick={() => setShowOptionalAge((v) => !v)}
            >
              {showOptionalAge
                ? isAr
                  ? 'إخفاء القسم الاختياري'
                  : 'Hide Optional'
                : isAr
                  ? 'إظهار القسم الاختياري'
                  : 'Show Optional'}
            </Button>
          </div>
          {showOptionalAge ? (
            <div className="h-64 w-full">
              <ResponsiveContainer width="100%" height="100%">
                <BarChart data={ageData}>
                  <CartesianGrid strokeDasharray="3 3" stroke="hsl(var(--border))" />
                  <XAxis dataKey="name" tick={{ fontSize: 10 }} stroke="hsl(var(--muted-foreground))" />
                  <YAxis unit="%" tick={{ fontSize: 11 }} stroke="hsl(var(--muted-foreground))" />
                  <Tooltip
                    contentStyle={{
                      backgroundColor: 'hsl(var(--card))',
                      borderColor: 'hsl(var(--border))',
                      borderRadius: '10px',
                      fontSize: '12px',
                    }}
                  />
                  <Bar
                    isAnimationActive={false}
                    dataKey="sharePct"
                    name={isAr ? 'النسبة المجمّعة (%)' : 'Aggregated Share (%)'}
                    fill="#3B82F6"
                    radius={[6, 6, 0, 0]}
                  />
                </BarChart>
              </ResponsiveContainer>
            </div>
          ) : (
            <div className="flex h-64 items-center justify-center rounded-lg border border-dashed text-xs text-muted-foreground">
              {isAr
                ? 'تم إخفاء توزيع الفئات العمرية الاختياري.'
                : 'Optional age-group chart hidden.'}
            </div>
          )}
        </Card>

        <Card className="p-5">
          <div className="mb-4">
            <h2 className="text-base font-bold">
              {isAr ? 'اهتمامات الجمهور حسب الفئة' : 'Category Interests'}
            </h2>
            <p className="text-xs text-muted-foreground">
              {isAr ? 'توزيع المشاهدين الفريدين عبر الفئات الست' : 'Unique viewers across all 6 marketplace categories'}
            </p>
          </div>
          <div className="h-64 w-full" dir="ltr">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={categoryData} layout="vertical" margin={{ left: 16, right: 16 }}>
                <CartesianGrid strokeDasharray="3 3" stroke="hsl(var(--border))" />
                <XAxis type="number" tick={{ fontSize: 11 }} stroke="hsl(var(--muted-foreground))" />
                <YAxis
                  type="category"
                  dataKey="name"
                  width={126}
                  tick={{ fontSize: 11 }}
                  stroke="hsl(var(--muted-foreground))"
                />
                <Tooltip
                  contentStyle={{
                    backgroundColor: 'hsl(var(--card))',
                    borderColor: 'hsl(var(--border))',
                    borderRadius: '10px',
                    fontSize: '12px',
                  }}
                />
                <Bar
                  isAnimationActive={false}
                  dataKey="viewers"
                  name={isAr ? 'المشاهدون الفريدون' : 'Unique Viewers'}
                  radius={[0, 6, 6, 0]}
                >
                  {categoryData.map((c, idx) => (
                    <Cell key={idx} fill={c.color} />
                  ))}
                </Bar>
              </BarChart>
            </ResponsiveContainer>
          </div>
        </Card>
      </div>

      {/* Regional Distribution + Engagement Trends */}
      <div className="grid gap-6 lg:grid-cols-2">
        <Card className="p-5">
          <h2 className="mb-1 text-base font-bold">
            {isAr ? 'التوزيع الجغرافي للجمهور' : 'Regional Distribution'}
          </h2>
          <p className="mb-4 text-xs text-muted-foreground">
            {isAr ? 'توزيع مجمّع على مستوى المحافظات المصرية فقط' : 'Aggregated strictly at Egyptian governorate level'}
          </p>
          <div className="space-y-3">
            {REGIONAL_INTEREST_DATA.map((region) => (
              <div key={region.governorateEn} className="space-y-1">
                <div className="flex justify-between text-xs">
                  <span className="font-semibold">
                    {isAr ? region.governorateAr : region.governorateEn}
                  </span>
                  <span className="font-bold text-primary">{region.sharePct}%</span>
                </div>
                <div className="h-2 w-full overflow-hidden rounded-full bg-secondary">
                  <div
                    className="h-full rounded-full bg-primary"
                    style={{ width: `${region.sharePct}%` }}
                  />
                </div>
              </div>
            ))}
          </div>
        </Card>

        <Card className="p-5">
          <h2 className="mb-1 text-base font-bold">
            {isAr ? 'اتجاهات التفاعل' : 'Engagement Trends'}
          </h2>
          <p className="mb-4 text-xs text-muted-foreground">
            {isAr ? 'مؤشر التفاعل المجمّع بين المشاهدة والحفظ' : 'Aggregated viewer-to-favorite engagement trend'}
          </p>
          <div className="h-64 w-full">
            <ResponsiveContainer width="100%" height="100%">
              <AreaChart data={engagementSeries}>
                <CartesianGrid strokeDasharray="3 3" stroke="hsl(var(--border))" />
                <XAxis dataKey="label" tick={{ fontSize: 11 }} stroke="hsl(var(--muted-foreground))" />
                <YAxis tick={{ fontSize: 11 }} stroke="hsl(var(--muted-foreground))" />
                <Tooltip
                  contentStyle={{
                    backgroundColor: 'hsl(var(--card))',
                    borderColor: 'hsl(var(--border))',
                    borderRadius: '10px',
                    fontSize: '12px',
                  }}
                />
                <Area
                  isAnimationActive={false}
                  type="monotone"
                  dataKey="uniqueViewers"
                  name={isAr ? 'المشاهدون الفريدون' : 'Unique Viewers'}
                  stroke="#3B82F6"
                  fill="#3B82F6"
                  fillOpacity={0.14}
                  strokeWidth={2}
                />
                <Area
                  isAnimationActive={false}
                  type="monotone"
                  dataKey="favorites"
                  name={isAr ? 'إجراءات المفضلة' : 'Favorites'}
                  stroke="#10B981"
                  fill="#10B981"
                  fillOpacity={0.16}
                  strokeWidth={2}
                />
              </AreaChart>
            </ResponsiveContainer>
          </div>
        </Card>
      </div>
    </div>
  );
}
