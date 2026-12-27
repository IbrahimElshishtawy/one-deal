import React, { useEffect, useMemo, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  AlertTriangle,
  CheckCircle2,
  KeyRound,
  Megaphone,
  MessageCircle,
  Phone,
  Plus,
  QrCode,
  RefreshCw,
  Send,
  Settings2,
  ShieldAlert,
  Unplug,
  Wifi,
  WifiOff,
} from 'lucide-react';
import { apiClient, ApiClientError } from '../../core/api/client';
import { useI18n } from '../../core/i18n/I18nContext';
import { PermissionGate } from '../../core/auth/PermissionGate';
import { DataTable, PaginationMeta } from '../../components/DataTable';
import {
  Button,
  Card,
  ErrorState,
  Input,
  LoadingState,
  Modal,
  Select,
  StatusBadge,
  Textarea,
} from '../../components/ui';
import {
  WhatsAppCampaignItem,
  WhatsAppCampaignPreview,
  WhatsAppConnectionSnapshot,
  WhatsAppCustomerItem,
  WhatsAppMessageLogItem,
  WhatsAppOtpSettings,
  WhatsAppOverviewResponse,
  WhatsAppTemplateItem,
} from './whatsapp.types';

type WhatsAppTab = 'overview' | 'connection' | 'otp' | 'messages' | 'campaigns';

function formatSecondsRemaining(isoDate: string | null, nowMs: number): number {
  if (!isoDate) return 0;
  const diff = Math.floor((new Date(isoDate).getTime() - nowMs) / 1000);
  return Math.max(0, diff);
}

