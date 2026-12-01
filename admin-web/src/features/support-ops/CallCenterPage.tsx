import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Check, PhoneCall, Plus } from 'lucide-react';
import { apiClient } from '../../core/api/client';
import { useAuth } from '../../core/auth/AuthContext';
import { useI18n } from '../../core/i18n/I18nContext';
import {
  Button,
  Card,
  ErrorState,
  Input,
  LoadingState,
  Modal,
  Select,
  StatCard,
  StatusBadge,
  Textarea,
} from '../../components/ui';

export function CallCenterPage() {
  const { locale } = useI18n();
  const { hasPermission } = useAuth();
  const qc = useQueryClient();
  const isAr = locale === 'ar';
  const canManage = hasPermission('call_center.manage');

  const [openLog, setOpenLog] = useState(false);
  const [form, setForm] = useState({
    customerPhone: '',
    channel: 'PHONE',
    outcome: 'RESOLVED',
    notes: '',
    callbackAt: '',
    durationSeconds: 120,
  });

  const overviewQ = useQuery({
    queryKey: ['admin-call-center'],
    queryFn: ({ signal }) =>
      apiClient.get<any>('/admin/call-center/overview', undefined, { signal }),
  });

  const createMut = useMutation({
    mutationFn: () =>
      apiClient.post('/admin/call-center/logs', {
        ...form,
        callbackAt: form.callbackAt || null,
        durationSeconds: Number(form.durationSeconds),
      }),
    onSuccess: () => {
      setOpenLog(false);
      setForm({ customerPhone: '', channel: 'PHONE', outcome: 'RESOLVED', notes: '', callbackAt: '', durationSeconds: 120 });
      qc.invalidateQueries({ queryKey: ['admin-call-center'] });
    },
  });

  const doneCallbackMut = useMutation({
    mutationFn: (id: string) =>
      apiClient.patch(`/admin/call-center/logs/${id}/callback-done`, {}),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['admin-call-center'] }),
  });

  if (overviewQ.isLoading) return <LoadingState />;
  if (overviewQ.isError) return <ErrorState onRetry={() => overviewQ.refetch()} />;

  const data = overviewQ.data ?? {};

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div>
          <h1 className="flex items-center gap-2 text-2xl font-bold">
            <PhoneCall className="h-6 w-6 text-primary" />
            {isAr ? 'إدارة الكول سنتر' : 'Call Center Operations'}
          </h1>
          <p className="mt-1 text-xs text-muted-foreground">
            {data.telephonyNotice}
          </p>
        </div>
        {canManage && (
          <Button onClick={() => setOpenLog(true)}>
            <Plus className="h-4 w-4" />
            {isAr ? 'تسجيل تواصل / مكالمة' : 'Log Customer Call'}
          </Button>
        )}
      </div>

      <div className="grid gap-3 sm:grid-cols-3">
        <StatCard title={isAr ? 'إجمالي سجلات التواصل' : 'Total Contact Logs'} value={data.totalLogs ?? 0} />
        <StatCard title={isAr ? 'طلبات إعادة الاتصال المعلقة' : 'Pending Callbacks'} value={data.pendingCallbacksCount ?? 0} />
        <StatCard title={isAr ? 'الموظفون النشطون' : 'Active Agents'} value={Object.keys(data.agentCounts ?? {}).length} />
      </div>

      <div className="grid gap-4 lg:grid-cols-2">
        <Card className="p-4">
          <h2 className="mb-3 font-bold">
            {isAr ? 'طلبات إعادة الاتصال المجدولة' : 'Scheduled Callbacks'}
          </h2>
          <div className="space-y-2">
            {(data.pendingCallbacks ?? []).map((cb: any) => (
              <div key={cb.id} className="flex items-center justify-between rounded-lg border p-3 text-sm">
                <div>
                  <p className="font-semibold">{cb.customerPhone || 'N/A'}</p>
                  <p className="text-xs text-muted-foreground">{cb.notes}</p>
                  <p className="text-[11px] text-amber-600">
                    {cb.callbackAt ? new Date(cb.callbackAt).toLocaleString() : ''}
                  </p>
                </div>
                {canManage && (
                  <Button size="sm" variant="outline" onClick={() => doneCallbackMut.mutate(cb.id)}>
                    <Check className="h-3.5 w-3.5" />
                    {isAr ? 'تم' : 'Done'}
                  </Button>
                )}
              </div>
            ))}
            {(data.pendingCallbacks ?? []).length === 0 && (
              <p className="py-4 text-center text-sm text-muted-foreground">
                {isAr ? 'لا توجد طلبات إعادة اتصال معلقة.' : 'No pending callbacks.'}
              </p>
            )}
          </div>
        </Card>

        <Card className="p-4">
          <h2 className="mb-3 font-bold">
            {isAr ? 'أحدث سجلات التواصل' : 'Recent Call & Contact Logs'}
          </h2>
          <div className="space-y-2">
            {(data.recentLogs ?? []).slice(0, 15).map((log: any) => (
              <div key={log.id} className="rounded-lg border p-3 text-xs">
                <div className="flex items-center justify-between">
                  <span className="font-semibold">{log.customerPhone || log.channel}</span>
                  <StatusBadge status={log.outcome} />
                </div>
                {log.notes && <p className="mt-1 text-muted-foreground">{log.notes}</p>}
              </div>
            ))}
          </div>
        </Card>
      </div>

      <Modal
        open={openLog}
        onClose={() => setOpenLog(false)}
        title={isAr ? 'تسجيل نتيجة التواصل مع العميل' : 'Log Call / Contact Outcome'}
      >
        <div className="space-y-3">
          <Input
            placeholder={isAr ? 'رقم هاتف العميل' : 'Customer Phone'}
            value={form.customerPhone}
            onChange={(e) => setForm({ ...form, customerPhone: e.target.value })}
          />
          <Select value={form.outcome} onChange={(e) => setForm({ ...form, outcome: e.target.value })}>
            <option value="RESOLVED">Resolved</option>
            <option value="FOLLOW_UP">Follow Up Needed</option>
            <option value="CALLBACK_REQUESTED">Callback Requested</option>
            <option value="NO_ANSWER">No Answer</option>
            <option value="ESCALATED">Escalated</option>
          </Select>
          <Textarea
            placeholder={isAr ? 'ملاحظات ما بعد المكالمة' : 'Post-call notes'}
            value={form.notes}
            onChange={(e) => setForm({ ...form, notes: e.target.value })}
          />
          <Input
            type="datetime-local"
            value={form.callbackAt}
            onChange={(e) => setForm({ ...form, callbackAt: e.target.value })}
          />
          <div className="flex justify-end gap-2">
            <Button variant="outline" onClick={() => setOpenLog(false)}>
              {isAr ? 'إلغاء' : 'Cancel'}
            </Button>
            <Button onClick={() => createMut.mutate()} disabled={createMut.isPending}>
              {isAr ? 'حفظ السجل' : 'Save Log'}
            </Button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
