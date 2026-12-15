import React from 'react';
import { Link } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import { KeyRound, MessageSquareText, ShieldCheck } from 'lucide-react';
import { apiClient } from '../../core/api/client';
import { useI18n } from '../../core/i18n/I18nContext';
import { Button, Card, LoadingState } from '../../components/ui';
import type { WhatsAppOtpSettings } from '../whatsapp/whatsapp.types';

export function SmsSettingsPage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';

  const otpQuery = useQuery({
    queryKey: ['admin-whatsapp-otp-settings'],
    queryFn: ({ signal }) =>
      apiClient.get<WhatsAppOtpSettings>('/admin/whatsapp/otp-settings', undefined, {
        signal,
      }),
  });

  if (otpQuery.isLoading) return <LoadingState />;

  const fallbackEnabled = otpQuery.data?.fallbackToSms ?? true;

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="flex items-center gap-2 text-2xl font-bold">
            <MessageSquareText className="h-6 w-6 text-primary" />
            {isAr ? 'إعدادات SMS' : 'SMS Settings'}
          </h1>
          <p className="mt-1 text-sm text-muted-foreground">
            {isAr
              ? 'إدارة قناة الرسائل النصية الاحتياطية (SMS Fallback) لإرسال رموز التحقق عند تعذر واتساب.'
              : 'Manage SMS fallback delivery policy when WhatsApp OTP is unavailable.'}
          </p>
        </div>
        <Link to="/otp-channels">
          <Button variant="outline" size="sm">
            <KeyRound className="h-4 w-4" />
            {isAr ? 'إدارة قنوات OTP' : 'Manage OTP Channels'}
          </Button>
        </Link>
      </div>

      <div className="grid gap-4 md:grid-cols-2">
        <Card className="p-5">
          <p className="text-xs text-muted-foreground">
            {isAr ? 'حالة التحويل الاحتياطي SMS' : 'SMS Fallback Status'}
          </p>
          <p className="mt-2 text-xl font-bold">
            {fallbackEnabled
              ? isAr
                ? 'مفعّل كقناة احتياطية'
                : 'Enabled as Fallback'
              : isAr
                ? 'معطّل'
                : 'Disabled'}
          </p>
          <p className="mt-2 text-xs text-muted-foreground">
            {isAr
              ? 'يتم تفعيل أو تعطيل التحويل التلقائي من صفحة قنوات إرسال OTP مع تطبيق حدود الأمان في الخادم.'
              : 'Toggle SMS fallback from the OTP Delivery Channels page. Provider API keys remain secured in backend environment variables.'}
          </p>
        </Card>

        <Card className="p-5">
          <div className="flex items-center gap-2 text-sm font-semibold">
            <ShieldCheck className="h-4 w-4 text-emerald-600" />
            {isAr ? 'أمان بيانات المزود' : 'Provider Credential Security'}
          </div>
          <p className="mt-2 text-xs leading-relaxed text-muted-foreground">
            {isAr
              ? 'لا يتم عرض أو تخزين مفاتيح بوابة SMS في واجهة لوحة التحكم حفاظاً على الأمان. تُدار المفاتيح حصراً عبر متغيرات البيئة في الخادم.'
              : 'SMS gateway API keys and sender secrets are never exposed to the browser and are managed strictly via server environment configuration.'}
          </p>
        </Card>
      </div>
    </div>
  );
}
