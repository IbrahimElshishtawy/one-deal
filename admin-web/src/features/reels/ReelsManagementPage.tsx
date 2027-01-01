import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { apiClient } from '../../core/api/client';
import { PermissionGate } from '../../core/auth/PermissionGate';
import { useI18n } from '../../core/i18n/I18nContext';
import { useToast } from '../../components/ToastContext';
import {
  Button,
  Card,
  EmptyState,
  ErrorState,
  Input,
  LoadingState,
  Modal,
  Select,
  StatCard,
  StatusBadge,
  Textarea,
} from '../../components/ui';

type ModerationAction = 'APPROVE' | 'REJECT' | 'REMOVE' | 'RESTORE';

interface AdminReelItem {
  id: string;
  title: string;
  caption?: string | null;
  sectionSlug: string;
  moderationStatus: string;
  publicationStatus: string;
  processingStatus: string;
  createdAt: string;
  viewsCount: number;
  likesCount: number;
  commentsCount: number;
  savesCount: number;
  sharesCount: number;
  account?: { id: string; displayName: string } | null;
  creator?: { id: string; fullName: string } | null;
  videoAsset?: {
    streamUid: string;
    processingStatus: string;
    durationSeconds?: number | null;
    streamThumbnailUrl?: string | null;
  } | null;
}

interface ReelsListResponse {
  items: AdminReelItem[];
  total: number;
  page: number;
  limit: number;
}

interface ReelsAnalyticsSummary {
  totalReels: number;
  publishedReels: number;
  pendingReviewReels: number;
  rejectedReels: number;
  engagement: {
    views: number;
    likes: number;
    comments: number;
    saves: number;
    shares: number;
  };
}

const SECTIONS = [
  { value: '', ar: 'كل الأقسام', en: 'All Sections' },
  { value: 'real-estate', ar: 'العقارات', en: 'Real Estate' },
  { value: 'home-appliances', ar: 'الأجهزة والديكور', en: 'Home Appliances' },
  { value: 'services', ar: 'الخدمات', en: 'Services' },
  { value: 'building-materials', ar: 'مواد البناء', en: 'Building Materials' },
  { value: 'cars', ar: 'السيارات', en: 'Cars' },
  { value: 'fashion', ar: 'الأزياء', en: 'Fashion' },
];

const STATUSES = [
  { value: '', ar: 'كل الحالات', en: 'All Statuses' },
  { value: 'PENDING_REVIEW', ar: 'قيد المراجعة', en: 'Pending Review' },
  { value: 'APPROVED', ar: 'منشور', en: 'Approved' },
  { value: 'REJECTED', ar: 'مرفوض', en: 'Rejected' },
  { value: 'SUSPENDED', ar: 'موقوف / محذوف', en: 'Suspended' },
  { value: 'DRAFT', ar: 'مسودة', en: 'Draft' },
];

const MODERATE_PERMS = [
  'reels.moderate',
  'reels.approve',
  'reels.reject',
  'reels.unpublish',
  'reels.delete',
  'listings.moderate',
];

