import React, { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { KeyRound, QrCode, RefreshCw, ShieldCheck } from 'lucide-react';
import { apiClient, ApiClientError } from '../../core/api/client';
import { useI18n } from '../../core/i18n/I18nContext';
import { PermissionGate } from '../../core/auth/PermissionGate';
import {
  Button,
  Card,
  ErrorState,
  Input,
  LoadingState,
  Select,
  StatusBadge,
} from '../../components/ui';
import type {
  WhatsAppConnectionSnapshot,
  WhatsAppOtpSettings,
} from './whatsapp.types';

export function OtpChannelsPage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';
  const qc = useQueryClient();
  const [message, setMessage] = useState<{ type: 'ok' | 'err'; text: string } | null>(
    null,
  );

  const settingsQuery = useQuery({
    queryKey: ['admin-whatsapp-otp-settings'],
    queryFn: ({ signal }) =>
      apiClient.get<WhatsAppOtpSettings>('/admin/whatsapp/otp-settings', undefined, {
        signal,
      }),
  });

  const connectionQuery = useQuery({
    queryKey: ['admin-whatsapp-connection'],
    queryFn: ({ signal }) =>
      apiClient.get<WhatsAppConnectionSnapshot>(
        '/admin/whatsapp/connection',
        undefined,
        { signal },
      ),
  });

  const [form, setForm] = useState({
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

  useEffect(() => {
    if (settingsQuery.data) {
      setForm({
        providerType: settingsQuery.data.providerType,
        otpEnabled: settingsQuery.data.otpEnabled,
        otpExpirySeconds: settingsQuery.data.otpExpirySeconds,
        otpResendCooldownSeconds: settingsQuery.data.otpResendCooldownSeconds,
        otpMaxAttempts: settingsQuery.data.otpMaxAttempts,
        otpPhoneRateLimitPer15m: settingsQuery.data.otpPhoneRateLimitPer15m,
        otpIpRateLimitPer15m: settingsQuery.data.otpIpRateLimitPer15m,
        otpAccountRateLimitPer15m: settingsQuery.data.otpAccountRateLimitPer15m,
        fallbackToSms: settingsQuery.data.fallbackToSms,
      });
    }
  }, [settingsQuery.data]);

  const saveMutation = useMutation({
    mutationFn: () =>
      apiClient.put<WhatsAppOtpSettings>('/admin/whatsapp/otp-settings', form),
    onSuccess: () => {
      setMessage({
        type: 'ok',
        text: isAr
          ? 'تم حفظ إعدادات قنوات OTP بنجاح.'
          : 'OTP channel settings saved successfully.',
      });
      void qc.invalidateQueries({ queryKey: ['admin-whatsapp-otp-settings'] });
      void qc.invalidateQueries({ queryKey: ['admin-whatsapp-overview'] });
    },
    onError: (err) => {
      const text =
        err instanceof ApiClientError ? err.message : 'Failed to save OTP settings';
      setMessage({ type: 'err', text });
    },
  });

  if (settingsQuery.isLoading) return <LoadingState />;
  if (settingsQuery.isError) {
    return (
      <ErrorState
        message={isAr ? 'تعذر تحميل إعدادات قنوات OTP' : 'Failed to load OTP settings'}
        onRetry={() => void settingsQuery.refetch()}
      />
    );
  }

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="flex items-center gap-2 text-2xl font-bold">
            <KeyRound className="h-6 w-6 text-primary" />
            {isAr ? 'قنوات إرسال OTP' : 'OTP Delivery Channels'}
          </h1>
          <p className="mt-1 text-sm text-muted-foreground">
            {isAr
              ? 'إدارة مزود إرسال رموز التحقق عبر واتساب، الاحتياطي عبر SMS، وحدود الأمان.'
              : 'Configure active OTP delivery provider, WhatsApp availability, SMS fallback, and security bounds.'}
          </p>
        </div>
        <div className="flex items-center gap-2">
          <Link to="/whatsapp">
            <Button variant="outline" size="sm">
              <QrCode className="h-4 w-4" />
              {isAr ? 'ربط WhatsApp وQR' : 'WhatsApp QR Pairing'}
            </Button>
          </Link>
          <Button
            variant="outline"
            size="sm"
            onClick={() => {
              void settingsQuery.refetch();
              void connectionQuery.refetch();
            }}
          >
            <RefreshCw className="h-4 w-4" />
            {isAr ? 'تحديث' : 'Refresh'}
          </Button>
        </div>
      </div>

      {message && (
        <div
          className={`rounded-lg border px-4 py-3 text-sm ${
            message.type === 'ok'
              ? 'border-emerald-500/30 bg-emerald-500/10 text-emerald-700 dark:text-emerald-300'
              : 'border-destructive/30 bg-destructive/10 text-destructive'
          }`}
        >
          {message.text}
        </div>
      )}

      <div className="grid gap-4 md:grid-cols-3">
        <Card className="p-4">
          <p className="text-xs text-muted-foreground">
            {isAr ? 'حالة اتصال واتساب' : 'WhatsApp Connection'}
          </p>
          <div className="mt-2 flex items-center justify-between">
            <StatusBadge status={connectionQuery.data?.status || 'DISCONNECTED'} />
            <span className="font-mono text-xs text-muted-foreground">
              {connectionQuery.data?.connectedPhone || '—'}
            </span>
          </div>
        </Card>
        <Card className="p-4">
          <p className="text-xs text-muted-foreground">
            {isAr ? 'المزود النشط' : 'Active OTP Provider'}
          </p>
          <p className="mt-2 text-lg font-bold">{form.providerType}</p>
        </Card>
        <Card className="p-4">
          <p className="text-xs text-muted-foreground">
            {isAr ? 'الاحتياطي عبر SMS' : 'SMS Fallback'}
          </p>
          <p className="mt-2 text-lg font-bold">
            {form.fallbackToSms
              ? isAr
                ? 'مفعّل'
                : 'Enabled'
              : isAr
                ? 'معطّل'
                : 'Disabled'}
          </p>
        </Card>
      </div>

      <Card className="p-6">
        <div className="mb-4 flex items-center gap-2">
          <ShieldCheck className="h-5 w-5 text-primary" />
          <h2 className="text-lg font-semibold">
            {isAr ? 'إعدادات التسليم وحدود الأمان' : 'Delivery & Security Policy'}
          </h2>
        </div>

        <div className="grid gap-4 md:grid-cols-2">
          <div>
            <label className="mb-1 block text-xs font-medium">
              {isAr ? 'مزود واتساب النشط' : 'WhatsApp Provider'}
            </label>
            <Select
              value={form.providerType}
              onChange={(e) =>
                setForm((f) => ({
                  ...f,
                  providerType: e.target.value as 'BAILEYS_QR' | 'META_CLOUD',
                }))
              }
            >
              <option value="BAILEYS_QR">Baileys QR (Web Multi-Device)</option>
              <option value="META_CLOUD">Meta WhatsApp Cloud API</option>
            </Select>
          </div>

          <div className="flex flex-col justify-center gap-2 pt-2">
            <label className="flex items-center gap-2 text-sm">
              <input
                type="checkbox"
                checked={form.otpEnabled}
                onChange={(e) =>
                  setForm((f) => ({ ...f, otpEnabled: e.target.checked }))
                }
              />
              {isAr ? 'تفعيل إرسال OTP عبر واتساب' : 'Enable WhatsApp OTP delivery'}
            </label>
            <label className="flex items-center gap-2 text-sm">
              <input
                type="checkbox"
                checked={form.fallbackToSms}
                onChange={(e) =>
                  setForm((f) => ({ ...f, fallbackToSms: e.target.checked }))
                }
              />
              {isAr
                ? 'التحويل التلقائي إلى SMS عند تعذر واتساب'
                : 'Fallback to SMS when WhatsApp is unavailable'}
            </label>
          </div>

          <div>
            <label className="mb-1 block text-xs font-medium">
              {isAr ? 'مدة صلاحية الرمز (ثانية)' : 'OTP Expiry (seconds)'}
            </label>
            <Input
              type="number"
              min={60}
              max={900}
              value={form.otpExpirySeconds}
              onChange={(e) =>
                setForm((f) => ({ ...f, otpExpirySeconds: Number(e.target.value) }))
              }
            />
          </div>

          <div>
            <label className="mb-1 block text-xs font-medium">
              {isAr ? 'مهلة إعادة الإرسال (ثانية)' : 'Resend Cooldown (seconds)'}
            </label>
            <Input
              type="number"
              min={30}
              max={300}
              value={form.otpResendCooldownSeconds}
              onChange={(e) =>
                setForm((f) => ({
                  ...f,
                  otpResendCooldownSeconds: Number(e.target.value),
                }))
              }
            />
          </div>

          <div>
            <label className="mb-1 block text-xs font-medium">
              {isAr ? 'الحد الأقصى لمحاولات التحقق' : 'Max Verification Attempts'}
            </label>
            <Input
              type="number"
              min={3}
              max={10}
              value={form.otpMaxAttempts}
              onChange={(e) =>
                setForm((f) => ({ ...f, otpMaxAttempts: Number(e.target.value) }))
              }
            />
          </div>

          <div>
            <label className="mb-1 block text-xs font-medium">
              {isAr
                ? 'حد الطلبات لكل رقم (خلال 15 دقيقة)'
                : 'Phone Rate Limit (per 15 min)'}
            </label>
            <Input
              type="number"
              min={1}
              max={20}
              value={form.otpPhoneRateLimitPer15m}
              onChange={(e) =>
                setForm((f) => ({
                  ...f,
                  otpPhoneRateLimitPer15m: Number(e.target.value),
                }))
              }
            />
          </div>
        </div>

        <div className="mt-6 flex justify-end">
          <PermissionGate permission="whatsapp.settings.manage">
            <Button
              onClick={() => saveMutation.mutate()}
              disabled={saveMutation.isPending}
            >
              {saveMutation.isPending
                ? isAr
                  ? 'جاري الحفظ...'
                  : 'Saving...'
                : isAr
                  ? 'حفظ إعدادات OTP'
                  : 'Save OTP Settings'}
            </Button>
          </PermissionGate>
        </div>
      </Card>
    </div>
  );
}
