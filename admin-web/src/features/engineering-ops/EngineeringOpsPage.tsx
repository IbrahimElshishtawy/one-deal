import { useQuery } from '@tanstack/react-query';
import { apiClient } from '../../core/api/client';
import { useI18n } from '../../core/i18n/I18nContext';

interface EngineeringOverview {
  projectsCount: number;
  appointmentsCount: number;
  locationsCount: number;
}

interface EngineeringProjectRow {
  id: string;
  name: string;
  projectTypeKey: string;
  status: string;
  estimatedBudget: number | null;
  currency: string;
}

export function EngineeringOpsPage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';

  const { data: overview, isLoading: loadingOverview } = useQuery({
    queryKey: ['admin-engineering-overview'],
    queryFn: ({ signal }) =>
      apiClient.get<EngineeringOverview>(
        '/admin/engineering-services/overview',
        undefined,
        { signal },
      ),
  });

  const { data: projectsData, isLoading: loadingProjects } = useQuery({
    queryKey: ['admin-engineering-projects'],
    queryFn: ({ signal }) =>
      apiClient.get<{ items: EngineeringProjectRow[] }>(
        '/admin/engineering-services/projects',
        { limit: 25 },
        { signal },
      ),
  });

  const projects = projectsData?.items ?? [];

  return (
    <div className="space-y-6 p-6">
      <div>
        <h1 className="text-2xl font-bold text-slate-900 dark:text-white">
          {isAr ? 'عمليات الخدمات الهندسية' : 'Engineering Services Operations'}
        </h1>
        <p className="mt-1 text-sm text-slate-500 dark:text-slate-400">
          {isAr
            ? 'إدارة المشاريع الهندسية، المعاينات والمواعيد، والمواقع المحفوظة ضمن صلاحيات RBAC.'
            : 'Manage engineering projects, inspection appointments, and saved locations with RBAC.'}
        </p>
      </div>

      <div className="grid grid-cols-1 gap-4 md:grid-cols-3">
        <div className="rounded-xl border border-slate-200 bg-white p-4 dark:border-slate-800 dark:bg-slate-900">
          <div className="text-xs font-medium text-slate-500">
            {isAr ? 'المشاريع الهندسية' : 'Engineering Projects'}
          </div>
          <div className="mt-1 text-2xl font-bold text-slate-900 dark:text-white">
            {loadingOverview ? '—' : (overview?.projectsCount ?? 0)}
          </div>
        </div>
        <div className="rounded-xl border border-slate-200 bg-white p-4 dark:border-slate-800 dark:bg-slate-900">
          <div className="text-xs font-medium text-slate-500">
            {isAr ? 'المعاينات والمواعيد' : 'Inspections & Appointments'}
          </div>
          <div className="mt-1 text-2xl font-bold text-slate-900 dark:text-white">
            {loadingOverview ? '—' : (overview?.appointmentsCount ?? 0)}
          </div>
        </div>
        <div className="rounded-xl border border-slate-200 bg-white p-4 dark:border-slate-800 dark:bg-slate-900">
          <div className="text-xs font-medium text-slate-500">
            {isAr ? 'المواقع الهندسية المحفوظة' : 'Saved Engineering Locations'}
          </div>
          <div className="mt-1 text-2xl font-bold text-slate-900 dark:text-white">
            {loadingOverview ? '—' : (overview?.locationsCount ?? 0)}
          </div>
        </div>
      </div>

      <div className="rounded-xl border border-slate-200 bg-white p-4 dark:border-slate-800 dark:bg-slate-900">
        <h2 className="mb-3 text-base font-semibold text-slate-900 dark:text-white">
          {isAr ? 'أحدث المشاريع الهندسية' : 'Recent Engineering Projects'}
        </h2>
        {loadingProjects ? (
          <div className="text-sm text-slate-500">
            {isAr ? 'جاري التحميل...' : 'Loading...'}
          </div>
        ) : projects.length === 0 ? (
          <div className="text-sm text-slate-500">
            {isAr ? 'لا توجد مشاريع هندسية حالياً.' : 'No engineering projects yet.'}
          </div>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead>
                <tr className="border-b border-slate-200 text-slate-500 dark:border-slate-800">
                  <th className="py-2 text-start">{isAr ? 'المشروع' : 'Project'}</th>
                  <th className="py-2 text-start">{isAr ? 'النوع' : 'Type'}</th>
                  <th className="py-2 text-start">{isAr ? 'الحالة' : 'Status'}</th>
                  <th className="py-2 text-start">{isAr ? 'الميزانية' : 'Budget'}</th>
                </tr>
              </thead>
              <tbody>
                {projects.map((p: EngineeringProjectRow) => (
                  <tr
                    key={p.id}
                    className="border-b border-slate-100 dark:border-slate-800/60"
                  >
                    <td className="py-2 font-medium text-slate-900 dark:text-white">
                      {p.name}
                    </td>
                    <td className="py-2 text-slate-600 dark:text-slate-300">
                      {p.projectTypeKey}
                    </td>
                    <td className="py-2 text-amber-600 dark:text-amber-400">
                      {p.status}
                    </td>
                    <td className="py-2 text-slate-700 dark:text-slate-300">
                      {p.estimatedBudget != null
                        ? `${p.estimatedBudget.toLocaleString()} ${p.currency}`
                        : '—'}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </div>
  );
}