export function WhatsAppManagementPage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';
  const qc = useQueryClient();

  const [activeTab, setActiveTab] = useState<WhatsAppTab>('overview');
  const [bannerError, setBannerError] = useState<string | null>(null);
  const [bannerSuccess, setBannerSuccess] = useState<string | null>(null);
  const [nowMs, setNowMs] = useState(() => Date.now());

  // Connection modals
  const [disconnectOpen, setDisconnectOpen] = useState(false);

  // OTP settings form state
  const [otpForm, setOtpForm] = useState({
    providerType: 'BAILEYS_QR' as 'BAILEYS_QR' | 'META_CLOUD',
    otpEnabled: true,
    otpExpirySeconds: 300,
    otpResendCooldownSeconds: 60,
    otpMaxAttempts: 5,
    otpPhoneRateLimitPer15m: 3,
    otpIpRateLimitPer15m: 10,
    otpAccountRateLimitPer15m: 5,
    fallbackToSms: true,
  });

  // Messages tab state
  const [customerSearch, setCustomerSearch] = useState('');
  const [selectedUserId, setSelectedUserId] = useState('');
  const [directPhone, setDirectPhone] = useState('');
  const [selectedTemplateId, setSelectedTemplateId] = useState('');
  const [directMessage, setDirectMessage] = useState('');
  const [msgPage, setMsgPage] = useState(1);
  const [msgStatusFilter, setMsgStatusFilter] = useState('all');
  const [msgTypeFilter, setMsgTypeFilter] = useState('all');

  // Campaigns tab state
  const [campaignName, setCampaignName] = useState('');
  const [campaignAudience, setCampaignAudience] = useState<
    'all' | 'verified_phone' | 'sellers' | 'buyers'
  >('verified_phone');
  const [campaignTemplateId, setCampaignTemplateId] = useState('');
  const [campaignCustomMessage, setCampaignCustomMessage] = useState('');
  const [campaignPreview, setCampaignPreview] =
    useState<WhatsAppCampaignPreview | null>(null);
  const [confirmCampaignOpen, setConfirmCampaignOpen] = useState(false);

  // New template modal
  const [templateModalOpen, setTemplateModalOpen] = useState(false);
  const [newTpl, setNewTpl] = useState({
    key: '',
    name: '',
    category: 'TRANSACTIONAL' as
      | 'OTP'
      | 'TRANSACTIONAL'
      | 'MARKETING'
      | 'SUPPORT',
    language: 'ar',
    body: '',
  });

  // Queries
  const overviewQuery = useQuery({
    queryKey: ['admin-whatsapp-overview'],
    queryFn: ({ signal }) =>
      apiClient.get<WhatsAppOverviewResponse>(
        '/admin/whatsapp/overview',
        undefined,
        { signal },
      ),
  });

  const diagnosticsQuery = useQuery({
    queryKey: ['admin-whatsapp-diagnostics'],
    retry: false,
    queryFn: ({ signal }) =>
      apiClient.get<{
        providerType: string;
        status: string;
        workerEnabled: boolean;
        redisAvailable: boolean;
        leaseOwnerActive: boolean;
        hasStoredSession: boolean;
        lastConnectedAt: string | null;
        lastDisconnectedAt: string | null;
        lastError: string | null;
        rootCauseHint?:
          | 'healthy'
          | 'whatsapp_connection'
          | 'queue_processing'
          | 'redis_unavailable';
        queue?: {
          mode: 'bullmq' | 'inline';
          waiting: number;
          active: number;
          delayed: number;
          failed: number;
          completed: number;
          workerActive: boolean;
        };
        recentProviderErrors?: Array<{
          id: string;
          messageType: string;
          errorMessage: string | null;
          attempts: number;
          createdAt: string;
        }>;
      }>('/admin/whatsapp/diagnostics', undefined, { signal }),
  });

  const connectionQuery = useQuery({
    queryKey: ['admin-whatsapp-connection'],
    queryFn: ({ signal }) =>
      apiClient.get<WhatsAppConnectionSnapshot>(
        '/admin/whatsapp/connection',
        undefined,
        { signal },
      ),
    refetchInterval: (query) => {
      const st = query.state.data?.status;
      return st === 'PAIRING' || st === 'RECONNECTING' ? 3000 : false;
    },
  });

  const otpSettingsQuery = useQuery({
    queryKey: ['admin-whatsapp-otp-settings'],
    queryFn: ({ signal }) =>
      apiClient.get<WhatsAppOtpSettings>(
        '/admin/whatsapp/otp-settings',
        undefined,
        { signal },
      ),
  });

  const templatesQuery = useQuery({
    queryKey: ['admin-whatsapp-templates'],
    queryFn: ({ signal }) =>
      apiClient.get<{ items: WhatsAppTemplateItem[] }>(
        '/admin/whatsapp/templates',
        undefined,
        { signal },
      ),
  });

  const customersQuery = useQuery({
    queryKey: ['admin-whatsapp-customers', customerSearch],
    enabled: activeTab === 'messages',
    queryFn: ({ signal }) =>
      apiClient.get<{ items: WhatsAppCustomerItem[] }>(
        '/admin/whatsapp/customers',
        { search: customerSearch || undefined, limit: 25 },
        { signal },
      ),
  });

  const messagesQuery = useQuery({
    queryKey: [
      'admin-whatsapp-messages',
      msgPage,
      msgStatusFilter,
      msgTypeFilter,
    ],
    enabled: activeTab === 'messages',
    queryFn: ({ signal }) =>
      apiClient.get<{ items: WhatsAppMessageLogItem[]; meta: PaginationMeta }>(
        '/admin/whatsapp/messages',
        {
          page: msgPage,
          limit: 20,
          status: msgStatusFilter,
          messageType: msgTypeFilter,
        },
        { signal },
      ),
  });

  const campaignsQuery = useQuery({
    queryKey: ['admin-whatsapp-campaigns'],
    enabled: activeTab === 'campaigns',
    queryFn: ({ signal }) =>
      apiClient.get<{ items: WhatsAppCampaignItem[] }>(
        '/admin/whatsapp/campaigns',
        undefined,
        { signal },
      ),
  });

  // Sync OTP settings form when query loads
  useEffect(() => {
    if (otpSettingsQuery.data) {
      setOtpForm({
        providerType: otpSettingsQuery.data.providerType,
        otpEnabled: otpSettingsQuery.data.otpEnabled,
        otpExpirySeconds: otpSettingsQuery.data.otpExpirySeconds,
        otpResendCooldownSeconds:
          otpSettingsQuery.data.otpResendCooldownSeconds,
        otpMaxAttempts: otpSettingsQuery.data.otpMaxAttempts,
        otpPhoneRateLimitPer15m: otpSettingsQuery.data.otpPhoneRateLimitPer15m,
        otpIpRateLimitPer15m: otpSettingsQuery.data.otpIpRateLimitPer15m,
        otpAccountRateLimitPer15m:
          otpSettingsQuery.data.otpAccountRateLimitPer15m,
        fallbackToSms: otpSettingsQuery.data.fallbackToSms,
      });
    }
  }, [otpSettingsQuery.data]);

  // Tick every second while QR is active
  const conn = connectionQuery.data ?? overviewQuery.data?.connection;
  useEffect(() => {
    if (conn?.status !== 'PAIRING' || !conn?.qrExpiresAt) return;
    const timer = setInterval(() => setNowMs(Date.now()), 1000);
    return () => clearInterval(timer);
  }, [conn?.status, conn?.qrExpiresAt]);

  const qrSecondsLeft = useMemo(
    () => formatSecondsRemaining(conn?.qrExpiresAt ?? null, nowMs),
    [conn?.qrExpiresAt, nowMs],
  );
  const isQrExpired =
    conn?.status === 'PAIRING' && (conn.qrExpired || qrSecondsLeft === 0);

  const showError = (err: unknown) => {
    setBannerSuccess(null);
    setBannerError(
      err instanceof ApiClientError
        ? err.message
        : isAr
          ? 'حدث خطأ غير متوقع'
          : 'Unexpected error occurred',
    );
  };

  const showSuccess = (msg: string) => {
    setBannerError(null);
    setBannerSuccess(msg);
  };

  const [localQr, setLocalQr] = useState<{
    qrCodeDataUrl: string;
    qrExpiresAt: string | null;
  } | null>(null);

  // Mutations
  const requestQrMutation = useMutation({
    mutationFn: () =>
      apiClient.post<{
        status: string;
        qrCodeDataUrl: string | null;
        qrExpiresAt: string | null;
        lastError: string | null;
      }>('/admin/whatsapp/connection/qr'),
    onSuccess: (data) => {
      setNowMs(Date.now());
      if (data?.lastError) {
        setBannerSuccess(null);
        setBannerError(data.lastError);
      } else if (data?.status === 'CONNECTED') {
        setLocalQr(null);
        showSuccess(
          isAr ? 'جهاز واتساب متصل بالفعل.' : 'WhatsApp device is already connected.',
        );
      } else if (data?.qrCodeDataUrl) {
        setLocalQr({
          qrCodeDataUrl: data.qrCodeDataUrl,
          qrExpiresAt: data.qrExpiresAt ?? null,
        });
        showSuccess(
          isAr
            ? 'تم إنشاء رمز QR للربط. امسحه عبر تطبيق واتساب خلال المهلة المحددة.'
            : 'Pairing QR generated. Scan with WhatsApp before it expires.',
        );
      } else {
        setBannerSuccess(null);
        setBannerError(
          isAr
            ? 'تعذر إنشاء رمز QR حالياً. حاول مرة أخرى.'
            : 'Unable to generate pairing QR right now. Please retry.',
        );
      }
      void qc.invalidateQueries({ queryKey: ['admin-whatsapp-connection'] });
      void qc.invalidateQueries({ queryKey: ['admin-whatsapp-overview'] });
    },
    onError: showError,
  });

  const reconnectMutation = useMutation({
    mutationFn: () =>
      apiClient.post<WhatsAppConnectionSnapshot>(
        '/admin/whatsapp/connection/reconnect',
      ),
    onSuccess: (data) => {
      if (data?.lastError) {
        setBannerSuccess(null);
        setBannerError(data.lastError);
      } else {
        showSuccess(
          isAr ? 'تم إرسال طلب إعادة الاتصال.' : 'Reconnection requested.',
        );
      }
      void qc.invalidateQueries({ queryKey: ['admin-whatsapp-connection'] });
      void qc.invalidateQueries({ queryKey: ['admin-whatsapp-overview'] });
    },
    onError: showError,
  });

  const disconnectMutation = useMutation({
    mutationFn: () =>
      apiClient.post('/admin/whatsapp/connection/disconnect', {
        clearSession: true,
      }),
    onSuccess: () => {
      setDisconnectOpen(false);
      showSuccess(
        isAr
          ? 'تم فصل جهاز واتساب ومسح بيانات الجلسة بأمان.'
          : 'WhatsApp device disconnected and session cleared.',
      );
      void qc.invalidateQueries({ queryKey: ['admin-whatsapp-connection'] });
      void qc.invalidateQueries({ queryKey: ['admin-whatsapp-overview'] });
    },
    onError: showError,
  });

  const saveOtpSettingsMutation = useMutation({
    mutationFn: () => apiClient.put('/admin/whatsapp/otp-settings', otpForm),
    onSuccess: () => {
      showSuccess(
        isAr
          ? 'تم حفظ إعدادات رموز التحقق عبر واتساب بنجاح.'
          : 'WhatsApp OTP settings saved.',
      );
      void qc.invalidateQueries({ queryKey: ['admin-whatsapp-otp-settings'] });
      void qc.invalidateQueries({ queryKey: ['admin-whatsapp-connection'] });
    },
    onError: showError,
  });

  const sendMessageMutation = useMutation({
    mutationFn: () =>
      apiClient.post('/admin/whatsapp/messages/send', {
        ...(selectedUserId ? { userId: selectedUserId } : {}),
        ...(!selectedUserId && directPhone ? { phone: directPhone } : {}),
        ...(selectedTemplateId ? { templateId: selectedTemplateId } : {}),
        ...(!selectedTemplateId && directMessage
          ? { message: directMessage }
          : {}),
      }),
    onSuccess: () => {
      setDirectMessage('');
      showSuccess(
        isAr
          ? 'تمت إضافة الرسالة إلى قائمة الإرسال بنجاح.'
          : 'WhatsApp message queued for delivery.',
      );
      void qc.invalidateQueries({ queryKey: ['admin-whatsapp-messages'] });
      void qc.invalidateQueries({ queryKey: ['admin-whatsapp-overview'] });
    },
    onError: showError,
  });

  const createTemplateMutation = useMutation({
    mutationFn: () => apiClient.post('/admin/whatsapp/templates', newTpl),
    onSuccess: () => {
      setTemplateModalOpen(false);
      setNewTpl({
        key: '',
        name: '',
        category: 'TRANSACTIONAL',
        language: 'ar',
        body: '',
      });
      showSuccess(
        isAr ? 'تم إنشاء القالب بنجاح.' : 'WhatsApp template created.',
      );
      void qc.invalidateQueries({ queryKey: ['admin-whatsapp-templates'] });
    },
    onError: showError,
  });

  const previewCampaignMutation = useMutation({
    mutationFn: () =>
      apiClient.post<WhatsAppCampaignPreview>(
        '/admin/whatsapp/campaigns/preview',
        {
          audienceType: campaignAudience,
          ...(campaignTemplateId ? { templateId: campaignTemplateId } : {}),
          ...(!campaignTemplateId && campaignCustomMessage
            ? { customMessage: campaignCustomMessage }
            : {}),
        },
      ),
    onSuccess: (data) => {
      setCampaignPreview(data);
      setBannerError(null);
    },
    onError: showError,
  });

  const launchCampaignMutation = useMutation({
    mutationFn: () =>
      apiClient.post('/admin/whatsapp/campaigns', {
        name: campaignName,
        audienceType: campaignAudience,
        ...(campaignTemplateId ? { templateId: campaignTemplateId } : {}),
        ...(!campaignTemplateId && campaignCustomMessage
          ? { customMessage: campaignCustomMessage }
          : {}),
        sendImmediately: true,
      }),
    onSuccess: () => {
      setConfirmCampaignOpen(false);
      setCampaignName('');
      setCampaignCustomMessage('');
      setCampaignPreview(null);
      showSuccess(
        isAr
          ? 'تم إنشاء الحملة وجدولة إرسالها بنجاح.'
          : 'Campaign created and queued for delivery.',
      );
      void qc.invalidateQueries({ queryKey: ['admin-whatsapp-campaigns'] });
      void qc.invalidateQueries({ queryKey: ['admin-whatsapp-overview'] });
    },
    onError: showError,
  });

  const tabs: Array<{
    id: WhatsAppTab;
    label: string;
    icon: React.ReactNode;
  }> = [
    {
      id: 'overview',
      label: isAr ? 'نظرة عامة' : 'Overview',
      icon: <MessageCircle className="h-4 w-4" />,
    },
    {
      id: 'connection',
      label: isAr ? 'ربط الجهاز' : 'Connect Device',
      icon: <QrCode className="h-4 w-4" />,
    },
    {
      id: 'otp',
      label: isAr ? 'إعدادات OTP' : 'OTP Settings',
      icon: <KeyRound className="h-4 w-4" />,
    },
    {
      id: 'messages',
      label: isAr ? 'الرسائل' : 'Messages',
      icon: <Send className="h-4 w-4" />,
    },
    {
      id: 'campaigns',
      label: isAr ? 'الحملات' : 'Campaigns',
      icon: <Megaphone className="h-4 w-4" />,
    },
  ];

  const isConnected = conn?.status === 'CONNECTED';

  return (
    <div className="space-y-5">
      {/* Header */}
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold tracking-tight">
            {isAr ? 'إدارة واتساب' : 'WhatsApp Management'}
          </h1>
          <p className="text-sm text-muted-foreground">
            {isAr
              ? 'إدارة ربط الجهاز، رموز التحقق OTP، الرسائل المباشرة والحملات.'
              : 'Manage device pairing, OTP delivery settings, direct messages, and campaigns.'}
          </p>
        </div>
        <div className="flex items-center gap-2">
          <span
            className={`inline-flex items-center gap-1.5 rounded-full px-3 py-1 text-xs font-semibold ${
              isConnected
                ? 'bg-emerald-100 text-emerald-800 dark:bg-emerald-950/60 dark:text-emerald-300'
                : 'bg-amber-100 text-amber-800 dark:bg-amber-950/60 dark:text-amber-300'
            }`}
          >
            {isConnected ? (
              <Wifi className="h-3.5 w-3.5" />
            ) : (
              <WifiOff className="h-3.5 w-3.5" />
            )}
            {conn?.status ?? 'DISCONNECTED'}
          </span>
          <Button
            variant="outline"
            size="sm"
            onClick={() => {
              void qc.invalidateQueries({
                queryKey: ['admin-whatsapp-overview'],
              });
              void qc.invalidateQueries({
                queryKey: ['admin-whatsapp-connection'],
              });
            }}
          >
            <RefreshCw className="h-3.5 w-3.5" />
            {isAr ? 'تحديث' : 'Refresh'}
          </Button>
        </div>
      </div>

      {/* Disconnected warning banner */}
      {conn && !isConnected && (
        <div className="flex flex-wrap items-center justify-between gap-3 rounded-xl border border-amber-300 bg-amber-50 p-3.5 text-sm text-amber-900 dark:border-amber-800 dark:bg-amber-950/40 dark:text-amber-200">
          <div className="flex items-center gap-2.5">
            <AlertTriangle className="h-4 w-4 shrink-0" />
            <span>
              {isAr
                ? 'جهاز واتساب غير متصل حالياً. لن يتم تسليم رسائل واتساب حتى يتم ربط الجهاز.'
                : 'WhatsApp device is currently disconnected. Outbound WhatsApp delivery requires an active connection.'}
            </span>
          </div>
          <Button
            size="sm"
            variant="outline"
            onClick={() => setActiveTab('connection')}
          >
            {isAr ? 'الانتقال لربط الجهاز' : 'Go to Connect Device'}
          </Button>
        </div>
      )}

      {/* Feedback alerts */}
      {bannerError && (
        <div className="flex items-center justify-between rounded-xl border border-destructive/40 bg-destructive/10 px-4 py-3 text-sm text-destructive">
          <span>{bannerError}</span>
          <button
            type="button"
            className="text-xs underline"
            onClick={() => setBannerError(null)}
          >
            {isAr ? 'إغلاق' : 'Dismiss'}
          </button>
        </div>
      )}
      {bannerSuccess && (
        <div className="flex items-center justify-between rounded-xl border border-emerald-400/50 bg-emerald-50 px-4 py-3 text-sm text-emerald-800 dark:bg-emerald-950/40 dark:text-emerald-200">
          <span className="flex items-center gap-2">
            <CheckCircle2 className="h-4 w-4" />
            {bannerSuccess}
          </span>
          <button
            type="button"
            className="text-xs underline"
            onClick={() => setBannerSuccess(null)}
          >
            {isAr ? 'إغلاق' : 'Dismiss'}
          </button>
        </div>
      )}

      {/* Tabs */}
      <div className="flex flex-wrap gap-1.5 border-b pb-2">
        {tabs.map((tab) => (
          <button
            key={tab.id}
            type="button"
            onClick={() => setActiveTab(tab.id)}
            className={`inline-flex items-center gap-2 rounded-lg px-3.5 py-2 text-sm font-medium transition ${
              activeTab === tab.id
                ? 'bg-primary text-primary-foreground shadow-sm'
                : 'text-muted-foreground hover:bg-muted hover:text-foreground'
            }`}
          >
            {tab.icon}
            {tab.label}
          </button>
        ))}
      </div>

      {/* TAB 1: OVERVIEW */}
      {activeTab === 'overview' && (
        <div className="space-y-5">
          {overviewQuery.isLoading ? (
            <LoadingState />
          ) : overviewQuery.isError ? (
            <ErrorState
              message={
                isAr
                  ? 'تعذر تحميل بيانات نظرة عامة لواتساب'
                  : 'Failed to load WhatsApp overview'
              }
              onRetry={() => void overviewQuery.refetch()}
            />
          ) : overviewQuery.data ? (
            <>
              <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
                <Card className="p-4">
                  <p className="text-xs font-medium text-muted-foreground">
                    {isAr ? 'حالة الاتصال' : 'Connection Status'}
                  </p>
                  <div className="mt-2 flex items-center justify-between">
                    <StatusBadge status={overviewQuery.data.connection.status} />
                    <span className="text-xs text-muted-foreground">
                      {overviewQuery.data.connection.providerType}
                    </span>
                  </div>
                  <p className="mt-2 truncate text-xs text-muted-foreground">
                    {overviewQuery.data.connection.connectedPhone ||
                      (isAr ? 'لا يوجد رقم متصل' : 'No phone connected')}
                  </p>
                </Card>

                <Card className="p-4">
                  <p className="text-xs font-medium text-muted-foreground">
                    {isAr ? 'الرسائل المرسلة' : 'Messages Sent'}
                  </p>
                  <p className="mt-2 text-2xl font-bold">
                    {overviewQuery.data.metrics.sentCount}
                  </p>
                  <p className="mt-1 text-xs text-muted-foreground">
                    {isAr ? 'الإجمالي' : 'Total'}:{' '}
                    {overviewQuery.data.metrics.totalMessages} (
                    {overviewQuery.data.metrics.deliveryRate}%)
                  </p>
                </Card>

                <Card className="p-4">
                  <p className="text-xs font-medium text-muted-foreground">
                    {isAr ? 'تم التسليم / الفشل' : 'Delivered / Failed'}
                  </p>
                  <div className="mt-2 flex items-baseline gap-3">
                    <span className="text-2xl font-bold text-emerald-600">
                      {overviewQuery.data.metrics.deliveredCount}
                    </span>
                    <span className="text-sm text-muted-foreground">/</span>
                    <span className="text-2xl font-bold text-destructive">
                      {overviewQuery.data.metrics.failedCount}
                    </span>
                  </div>
                  <p className="mt-1 text-xs text-muted-foreground">
                    {isAr ? 'قيد الانتظار' : 'Queued'}:{' '}
                    {overviewQuery.data.metrics.queuedCount}
                  </p>
                </Card>

                <Card className="p-4">
                  <p className="text-xs font-medium text-muted-foreground">
                    {isAr ? 'إحصائيات OTP (24 ساعة)' : 'OTP Statistics (24h)'}
                  </p>
                  <p className="mt-2 text-2xl font-bold">
                    {overviewQuery.data.otpStats.last24hSent}
                  </p>
                  <p className="mt-1 text-xs text-muted-foreground">
                    {isAr ? 'تم التحقق' : 'Verified'}:{' '}
                    {overviewQuery.data.otpStats.last24hVerified} •{' '}
                    {isAr ? 'فشل' : 'Failed'}:{' '}
                    {overviewQuery.data.otpStats.last24hFailed}
                  </p>
                </Card>
              </div>

              <Card className="p-4">
                <h2 className="mb-3 text-base font-semibold">
                  {isAr ? 'أحدث النشاطات' : 'Recent Activity'}
                </h2>
                <DataTable
                  data={overviewQuery.data.recentActivity}
                  rowKey={(r) => r.id}
                  columns={[
                    {
                      key: 'recipientPhone',
                      header: isAr ? 'المستلم' : 'Recipient',
                      render: (r) => (
                        <span className="font-mono text-xs">
                          {r.recipientPhone}
                        </span>
                      ),
                    },
                    {
                      key: 'messageType',
                      header: isAr ? 'النوع' : 'Type',
                      render: (r) => <StatusBadge status={r.messageType} />,
                    },
                    {
                      key: 'bodyPreview',
                      header: isAr ? 'المحتوى' : 'Preview',
                      render: (r) => (
                        <span className="line-clamp-1 max-w-xs text-xs text-muted-foreground">
                          {r.bodyPreview}
                        </span>
                      ),
                    },
                    {
                      key: 'status',
                      header: isAr ? 'الحالة' : 'Status',
                      render: (r) => <StatusBadge status={r.status} />,
                    },
                    {
                      key: 'queuedAt',
                      header: isAr ? 'الوقت' : 'Time',
                      render: (r) => (
                        <span className="text-xs text-muted-foreground">
                          {new Date(r.queuedAt).toLocaleString()}
                        </span>
                      ),
                    },
                  ]}
                />
              </Card>

              {diagnosticsQuery.data && (
                <Card className="p-4">
                  <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
                    <h3 className="text-sm font-semibold">
                      {isAr
                        ? 'تشخيص الاتصال وصحة طابور الإرسال (BullMQ)'
                        : 'Operational Diagnostics & Queue Health'}
                    </h3>
                    <span
                      className={`rounded-full px-2.5 py-0.5 text-xs font-medium ${
                        diagnosticsQuery.data.rootCauseHint === 'healthy'
                          ? 'bg-emerald-100 text-emerald-800 dark:bg-emerald-900/40 dark:text-emerald-300'
                          : 'bg-amber-100 text-amber-800 dark:bg-amber-900/40 dark:text-amber-300'
                      }`}
                    >
                      {diagnosticsQuery.data.rootCauseHint === 'healthy'
                        ? isAr
                          ? 'سليم'
                          : 'Healthy'
                        : diagnosticsQuery.data.rootCauseHint ===
                            'whatsapp_connection'
                          ? isAr
                            ? 'مشكلة اتصال واتساب'
                            : 'WhatsApp Connection Issue'
                          : diagnosticsQuery.data.rootCauseHint ===
                              'redis_unavailable'
                            ? isAr
                              ? 'Redis غير متاح'
                              : 'Redis Unavailable'
                            : isAr
                              ? 'مشكلة في طابور المعالجة'
                              : 'Queue Processing Issue'}
                    </span>
                  </div>
                  <div className="grid grid-cols-2 gap-3 text-xs sm:grid-cols-3 lg:grid-cols-6">
                    <div className="rounded-lg border p-2.5">
                      <p className="text-muted-foreground">
                        {isAr ? 'وضع الطابور' : 'Queue Mode'}
                      </p>
                      <p className="mt-1 font-semibold uppercase">
                        {diagnosticsQuery.data.queue?.mode ?? 'inline'}
                      </p>
                    </div>
                    <div className="rounded-lg border p-2.5">
                      <p className="text-muted-foreground">
                        {isAr ? 'قيد الانتظار' : 'Pending'}
                      </p>
                      <p className="mt-1 font-semibold">
                        {diagnosticsQuery.data.queue?.waiting ?? 0}
                      </p>
                    </div>
                    <div className="rounded-lg border p-2.5">
                      <p className="text-muted-foreground">
                        {isAr ? 'جاري المعالجة' : 'Active'}
                      </p>
                      <p className="mt-1 font-semibold">
                        {diagnosticsQuery.data.queue?.active ?? 0}
                      </p>
                    </div>
                    <div className="rounded-lg border p-2.5">
                      <p className="text-muted-foreground">
                        {isAr ? 'مؤجل / إعادة' : 'Delayed / Retry'}
                      </p>
                      <p className="mt-1 font-semibold">
                        {diagnosticsQuery.data.queue?.delayed ?? 0}
                      </p>
                    </div>
                    <div className="rounded-lg border p-2.5">
                      <p className="text-muted-foreground">
                        {isAr ? 'فشل' : 'Failed Jobs'}
                      </p>
                      <p className="mt-1 font-semibold text-red-600 dark:text-red-400">
                        {diagnosticsQuery.data.queue?.failed ?? 0}
                      </p>
                    </div>
                    <div className="rounded-lg border p-2.5">
                      <p className="text-muted-foreground">
                        {isAr ? 'العامل / Redis' : 'Worker / Redis'}
                      </p>
                      <p className="mt-1 font-semibold">
                        {diagnosticsQuery.data.workerEnabled ? 'ON' : 'OFF'} /{' '}
                        {diagnosticsQuery.data.redisAvailable ? 'OK' : 'DOWN'}
                      </p>
                    </div>
                  </div>
                  {diagnosticsQuery.data.recentProviderErrors &&
                    diagnosticsQuery.data.recentProviderErrors.length > 0 && (
                      <div className="mt-3 space-y-1.5 border-t pt-3">
                        <p className="text-xs font-medium text-muted-foreground">
                          {isAr
                            ? 'أحدث أخطاء مزود الإرسال (مخفية البيانات الحساسة)'
                            : 'Recent Sanitized Provider Errors'}
                        </p>
                        {diagnosticsQuery.data.recentProviderErrors.map((err) => (
                          <div
                            key={err.id}
                            className="flex flex-wrap items-center justify-between gap-2 rounded bg-muted/50 px-2.5 py-1.5 text-xs"
                          >
                            <span className="font-mono text-red-600 dark:text-red-400">
                              [{err.messageType}] {err.errorMessage || 'Failed'}
                            </span>
                            <span className="text-muted-foreground">
                              {isAr ? `محاولات: ${err.attempts}` : `Attempts: ${err.attempts}`}
                            </span>
                          </div>
                        ))}
                      </div>
                    )}
                </Card>
              )}
            </>
          ) : null}
        </div>
      )}

      {/* TAB 2: CONNECT DEVICE */}
      {activeTab === 'connection' && (
        <div className="space-y-5">
          {/* Operational Risk Notice */}
          <Card className="border-amber-300 bg-amber-50/70 p-4 dark:border-amber-800 dark:bg-amber-950/30">
            <div className="flex items-start gap-3">
              <ShieldAlert className="mt-0.5 h-5 w-5 shrink-0 text-amber-600" />
              <div className="space-y-1 text-xs text-amber-900 dark:text-amber-200">
                <p className="font-semibold">
                  {isAr
                    ? 'تنبيه تشغيلي وأمني حول الربط عبر QR'
                    : 'Operational & Account-Ban Risk Notice (QR Pairing)'}
                </p>
                <p>
                  {isAr
                    ? 'الربط عبر رمز QR يعتمد على بروتوكول WhatsApp Web غير الرسمي ولا يضمن استمرارية تسليم رموز OTP، كما قد يؤدي الإرسال المكثف إلى تقييد أو حظر الرقم. للاعتمادية الإنتاجية الكاملة، يُوصى بالتبديل إلى Meta WhatsApp Cloud API الرسمي من تبويب إعدادات OTP.'
                    : 'QR pairing uses the unofficial WhatsApp Web protocol and does not guarantee reliable OTP delivery. High-volume traffic may result in session drops or account bans. Switch to the official Meta WhatsApp Cloud API in OTP Settings for SLA-backed production delivery.'}
                </p>
              </div>
            </div>
          </Card>

          <div className="grid grid-cols-1 gap-5 lg:grid-cols-2">
            {/* QR Pairing Card */}
            <Card className="space-y-4 p-5">
              <div className="flex items-center justify-between">
                <h2 className="text-base font-semibold">
                  {isAr ? 'الربط عبر رمز QR' : 'QR Device Pairing'}
                </h2>
                <StatusBadge status={conn?.status ?? 'DISCONNECTED'} />
              </div>

              {(conn?.qrCodeDataUrl || (!isConnected && localQr?.qrCodeDataUrl)) && !isQrExpired ? (
                <div className="flex flex-col items-center gap-3 rounded-xl border bg-white p-5 text-center">
                  <img
                    src={conn?.qrCodeDataUrl || localQr?.qrCodeDataUrl || ''}
                    alt="WhatsApp Pairing QR Code"
                    className="h-64 w-64 rounded-lg border p-2"
                  />
                  <p className="text-xs font-medium text-slate-700">
                    {isAr
                      ? `تنتهي صلاحية الرمز خلال ${qrSecondsLeft} ثانية`
                      : `QR expires in ${qrSecondsLeft}s`}
                  </p>
                </div>
              ) : isQrExpired ? (
                <div className="flex flex-col items-center gap-3 rounded-xl border border-dashed p-8 text-center">
                  <AlertTriangle className="h-8 w-8 text-amber-500" />
                  <p className="text-sm font-medium">
                    {isAr
                      ? 'انتهت صلاحية رمز QR. اطلب رمزاً جديداً للمتابعة.'
                      : 'QR code expired. Request a fresh QR code to continue pairing.'}
                  </p>
                </div>
              ) : isConnected ? (
                <div className="flex flex-col items-center gap-2 rounded-xl border border-emerald-200 bg-emerald-50/50 p-8 text-center dark:border-emerald-900 dark:bg-emerald-950/30">
                  <CheckCircle2 className="h-10 w-10 text-emerald-600" />
                  <p className="text-sm font-semibold">
                    {isAr ? 'الجهاز متصل بنجاح' : 'WhatsApp Device Connected'}
                  </p>
                  <p className="font-mono text-xs text-muted-foreground">
                    {conn?.connectedPhone}
                  </p>
                </div>
              ) : (
                <div className="flex flex-col items-center gap-2 rounded-xl border border-dashed p-8 text-center text-muted-foreground">
                  <QrCode className="h-10 w-10 opacity-50" />
                  <p className="text-sm">
                    {isAr
                      ? 'اضغط على "إنشاء رمز QR" لبدء ربط جهاز واتساب.'
                      : 'Click "Generate Pairing QR" to link a WhatsApp device.'}
                  </p>
                </div>
              )}

              {conn?.lastError && (
                <p className="rounded-lg bg-destructive/10 p-2.5 text-xs text-destructive">
                  {conn.lastError}
                </p>
              )}

              <PermissionGate permission="whatsapp.connect">
                <div className="flex flex-wrap gap-2">
                  <Button
                    onClick={() => requestQrMutation.mutate()}
                    disabled={requestQrMutation.isPending}
                  >
                    <QrCode className="h-4 w-4" />
                    {requestQrMutation.isPending
                      ? isAr
                        ? 'جاري الإنشاء...'
                        : 'Generating...'
                      : isAr
                        ? 'إنشاء / تحديث رمز QR'
                        : 'Generate / Refresh QR'}
                  </Button>
                  <Button
                    variant="outline"
                    onClick={() => reconnectMutation.mutate()}
                    disabled={
                      reconnectMutation.isPending || !conn?.hasStoredSession
                    }
                  >
                    <RefreshCw className="h-4 w-4" />
                    {isAr ? 'إعادة الاتصال' : 'Reconnect'}
                  </Button>
                  <Button
                    variant="destructive"
                    onClick={() => setDisconnectOpen(true)}
                    disabled={disconnectMutation.isPending}
                  >
                    <Unplug className="h-4 w-4" />
                    {isAr ? 'فصل الجهاز' : 'Disconnect'}
                  </Button>
                </div>
              </PermissionGate>
            </Card>

            {/* Connected Account Details */}
            <Card className="space-y-4 p-5">
              <h2 className="text-base font-semibold">
                {isAr ? 'معلومات الحساب المتصل' : 'Connected Account Details'}
              </h2>
              <dl className="space-y-3 text-sm">
                <div className="flex justify-between border-b pb-2">
                  <dt className="text-muted-foreground">
                    {isAr ? 'المزود النشط' : 'Active Provider'}
                  </dt>
                  <dd className="font-medium">{conn?.providerType ?? '—'}</dd>
                </div>
                <div className="flex justify-between border-b pb-2">
                  <dt className="text-muted-foreground">
                    {isAr ? 'رقم الهاتف المتصل' : 'Connected Phone'}
                  </dt>
                  <dd className="font-mono font-medium">
                    {conn?.connectedPhone ?? '—'}
                  </dd>
                </div>
                <div className="flex justify-between border-b pb-2">
                  <dt className="text-muted-foreground">
                    {isAr ? 'اسم الحساب' : 'Account Name'}
                  </dt>
                  <dd className="font-medium">{conn?.displayName ?? '—'}</dd>
                </div>
                <div className="flex justify-between border-b pb-2">
                  <dt className="text-muted-foreground">
                    {isAr ? 'آخر اتصال' : 'Last Connected'}
                  </dt>
                  <dd className="text-xs">
                    {conn?.lastConnectedAt
                      ? new Date(conn.lastConnectedAt).toLocaleString()
                      : '—'}
                  </dd>
                </div>
                <div className="flex justify-between">
                  <dt className="text-muted-foreground">
                    {isAr ? 'حالة الجلسة المشفرة' : 'Encrypted Session Stored'}
                  </dt>
                  <dd className="font-medium">
                    {conn?.hasStoredSession
                      ? isAr
                        ? 'مشفرة ومحفوظة بالخادم'
                        : 'Encrypted on backend'
                      : isAr
                        ? 'لا توجد جلسة'
                        : 'None'}
                  </dd>
                </div>
              </dl>
            </Card>
          </div>
        </div>
      )}

      {/* TAB 3: OTP SETTINGS */}
      {activeTab === 'otp' && (
        <Card className="max-w-3xl space-y-5 p-5">
          <div className="flex items-center gap-2">
            <Settings2 className="h-5 w-5 text-primary" />
            <h2 className="text-base font-semibold">
              {isAr
                ? 'إعدادات رموز التحقق عبر واتساب (OTP)'
                : 'WhatsApp OTP Configuration'}
            </h2>
          </div>

          <div className="grid grid-cols-1 gap-4 sm:grid-cols-2">
            <label className="flex items-center justify-between rounded-lg border p-3 sm:col-span-2">
              <div>
                <p className="text-sm font-medium">
                  {isAr ? 'تفعيل OTP عبر واتساب' : 'Enable WhatsApp OTP'}
                </p>
                <p className="text-xs text-muted-foreground">
                  {isAr
                    ? 'إرسال رموز التحقق من تسجيل الدخول عبر واتساب عند توفر الاتصال.'
                    : 'Deliver login & signup OTP challenges over WhatsApp when connected.'}
                </p>
              </div>
              <input
                type="checkbox"
                checked={otpForm.otpEnabled}
                onChange={(e) =>
                  setOtpForm((f) => ({ ...f, otpEnabled: e.target.checked }))
                }
                className="h-4 w-4"
              />
            </label>

            <div>
              <label className="mb-1 block text-xs font-medium">
                {isAr ? 'مزود واتساب' : 'WhatsApp Provider'}
              </label>
              <Select
                value={otpForm.providerType}
                onChange={(e) =>
                  setOtpForm((f) => ({
                    ...f,
                    providerType: e.target.value as
                      | 'BAILEYS_QR'
                      | 'META_CLOUD',
                  }))
                }
              >
                <option value="BAILEYS_QR">
                  QR Web Session (Baileys Multi-Device)
                </option>
                <option value="META_CLOUD">
                  Official Meta WhatsApp Cloud API
                </option>
              </Select>
            </div>

            <label className="flex items-center justify-between rounded-lg border p-3">
              <span className="text-xs font-medium">
                {isAr
                  ? 'التحويل التلقائي إلى SMS عند عدم الاتصال'
                  : 'Fallback to SMS if WhatsApp unavailable'}
              </span>
              <input
                type="checkbox"
                checked={otpForm.fallbackToSms}
                onChange={(e) =>
                  setOtpForm((f) => ({ ...f, fallbackToSms: e.target.checked }))
                }
                className="h-4 w-4"
              />
            </label>

            <div>
              <label className="mb-1 block text-xs font-medium">
                {isAr
                  ? 'مدة صلاحية OTP (بالثواني: 60 - 600)'
                  : 'OTP Expiration (seconds: 60–600)'}
              </label>
              <Input
                type="number"
                min={60}
                max={600}
                value={otpForm.otpExpirySeconds}
                onChange={(e) =>
                  setOtpForm((f) => ({
                    ...f,
                    otpExpirySeconds: Number(e.target.value),
                  }))
                }
              />
            </div>

            <div>
              <label className="mb-1 block text-xs font-medium">
                {isAr
                  ? 'مهلة إعادة الإرسال (بالثواني: 30 - 300)'
                  : 'Resend Cooldown (seconds: 30–300)'}
              </label>
              <Input
                type="number"
                min={30}
                max={300}
                value={otpForm.otpResendCooldownSeconds}
                onChange={(e) =>
                  setOtpForm((f) => ({
                    ...f,
                    otpResendCooldownSeconds: Number(e.target.value),
                  }))
                }
              />
            </div>

            <div>
              <label className="mb-1 block text-xs font-medium">
                {isAr
                  ? 'الحد الأقصى لمحاولات التحقق (3 - 10)'
                  : 'Max Verification Attempts (3–10)'}
              </label>
              <Input
                type="number"
                min={3}
                max={10}
                value={otpForm.otpMaxAttempts}
                onChange={(e) =>
                  setOtpForm((f) => ({
                    ...f,
                    otpMaxAttempts: Number(e.target.value),
                  }))
                }
              />
            </div>

            <div>
              <label className="mb-1 block text-xs font-medium">
                {isAr
                  ? 'حد الطلبات لكل رقم (15 دقيقة)'
                  : 'Phone Rate Limit (per 15 min)'}
              </label>
              <Input
                type="number"
                min={1}
                max={20}
                value={otpForm.otpPhoneRateLimitPer15m}
                onChange={(e) =>
                  setOtpForm((f) => ({
                    ...f,
                    otpPhoneRateLimitPer15m: Number(e.target.value),
                  }))
                }
              />
            </div>

            <div>
              <label className="mb-1 block text-xs font-medium">
                {isAr
                  ? 'حد الطلبات لكل IP (15 دقيقة)'
                  : 'IP Rate Limit (per 15 min)'}
              </label>
              <Input
                type="number"
                min={1}
                max={100}
                value={otpForm.otpIpRateLimitPer15m}
                onChange={(e) =>
                  setOtpForm((f) => ({
                    ...f,
                    otpIpRateLimitPer15m: Number(e.target.value),
                  }))
                }
              />
            </div>

            <div>
              <label className="mb-1 block text-xs font-medium">
                {isAr
                  ? 'حد الطلبات لكل حساب (15 دقيقة)'
                  : 'Account Rate Limit (per 15 min)'}
              </label>
              <Input
                type="number"
                min={1}
                max={20}
                value={otpForm.otpAccountRateLimitPer15m}
                onChange={(e) =>
                  setOtpForm((f) => ({
                    ...f,
                    otpAccountRateLimitPer15m: Number(e.target.value),
                  }))
                }
              />
            </div>
          </div>

          <PermissionGate permission="whatsapp.settings.manage">
            <Button
              onClick={() => saveOtpSettingsMutation.mutate()}
              disabled={saveOtpSettingsMutation.isPending}
            >
              {saveOtpSettingsMutation.isPending
                ? isAr
                  ? 'جاري الحفظ...'
                  : 'Saving...'
                : isAr
                  ? 'حفظ الإعدادات'
                  : 'Save OTP Settings'}
            </Button>
          </PermissionGate>
        </Card>
      )}

      {/* TAB 4: MESSAGES */}
      {activeTab === 'messages' && (
        <div className="space-y-5">
          <PermissionGate permission="whatsapp.messages.send">
            <Card className="space-y-4 p-5">
              <div className="flex items-center justify-between">
                <h2 className="text-base font-semibold">
                  {isAr ? 'إرسال رسالة واتساب' : 'Send WhatsApp Message'}
                </h2>
                <PermissionGate permission="whatsapp.templates.manage">
                  <Button
                    size="sm"
                    variant="outline"
                    onClick={() => setTemplateModalOpen(true)}
                  >
                    <Plus className="h-3.5 w-3.5" />
                    {isAr ? 'قالب جديد' : 'New Template'}
                  </Button>
                </PermissionGate>
              </div>

              <div className="grid grid-cols-1 gap-4 md:grid-cols-2">
                <div>
                  <label className="mb-1 block text-xs font-medium">
                    {isAr ? 'البحث عن عميل' : 'Search Customer'}
                  </label>
                  <Input
                    value={customerSearch}
                    onChange={(e) => setCustomerSearch(e.target.value)}
                    placeholder={
                      isAr
                        ? 'ابحث بالاسم أو الرقم...'
                        : 'Search by name or phone...'
                    }
                  />
                  <Select
                    className="mt-2"
                    value={selectedUserId}
                    onChange={(e) => setSelectedUserId(e.target.value)}
                  >
                    <option value="">
                      {isAr
                        ? '— أو أدخل رقم هاتف مباشر —'
                        : '— Or enter phone number directly —'}
                    </option>
                    {(customersQuery.data?.items ?? []).map((u) => (
                      <option key={u.id} value={u.id}>
                        {u.fullName} ({u.phone})
                      </option>
                    ))}
                  </Select>
                </div>

                <div className="space-y-2">
                  <div>
                    <label className="mb-1 block text-xs font-medium">
                      {isAr ? 'رقم هاتف مباشر' : 'Direct Phone Number'}
                    </label>
                    <Input
                      value={directPhone}
                      onChange={(e) => setDirectPhone(e.target.value)}
                      disabled={Boolean(selectedUserId)}
                      placeholder="+201012345678"
                    />
                  </div>
                  <div>
                    <label className="mb-1 block text-xs font-medium">
                      {isAr ? 'قالب رسالة (اختياري)' : 'Template (Optional)'}
                    </label>
                    <Select
                      value={selectedTemplateId}
                      onChange={(e) => setSelectedTemplateId(e.target.value)}
                    >
                      <option value="">
                        {isAr ? 'رسالة مخصصة' : 'Custom message'}
                      </option>
                      {(templatesQuery.data?.items ?? [])
                        .filter((tpl) => tpl.category !== 'OTP')
                        .map((tpl) => (
                          <option key={tpl.id} value={tpl.id}>
                            {tpl.name} ({tpl.category})
                          </option>
                        ))}
                    </Select>
                  </div>
                </div>
              </div>

              {!selectedTemplateId && (
                <div>
                  <label className="mb-1 block text-xs font-medium">
                    {isAr ? 'نص الرسالة' : 'Message Text'}
                  </label>
                  <Textarea
                    value={directMessage}
                    onChange={(e) => setDirectMessage(e.target.value)}
                    placeholder={
                      isAr
                        ? 'اكتب رسالتك للعميل هنا...'
                        : 'Enter your WhatsApp message...'
                    }
                  />
                </div>
              )}

              <Button
                onClick={() => sendMessageMutation.mutate()}
                disabled={
                  sendMessageMutation.isPending ||
                  (!selectedUserId && !directPhone.trim()) ||
                  (!selectedTemplateId && !directMessage.trim())
                }
              >
                <Send className="h-4 w-4" />
                {sendMessageMutation.isPending
                  ? isAr
                    ? 'جاري الإرسال...'
                    : 'Queuing...'
                  : isAr
                    ? 'إرسال الرسالة'
                    : 'Send Message'}
              </Button>
            </Card>
          </PermissionGate>

          <Card className="space-y-3 p-4">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <h2 className="text-base font-semibold">
                {isAr ? 'سجل التسليم' : 'Delivery Log'}
              </h2>
              <div className="flex gap-2">
                <Select
                  className="w-36"
                  value={msgTypeFilter}
                  onChange={(e) => {
                    setMsgTypeFilter(e.target.value);
                    setMsgPage(1);
                  }}
                >
                  <option value="all">{isAr ? 'كل الأنواع' : 'All Types'}</option>
                  <option value="OTP">OTP</option>
                  <option value="DIRECT">DIRECT</option>
                  <option value="CAMPAIGN">CAMPAIGN</option>
                </Select>
                <Select
                  className="w-36"
                  value={msgStatusFilter}
                  onChange={(e) => {
                    setMsgStatusFilter(e.target.value);
                    setMsgPage(1);
                  }}
                >
                  <option value="all">
                    {isAr ? 'كل الحالات' : 'All Statuses'}
                  </option>
                  <option value="QUEUED">QUEUED</option>
                  <option value="SENT">SENT</option>
                  <option value="DELIVERED">DELIVERED</option>
                  <option value="FAILED">FAILED</option>
                </Select>
              </div>
            </div>

            <DataTable
              data={messagesQuery.data?.items ?? []}
              isLoading={messagesQuery.isLoading}
              meta={messagesQuery.data?.meta}
              onPageChange={setMsgPage}
              rowKey={(r) => r.id}
              columns={[
                {
                  key: 'recipientPhone',
                  header: isAr ? 'الهاتف' : 'Phone',
                  render: (r) => (
                    <span className="font-mono text-xs">{r.recipientPhone}</span>
                  ),
                },
                {
                  key: 'messageType',
                  header: isAr ? 'النوع' : 'Type',
                  render: (r) => <StatusBadge status={r.messageType} />,
                },
                {
                  key: 'bodyPreview',
                  header: isAr ? 'المعاينة' : 'Preview',
                  render: (r) => (
                    <span className="line-clamp-1 max-w-xs text-xs text-muted-foreground">
                      {r.bodyPreview}
                    </span>
                  ),
                },
                {
                  key: 'status',
                  header: isAr ? 'الحالة' : 'Status',
                  render: (r) => <StatusBadge status={r.status} />,
                },
                {
                  key: 'errorMessage',
                  header: isAr ? 'الخطأ' : 'Error',
                  render: (r) => (
                    <span className="text-xs text-destructive">
                      {r.errorMessage || '—'}
                    </span>
                  ),
                },
              ]}
            />
          </Card>
        </div>
      )}

      {/* TAB 5: CAMPAIGNS */}
      {activeTab === 'campaigns' && (
        <div className="space-y-5">
          <PermissionGate permission="whatsapp.campaigns.manage">
            <Card className="space-y-4 p-5">
              <h2 className="text-base font-semibold">
                {isAr ? 'إنشاء حملة واتساب' : 'Create WhatsApp Campaign'}
              </h2>

              <div className="grid grid-cols-1 gap-4 md:grid-cols-3">
                <div>
                  <label className="mb-1 block text-xs font-medium">
                    {isAr ? 'اسم الحملة' : 'Campaign Name'}
                  </label>
                  <Input
                    value={campaignName}
                    onChange={(e) => setCampaignName(e.target.value)}
                    placeholder={
                      isAr ? 'عروض نهاية الأسبوع' : 'Weekend Offers Campaign'
                    }
                  />
                </div>
                <div>
                  <label className="mb-1 block text-xs font-medium">
                    {isAr ? 'الجمهور المؤهل' : 'Eligible Customers'}
                  </label>
                  <Select
                    value={campaignAudience}
                    onChange={(e) =>
                      setCampaignAudience(
                        e.target.value as
                          | 'all'
                          | 'verified_phone'
                          | 'sellers'
                          | 'buyers',
                      )
                    }
                  >
                    <option value="verified_phone">
                      {isAr ? 'أرقام موثقة فقط' : 'Verified Phone Customers'}
                    </option>
                    <option value="all">
                      {isAr ? 'جميع العملاء النشطين' : 'All Active Customers'}
                    </option>
                    <option value="sellers">
                      {isAr ? 'البائعون المعتمدون' : 'Approved Sellers'}
                    </option>
                    <option value="buyers">
                      {isAr ? 'المشترون' : 'Buyers'}
                    </option>
                  </Select>
                </div>
                <div>
                  <label className="mb-1 block text-xs font-medium">
                    {isAr ? 'القالب' : 'Template'}
                  </label>
                  <Select
                    value={campaignTemplateId}
                    onChange={(e) => setCampaignTemplateId(e.target.value)}
                  >
                    <option value="">
                      {isAr ? 'رسالة مخصصة' : 'Custom message'}
                    </option>
                    {(templatesQuery.data?.items ?? [])
                      .filter((tpl) => tpl.category !== 'OTP')
                      .map((tpl) => (
                        <option key={tpl.id} value={tpl.id}>
                          {tpl.name}
                        </option>
                      ))}
                  </Select>
                </div>
              </div>

              {!campaignTemplateId && (
                <div>
                  <label className="mb-1 block text-xs font-medium">
                    {isAr ? 'نص الحملة' : 'Campaign Message'}
                  </label>
                  <Textarea
                    value={campaignCustomMessage}
                    onChange={(e) => setCampaignCustomMessage(e.target.value)}
                    placeholder={
                      isAr
                        ? 'مرحباً {{name}}، اكتشف العروض الجديدة على Deal One...'
                        : 'Hello {{name}}, discover new deals on Deal One...'
                    }
                  />
                </div>
              )}

              <div className="flex flex-wrap gap-2">
                <Button
                  variant="outline"
                  onClick={() => previewCampaignMutation.mutate()}
                  disabled={
                    previewCampaignMutation.isPending ||
                    (!campaignTemplateId && !campaignCustomMessage.trim())
                  }
                >
                  {isAr ? 'معاينة الحملة' : 'Preview Campaign'}
                </Button>
                <Button
                  onClick={() => setConfirmCampaignOpen(true)}
                  disabled={
                    !campaignName.trim() ||
                    (!campaignTemplateId && !campaignCustomMessage.trim())
                  }
                >
                  <Megaphone className="h-4 w-4" />
                  {isAr ? 'تأكيد وإرسال الحملة' : 'Confirm & Send Campaign'}
                </Button>
              </div>

              {campaignPreview && (
                <div className="rounded-xl border bg-muted/40 p-4 text-sm">
                  <p className="font-semibold">
                    {isAr
                      ? `العملاء المؤهلون: ${campaignPreview.estimatedRecipients}`
                      : `Eligible Recipients: ${campaignPreview.estimatedRecipients}`}
                  </p>
                  <p className="mt-2 whitespace-pre-wrap rounded-lg border bg-background p-3 text-xs">
                    {campaignPreview.renderedPreview}
                  </p>
                </div>
              )}
            </Card>
          </PermissionGate>

          <Card className="p-4">
            <h2 className="mb-3 text-base font-semibold">
              {isAr ? 'تتبع الحملات' : 'Campaign Progress'}
            </h2>
            <DataTable
              data={campaignsQuery.data?.items ?? []}
              isLoading={campaignsQuery.isLoading}
              rowKey={(r) => r.id}
              columns={[
                {
                  key: 'name',
                  header: isAr ? 'الحملة' : 'Campaign',
                  render: (r) => <span className="font-medium">{r.name}</span>,
                },
                {
                  key: 'status',
                  header: isAr ? 'الحالة' : 'Status',
                  render: (r) => <StatusBadge status={r.status} />,
                },
                {
                  key: 'progress',
                  header: isAr ? 'التقدم' : 'Progress',
                  render: (r) => {
                    const pct =
                      r.totalRecipients > 0
                        ? Math.round(
                            ((r.sentCount + r.failedCount) /
                              r.totalRecipients) *
                              100,
                          )
                        : 0;
                    return (
                      <div className="w-36 space-y-1">
                        <div className="h-2 overflow-hidden rounded-full bg-muted">
                          <div
                            className="h-full bg-primary transition-all"
                            style={{ width: `${pct}%` }}
                          />
                        </div>
                        <p className="text-[11px] text-muted-foreground">
                          {r.sentCount}/{r.totalRecipients} ({r.failedCount}{' '}
                          {isAr ? 'فشل' : 'failed'})
                        </p>
                      </div>
                    );
                  },
                },
                {
                  key: 'createdAt',
                  header: isAr ? 'التاريخ' : 'Created',
                  render: (r) => (
                    <span className="text-xs text-muted-foreground">
                      {new Date(r.createdAt).toLocaleString()}
                    </span>
                  ),
                },
              ]}
            />
          </Card>
        </div>
      )}

      {/* Disconnect Confirmation Modal */}
      <Modal
        open={disconnectOpen}
        onClose={() => setDisconnectOpen(false)}
        title={isAr ? 'فصل جهاز واتساب' : 'Disconnect WhatsApp Device'}
      >
        <p className="text-sm text-muted-foreground">
          {isAr
            ? 'سيتم فصل الجهاز الحالي ومسح بيانات الجلسة المشفرة من الخادم. ستحتاج إلى مسح رمز QR جديد لإعادة الربط.'
            : 'This will disconnect the active WhatsApp device and wipe the encrypted session from the server. You will need to scan a new QR code to reconnect.'}
        </p>
        <div className="mt-4 flex justify-end gap-2">
          <Button variant="outline" onClick={() => setDisconnectOpen(false)}>
            {isAr ? 'إلغاء' : 'Cancel'}
          </Button>
          <Button
            variant="destructive"
            onClick={() => disconnectMutation.mutate()}
            disabled={disconnectMutation.isPending}
          >
            <Phone className="h-4 w-4" />
            {isAr ? 'تأكيد الفصل' : 'Confirm Disconnect'}
          </Button>
        </div>
      </Modal>

      {/* Confirm Campaign Modal */}
      <Modal
        open={confirmCampaignOpen}
        onClose={() => setConfirmCampaignOpen(false)}
        title={isAr ? 'تأكيد إرسال الحملة' : 'Confirm Campaign Dispatch'}
      >
        <p className="text-sm text-muted-foreground">
          {isAr
            ? `هل أنت متأكد من إطلاق حملة "${campaignName}" وإضافتها إلى قائمة الإرسال؟`
            : `Are you sure you want to launch "${campaignName}" and queue delivery to eligible customers?`}
        </p>
        <div className="mt-4 flex justify-end gap-2">
          <Button
            variant="outline"
            onClick={() => setConfirmCampaignOpen(false)}
          >
            {isAr ? 'إلغاء' : 'Cancel'}
          </Button>
          <Button
            onClick={() => launchCampaignMutation.mutate()}
            disabled={launchCampaignMutation.isPending}
          >
            {launchCampaignMutation.isPending
              ? isAr
                ? 'جاري الإطلاق...'
                : 'Launching...'
              : isAr
                ? 'تأكيد الإرسال'
                : 'Confirm & Send'}
          </Button>
        </div>
      </Modal>

      {/* New Template Modal */}
      <Modal
        open={templateModalOpen}
        onClose={() => setTemplateModalOpen(false)}
        title={isAr ? 'إنشاء قالب واتساب' : 'Create WhatsApp Template'}
      >
        <div className="space-y-3">
          <Input
            placeholder={isAr ? 'المعرّف (مثال: promo_sale)' : 'Key (e.g. promo_sale)'}
            value={newTpl.key}
            onChange={(e) => setNewTpl((t) => ({ ...t, key: e.target.value }))}
          />
          <Input
            placeholder={isAr ? 'اسم القالب' : 'Template Name'}
            value={newTpl.name}
            onChange={(e) => setNewTpl((t) => ({ ...t, name: e.target.value }))}
          />
          <Select
            value={newTpl.category}
            onChange={(e) =>
              setNewTpl((t) => ({
                ...t,
                category: e.target.value as
                  | 'OTP'
                  | 'TRANSACTIONAL'
                  | 'MARKETING'
                  | 'SUPPORT',
              }))
            }
          >
            <option value="TRANSACTIONAL">TRANSACTIONAL</option>
            <option value="MARKETING">MARKETING</option>
            <option value="SUPPORT">SUPPORT</option>
            <option value="OTP">OTP</option>
          </Select>
          <Textarea
            placeholder={
              isAr
                ? 'نص القالب (يمكنك استخدام {{name}})'
                : 'Template body (supports {{name}} variables)'
            }
            value={newTpl.body}
            onChange={(e) => setNewTpl((t) => ({ ...t, body: e.target.value }))}
          />
          <div className="flex justify-end gap-2">
            <Button
              variant="outline"
              onClick={() => setTemplateModalOpen(false)}
            >
              {isAr ? 'إلغاء' : 'Cancel'}
            </Button>
            <Button
              onClick={() => createTemplateMutation.mutate()}
              disabled={
                createTemplateMutation.isPending ||
                !newTpl.key.trim() ||
                !newTpl.name.trim() ||
                !newTpl.body.trim()
              }
            >
              {isAr ? 'حفظ القالب' : 'Save Template'}
            </Button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
