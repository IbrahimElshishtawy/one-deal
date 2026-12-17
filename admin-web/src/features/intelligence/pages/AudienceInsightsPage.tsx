import React, { useState } from 'react';
import {
  Bar,
  BarChart,
  CartesianGrid,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import { Bookmark, Globe, ShieldCheck, Smartphone, Users2 } from 'lucide-react';
import { useI18n } from '../../../core/i18n/I18nContext';
import {
  Card,
  EmptyState,
  ErrorState,
  LoadingState,
  StatCard,
} from '../../../components/ui';
import { IntelligenceHeader } from '../components/IntelligenceHeader';
import {
  InterestConversionWidget,
  UnavailableMetricCard,
} from '../components/InterestConversionWidget';
import {
  useAudienceInsights,
  type IntelligenceTimeframe,
} from '../api/intelligenceApi';
import { formatNumber } from '../data/intelligenceMockData';

export function AudienceInsightsPage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';
  const [timeframe, setTimeframe] = useState<IntelligenceTimeframe>('30d');

  const { data, isLoading, isError, error, refetch, isFetching } =
    useAudienceInsights({ timeframe });

  return (
    <div data-testid="intelligence-audience-page" className="space-y-6">
      <IntelligenceHeader
        titleAr="رؤى الجمهور"
        titleEn="Audience Insights"
        subtitleAr="توزيع إقليمي وفئوي مجمع يحافظ على الخصوصية دون أي بيانات شخصية أو استنتاج عمري."
        subtitleEn="Privacy-safe aggregated regional, category, and engagement patterns without PII or inferred demographics."
        timeframe={timeframe}
        onTimeframeChange={setTimeframe}
        onRefresh={() => refetch()}
        isFetching={isFetching}
      />

      {isLoading ? (
        <LoadingState
          message={
            isAr ? 'جارٍ تحميل رؤى الجمهور...' : 'Loading audience insights...'
          }
        />
      ) : isError ? (
        <ErrorState
          message={
            error instanceof Error
              ? error.message
              : isAr
                ? 'تعذر تحميل رؤى الجمهور'
                : 'Failed to load audience insights'
          }
          onRetry={() => refetch()}
        />
      ) : !data ? (
        <EmptyState
          title={isAr ? 'لا توجد بيانات جمهور متاحة' : 'No audience data available'}
          description={
            isAr
              ? 'لم يتم تسجيل نشاط جمهور في الفترة المحددة.'
              : 'No audience activity recorded for the selected window.'
          }
        />
      ) : (
        <>
          {/* Privacy Guardrail Banner */}
          <Card className="flex items-start gap-3 border-emerald-500/30 bg-emerald-500/5 p-4 text-xs">
            <ShieldCheck className="mt-0.5 h-4 w-4 shrink-0 text-emerald-500" />
            <div>
              <p className="font-semibold text-foreground">
                {isAr
                  ? 'ضوابط الخصوصية مفعّلة'
                  : 'Privacy Guardrails Enforced'}
              </p>
              <p className="text-muted-foreground">
                {isAr
                  ? 'جميع الإحصاءات مجمّعة فقط؛ لا يتم عرض هويات المشترين أو الملاحظات الخاصة أو سجل التصفح الفردي.'
                  : 'All metrics are strictly aggregated. Individual buyer identities, private buyer notes, and personal browsing histories are never exposed.'}
              </p>
            </div>
          </Card>

          {/* Overview KPIs */}
          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
            <StatCard
              title={isAr ? 'المستخدمون النشطون' : 'Active Users'}
              value={formatNumber(data.kpis.totalActiveUsers, locale)}
              icon={<Users2 className="h-5 w-5 text-blue-500" />}
            />
            <StatCard
              title={isAr ? 'حافظو الإعلانات النشطون' : 'Active Savers'}
              value={formatNumber(data.kpis.activeSavers, locale)}
              icon={<Bookmark className="h-5 w-5 text-violet-500" />}
            />
            <StatCard
              title={isAr ? 'المتواصلون النشطون' : 'Active Inquirers'}
              value={formatNumber(data.kpis.activeInquirers, locale)}
              icon={<Users2 className="h-5 w-5 text-emerald-500" />}
            />
            <StatCard
              title={isAr ? 'إجمالي المفضلة بالفترة' : 'Period Favorites'}
              value={formatNumber(data.kpis.totalFavorites, locale)}
              icon={<Bookmark className="h-5 w-5 text-cyan-500" />}
            />
          </div>

          {/* Age Cohorts Explicitly Unavailable + Cross-Listing Notice */}
          <div className="grid grid-cols-1 gap-4 lg:grid-cols-2">
            <UnavailableMetricCard
              testId="age-cohorts-unavailable"
              titleAr="الفئات العمرية (Age Cohorts)"
              titleEn="Age Cohorts"
              reasonAr="لا يتم جمع تاريخ الميلاد أو العمر، ولا يتم استنتاج العمر أبداً من السلوك أو الصور أو الإشارات غير المباشرة."
              reasonEn={data.ageCohorts.reason}
            />
            <UnavailableMetricCard
              testId="audience-cross-listing-unavailable"
              titleAr="المستخدمون الفريدون عبر جميع الإعلانات"
              titleEn="Cross-Listing Unique Viewers"
              reasonAr="معرّف المشاهد مشفّر على مستوى كل إعلان فقط."
              reasonEn={data.privacyGuardrails.crossListingUniqueViewers.reason}
            />
          </div>

          {/* Regional & Category Interests */}
          <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
            <Card className="p-5">
              <h2 className="mb-4 text-base font-semibold">
                {isAr ? 'اهتمامات الفئات' : 'Category Interests'}
              </h2>
              {data.categoryInterests.length === 0 ? (
                <p className="text-sm text-muted-foreground">
                  {isAr ? 'لا توجد بيانات فئات.' : 'No category data yet.'}
                </p>
              ) : (
                <div className="h-64 w-full" dir="ltr">
                  <ResponsiveContainer width="100%" height="100%">
                    <BarChart
                      data={data.categoryInterests.map((c) => ({
                        name: isAr ? c.nameAr : c.nameEn,
                        favorites: c.favorites,
                        views: c.views,
                      }))}
                    >
                      <CartesianGrid strokeDasharray="3 3" stroke="hsl(var(--border))" />
                      <XAxis dataKey="name" tick={{ fontSize: 11 }} />
                      <YAxis tick={{ fontSize: 11 }} />
                      <Tooltip />
                      <Bar dataKey="favorites" fill="#8B5CF6" isAnimationActive={false} />
                      <Bar dataKey="views" fill="#06B6D4" isAnimationActive={false} />
                    </BarChart>
                  </ResponsiveContainer>
                </div>
              )}
            </Card>

            <Card className="p-5">
              <h2 className="mb-4 text-base font-semibold">
                {isAr ? 'التوزيع الإقليمي للطلب' : 'Regional Distribution'}
              </h2>
              {data.regionalDistribution.length === 0 ? (
                <p className="text-sm text-muted-foreground">
                  {isAr ? 'لا توجد بيانات إقليمية.' : 'No regional data yet.'}
                </p>
              ) : (
                <div className="space-y-2">
                  {data.regionalDistribution.slice(0, 8).map((r) => (
                    <div
                      key={r.governorateId}
                      className="flex items-center justify-between rounded-lg border px-3 py-2 text-xs"
                    >
                      <span className="font-semibold">
                        {isAr ? r.nameAr : r.nameEn}
                      </span>
                      <div className="flex items-center gap-3 text-muted-foreground">
                        <span>
                          {isAr ? 'مفضلة' : 'Favs'}: <strong>{r.favorites}</strong>
                        </span>
                        <span>
                          {isAr ? 'مشاهدات' : 'Views'}: <strong>{r.views}</strong>
                        </span>
                        <span>
                          {isAr ? 'تواصل' : 'Contacts'}: <strong>{r.uniqueContacts}</strong>
                        </span>
                      </div>
                    </div>
                  ))}
                </div>
              )}
            </Card>
          </div>

          {/* Language & Device Distribution */}
          <div className="grid grid-cols-1 gap-6 lg:grid-cols-2">
            <Card className="p-5">
              <div className="mb-3 flex items-center gap-2">
                <Globe className="h-4 w-4 text-primary" />
                <h2 className="text-base font-semibold">
                  {isAr ? 'توزيع اللغة المفضلة' : 'Preferred Language Distribution'}
                </h2>
              </div>
              <div className="space-y-2">
                {data.languageDistribution.map((lang) => (
                  <div
                    key={lang.language}
                    className="flex items-center justify-between rounded-lg border px-3 py-2 text-xs"
                  >
                    <span className="font-semibold uppercase">
                      {lang.language}
                    </span>
                    <span className="font-bold">{lang.count}</span>
                  </div>
                ))}
              </div>
            </Card>

            <Card className="p-5">
              <div className="mb-3 flex items-center gap-2">
                <Smartphone className="h-4 w-4 text-primary" />
                <h2 className="text-base font-semibold">
                  {isAr ? 'توزيع الأجهزة والمنصات' : 'Device Platform Distribution'}
                </h2>
              </div>
              {!data.deviceDistribution.available ? (
                <p className="text-xs text-muted-foreground">
                  {isAr
                    ? 'لم يتم تسجيل أجهزة في جدول user_devices بعد.'
                    : data.deviceDistribution.note ?? 'No device data recorded yet.'}
                </p>
              ) : (
                <div className="space-y-2">
                  {data.deviceDistribution.items.map((d) => (
                    <div
                      key={d.platform}
                      className="flex items-center justify-between rounded-lg border px-3 py-2 text-xs"
                    >
                      <span className="font-semibold uppercase">
                        {d.platform}
                      </span>
                      <span className="font-bold">{d.count}</span>
                    </div>
                  ))}
                </div>
              )}
            </Card>
          </div>

          {/* Separated Interest Stage Distribution */}
          <InterestConversionWidget data={data.interestDistribution} />
        </>
      )}
    </div>
  );
}
