import React from 'react';
import { Link } from 'react-router-dom';
import { Lock, Mail, Settings, ShieldCheck } from 'lucide-react';
import { useI18n } from '../../core/i18n/I18nContext';
import { Button, Card } from '../../components/ui';

export function EmailSettingsPage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="flex items-center gap-2 text-2xl font-bold">
            <Mail className="h-6 w-6 text-primary" />
            {isAr ? 'إعدادات البريد الإلكتروني' : 'Email Settings'}
          </h1>
          <p className="mt-1 text-sm text-muted-foreground">
            {isAr
              ? 'إدارة سياسات التحقق بالبريد الإلكتروني وبريد الدعم والتواصل.'
              : 'Manage email verification policies and transactional email configuration.'}
          </p>
        </div>
        <div className="flex items-center gap-2">
          <Link to="/auth-settings">
            <Button variant="outline" size="sm">
              <Lock className="h-4 w-4" />
              {isAr ? 'إعدادات المصادقة والأمان' : 'Auth & Security'}
            </Button>
          </Link>
          <Link to="/settings">
            <Button variant="outline" size="sm">
              <Settings className="h-4 w-4" />
              {isAr ? 'الإعدادات العامة' : 'General Settings'}
            </Button>
          </Link>
        </div>
      </div>

      <div className="grid gap-4 md:grid-cols-2">
        <Card className="p-5">
          <div className="flex items-center gap-2 text-sm font-semibold">
            <ShieldCheck className="h-4 w-4 text-emerald-600" />
            {isAr ? 'إعدادات SMTP ومفاتيح الإرسال' : 'SMTP & Provider Secrets'}
          </div>
          <p className="mt-2 text-xs leading-relaxed text-muted-foreground">
            {isAr
              ? 'تُدار بيانات خادم البريد (SMTP / Email Provider) بشكل آمن عبر متغيرات البيئة في الخادم ولا تُكشف للواجهة الأمامية.'
              : 'SMTP credentials and transactional email provider keys are managed securely on the backend and are never exposed to the dashboard.'}
          </p>
        </Card>

        <Card className="p-5">
          <div className="flex items-center gap-2 text-sm font-semibold">
            <Mail className="h-4 w-4 text-primary" />
            {isAr ? 'التحقق من البريد الإلكتروني' : 'Email Verification Policy'}
          </div>
          <p className="mt-2 text-xs leading-relaxed text-muted-foreground">
            {isAr
              ? 'يمكنك تفعيل أو تعطيل إلزامية التحقق من البريد الإلكتروني قبل تسجيل الدخول من صفحة إعدادات المصادقة والأمان.'
              : 'Configure whether email verification is required before login from the Auth & Security Settings page.'}
          </p>
        </Card>
      </div>
    </div>
  );
}