export function ReelsManagementPage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';
  const toast = useToast();
  const queryClient = useQueryClient();

  const [statusFilter, setStatusFilter] = useState('PENDING_REVIEW');
  const [sectionFilter, setSectionFilter] = useState('');
  const [search, setSearch] = useState('');
  const [page, setPage] = useState(1);

  const [modalState, setModalState] = useState<{
    reel: AdminReelItem;
    action: ModerationAction;
  } | null>(null);
  const [reason, setReason] = useState('');

  const summaryQuery = useQuery({
    queryKey: ['admin-reels-summary'],
    queryFn: () => apiClient.get<ReelsAnalyticsSummary>('/admin/reels/analytics/summary'),
  });

  const listQuery = useQuery({
    queryKey: ['admin-reels-list', page, statusFilter, sectionFilter, search],
    queryFn: () =>
      apiClient.get<ReelsListResponse>('/admin/reels', {
        page,
        limit: 20,
        moderationStatus: statusFilter || undefined,
        sectionSlug: sectionFilter || undefined,
        search: search.trim() || undefined,
      }),
  });

  const moderateMutation = useMutation({
    mutationFn: ({
      reelId,
      action,
      note,
    }: {
      reelId: string;
      action: ModerationAction;
      note?: string;
    }) =>
      apiClient.post(`/admin/reels/${reelId}/moderate`, {
        action,
        reason: note?.trim() || undefined,
      }),
    onSuccess: () => {
      toast.notify(
        isAr ? 'تم تنفيذ إجراء المراجعة بنجاح' : 'Moderation action applied',
        'success',
      );
      setModalState(null);
      setReason('');
      queryClient.invalidateQueries({ queryKey: ['admin-reels-list'] });
      queryClient.invalidateQueries({ queryKey: ['admin-reels-summary'] });
    },
    onError: (err: Error) => {
      toast.notify(
        err.message || (isAr ? 'تعذر تنفيذ الإجراء' : 'Action failed'),
        'error',
      );
    },
  });

  const summary = summaryQuery.data;
  const rows = listQuery.data?.items ?? [];
  const total = listQuery.data?.total ?? 0;
  const totalPages = Math.max(1, Math.ceil(total / 20));

  const openActionModal = (reel: AdminReelItem, action: ModerationAction) => {
    setReason('');
    setModalState({ reel, action });
  };

  const confirmAction = () => {
    if (!modalState) return;
    if (
      (modalState.action === 'REJECT' || modalState.action === 'REMOVE') &&
      !reason.trim()
    ) {
      toast.notify(
        isAr ? 'يرجى إدخال سبب الرفض أو الإزالة' : 'Reason is required for reject/remove',
        'error',
      );
      return;
    }
    moderateMutation.mutate({
      reelId: modalState.reel.id,
      action: modalState.action,
      note: reason,
    });
  };

  return (
    <div className="space-y-6 p-4 md:p-6">
      <div>
        <h1 className="text-2xl font-bold text-slate-900 dark:text-white">
          {isAr ? 'إدارة ومراجعة الريلز' : 'Reels Moderation & Management'}
        </h1>
        <p className="mt-1 text-sm text-slate-500 dark:text-slate-400">
          {isAr
            ? 'مراجعة الفيديوهات المرسلة، مراقبة الأداء، واتخاذ إجراءات النشر والإزالة.'
            : 'Review submitted reels, monitor engagement, and manage moderation actions.'}
        </p>
      </div>

      {/* KPI Overview */}
      <div className="grid grid-cols-2 gap-4 md:grid-cols-3 lg:grid-cols-5">
        <StatCard
          title={isAr ? 'إجمالي الريلز' : 'Total Reels'}
          value={summary?.totalReels ?? 0}
        />
        <StatCard
          title={isAr ? 'قيد المراجعة' : 'Pending Review'}
          value={summary?.pendingReviewReels ?? 0}
        />
        <StatCard
          title={isAr ? 'المنشورة' : 'Published'}
          value={summary?.publishedReels ?? 0}
        />
        <StatCard
          title={isAr ? 'المرفوضة' : 'Rejected'}
          value={summary?.rejectedReels ?? 0}
        />
        <StatCard
          title={isAr ? 'إجمالي المشاهدات' : 'Total Views'}
          value={summary?.engagement.views ?? 0}
        />
      </div>

      {/* Filters */}
      <Card className="p-4">
        <div className="grid grid-cols-1 gap-3 md:grid-cols-4">
          <Input
            placeholder={isAr ? 'بحث بالعنوان أو الوصف...' : 'Search title or caption...'}
            value={search}
            onChange={(e) => {
              setSearch(e.target.value);
              setPage(1);
            }}
          />
          <Select
            value={statusFilter}
            onChange={(e) => {
              setStatusFilter(e.target.value);
              setPage(1);
            }}
          >
            {STATUSES.map((s) => (
              <option key={s.value} value={s.value}>
                {isAr ? s.ar : s.en}
              </option>
            ))}
          </Select>
          <Select
            value={sectionFilter}
            onChange={(e) => {
              setSectionFilter(e.target.value);
              setPage(1);
            }}
          >
            {SECTIONS.map((s) => (
              <option key={s.value} value={s.value}>
                {isAr ? s.ar : s.en}
              </option>
            ))}
          </Select>
          <Button
            variant="secondary"
            onClick={() => {
              setStatusFilter('');
              setSectionFilter('');
              setSearch('');
              setPage(1);
            }}
          >
            {isAr ? 'إعادة ضبط الفلاتر' : 'Reset Filters'}
          </Button>
        </div>
      </Card>

      {/* Moderation Queue Table */}
      <Card className="overflow-hidden">
        {listQuery.isLoading ? (
          <div className="p-8">
            <LoadingState />
          </div>
        ) : listQuery.isError ? (
          <div className="p-8">
            <ErrorState
              message={(listQuery.error as Error)?.message}
              onRetry={() => listQuery.refetch()}
            />
          </div>
        ) : rows.length === 0 ? (
          <div className="p-8">
            <EmptyState
              title={isAr ? 'لا توجد فيديوهات ريلز مطابقة' : 'No reels found'}
            />
          </div>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead className="border-b border-slate-200 bg-slate-50 text-slate-600 dark:border-slate-700 dark:bg-slate-800/50 dark:text-slate-300">
                <tr>
                  <th className="px-4 py-3 text-start">{isAr ? 'الفيديو' : 'Reel'}</th>
                  <th className="px-4 py-3 text-start">{isAr ? 'البائع' : 'Seller'}</th>
                  <th className="px-4 py-3 text-start">{isAr ? 'القسم' : 'Section'}</th>
                  <th className="px-4 py-3 text-start">{isAr ? 'الحالة' : 'Status'}</th>
                  <th className="px-4 py-3 text-start">{isAr ? 'التفاعل' : 'Engagement'}</th>
                  <th className="px-4 py-3 text-start">{isAr ? 'إجراءات' : 'Actions'}</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-200 dark:divide-slate-700">
                {rows.map((reel) => (
                  <tr key={reel.id} className="hover:bg-slate-50/50 dark:hover:bg-slate-800/30">
                    <td className="px-4 py-3">
                      <div className="flex items-center gap-3">
                        {reel.videoAsset?.streamThumbnailUrl ? (
                          <img
                            src={reel.videoAsset.streamThumbnailUrl}
                            alt={reel.title}
                            className="h-14 w-10 rounded object-cover"
                          />
                        ) : (
                          <div className="h-14 w-10 rounded bg-slate-200 dark:bg-slate-700" />
                        )}
                        <div>
                          <div className="font-medium text-slate-900 dark:text-white">
                            {reel.title}
                          </div>
                          <div className="text-xs text-slate-500">
                            {new Date(reel.createdAt).toLocaleDateString(isAr ? 'ar-EG' : 'en-US')}
                          </div>
                        </div>
                      </div>
                    </td>
                    <td className="px-4 py-3 text-slate-700 dark:text-slate-300">
                      {reel.account?.displayName ?? reel.creator?.fullName ?? '—'}
                    </td>
                    <td className="px-4 py-3 text-slate-700 dark:text-slate-300">
                      {reel.sectionSlug}
                    </td>
                    <td className="px-4 py-3">
                      <StatusBadge status={reel.moderationStatus} />
                    </td>
                    <td className="px-4 py-3 text-xs text-slate-500">
                      {isAr
                        ? `مشاهدة ${reel.viewsCount} • إعجاب ${reel.likesCount}`
                        : `${reel.viewsCount} views • ${reel.likesCount} likes`}
                    </td>
                    <td className="px-4 py-3">
                      <PermissionGate anyOf={MODERATE_PERMS}>
                        <div className="flex flex-wrap gap-2">
                          {reel.moderationStatus !== 'APPROVED' && (
                            <Button
                              size="sm"
                              onClick={() => openActionModal(reel, 'APPROVE')}
                            >
                              {isAr ? 'موافقة' : 'Approve'}
                            </Button>
                          )}
                          {reel.moderationStatus !== 'REJECTED' && (
                            <Button
                              size="sm"
                              variant="secondary"
                              onClick={() => openActionModal(reel, 'REJECT')}
                            >
                              {isAr ? 'رفض' : 'Reject'}
                            </Button>
                          )}
                          <Button
                            size="sm"
                            variant="destructive"
                            onClick={() => openActionModal(reel, 'REMOVE')}
                          >
                            {isAr ? 'إزالة' : 'Remove'}
                          </Button>
                        </div>
                      </PermissionGate>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}

        {/* Pagination */}
        {total > 20 && (
          <div className="flex items-center justify-between border-t border-slate-200 px-4 py-3 dark:border-slate-700">
            <span className="text-xs text-slate-500">
              {isAr ? `صفحة ${page} من ${totalPages}` : `Page ${page} of ${totalPages}`}
            </span>
            <div className="flex gap-2">
              <Button
                size="sm"
                variant="secondary"
                disabled={page <= 1}
                onClick={() => setPage((p) => Math.max(1, p - 1))}
              >
                {isAr ? 'السابق' : 'Previous'}
              </Button>
              <Button
                size="sm"
                variant="secondary"
                disabled={page >= totalPages}
                onClick={() => setPage((p) => p + 1)}
              >
                {isAr ? 'التالي' : 'Next'}
              </Button>
            </div>
          </div>
        )}
      </Card>

      {/* Moderation Confirmation Modal */}
      <Modal
        open={Boolean(modalState)}
        onClose={() => setModalState(null)}
        title={
          modalState?.action === 'APPROVE'
            ? isAr
              ? 'تأكيد الموافقة ونشر الريل'
              : 'Approve & Publish Reel'
            : modalState?.action === 'REJECT'
              ? isAr
                ? 'رفض الريل'
                : 'Reject Reel'
              : isAr
                ? 'إزالة / إيقاف الريل'
                : 'Remove / Unpublish Reel'
        }
      >
        <div className="space-y-4">
          <p className="text-sm text-slate-600 dark:text-slate-300">
            {modalState?.reel.title}
          </p>
          {(modalState?.action === 'REJECT' || modalState?.action === 'REMOVE') && (
            <div className="space-y-1.5">
              <label className="block text-sm font-medium text-slate-700 dark:text-slate-300">
                {isAr ? 'السبب (مطلوب)' : 'Reason (required)'}
              </label>
              <Textarea
                placeholder={
                  isAr ? 'اكتب سبب الرفض أو الإزالة...' : 'Enter moderation reason...'
                }
                value={reason}
                onChange={(e) => setReason(e.target.value)}
                rows={3}
              />
            </div>
          )}
          <div className="flex justify-end gap-2">
            <Button variant="secondary" onClick={() => setModalState(null)}>
              {isAr ? 'إلغاء' : 'Cancel'}
            </Button>
            <Button
              variant={modalState?.action === 'REMOVE' ? 'destructive' : 'primary'}
              disabled={moderateMutation.isPending}
              onClick={confirmAction}
            >
              {moderateMutation.isPending
                ? isAr
                  ? 'جاري التنفيذ...'
                  : 'Saving...'
                : isAr
                  ? 'تأكيد'
                  : 'Confirm'}
            </Button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
