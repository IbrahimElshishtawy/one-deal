import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  AlertTriangle,
  Headphones,
  MessageSquare,
  Plus,
  Send,
  ShieldAlert,
} from 'lucide-react';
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

export function CustomerSupportPage() {
  const { locale } = useI18n();
  const { hasPermission } = useAuth();
  const qc = useQueryClient();
  const isAr = locale === 'ar';

  const canCreate = hasPermission('support.tickets.create');
  const canUpdate = hasPermission('support.tickets.update');
  const canEscalate = hasPermission('support.tickets.escalate');

  const [statusFilter, setStatusFilter] = useState('');
  const [selected, setSelected] = useState<any | null>(null);
  const [replyText, setReplyText] = useState('');
  const [isInternalNote, setIsInternalNote] = useState(false);
  const [nextStatus, setNextStatus] = useState('in_progress');
  const [createOpen, setCreateOpen] = useState(false);
  const [newTicket, setNewTicket] = useState({
    userId: '',
    category: 'account',
    subject: '',
    description: '',
    priority: 'medium',
  });

  const dashboardQ = useQuery({
    queryKey: ['admin-support-dashboard'],
    queryFn: ({ signal }) =>
      apiClient.get<any>('/admin/support/dashboard', undefined, { signal }),
  });

  const ticketsQ = useQuery({
    queryKey: ['admin-enterprise-tickets', statusFilter],
    queryFn: ({ signal }) =>
      apiClient.get<any[]>(
        '/admin/support/enterprise-tickets',
        { status: statusFilter || undefined },
        { signal },
      ),
  });

  const replyMut = useMutation({
    mutationFn: () =>
      apiClient.post(`/admin/support/enterprise-tickets/${selected.id}/reply`, {
        message: replyText,
        isInternalNote,
        nextStatus,
      }),
    onSuccess: (updated) => {
      setSelected(updated);
      setReplyText('');
      qc.invalidateQueries({ queryKey: ['admin-enterprise-tickets'] });
      qc.invalidateQueries({ queryKey: ['admin-support-dashboard'] });
    },
  });

  const escalateMut = useMutation({
    mutationFn: (id: string) =>
      apiClient.patch(`/admin/support/enterprise-tickets/${id}/assign`, {
        escalate: true,
        reason: 'Escalated by support agent',
      }),
    onSuccess: () => {
      qc.invalidateQueries({ queryKey: ['admin-enterprise-tickets'] });
      qc.invalidateQueries({ queryKey: ['admin-support-dashboard'] });
    },
  });

  const createMut = useMutation({
    mutationFn: () =>
      apiClient.post('/admin/support/enterprise-tickets', newTicket),
    onSuccess: () => {
      setCreateOpen(false);
      setNewTicket({ userId: '', category: 'account', subject: '', description: '', priority: 'medium' });
      qc.invalidateQueries({ queryKey: ['admin-enterprise-tickets'] });
      qc.invalidateQueries({ queryKey: ['admin-support-dashboard'] });
    },
  });

  if (dashboardQ.isLoading || ticketsQ.isLoading) return <LoadingState />;
  if (dashboardQ.isError || ticketsQ.isError)
    return <ErrorState onRetry={() => { dashboardQ.refetch(); ticketsQ.refetch(); }} />;

  const stats = dashboardQ.data?.stats ?? {};
  const tickets = ticketsQ.data ?? [];

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div>
          <h1 className="flex items-center gap-2 text-2xl font-bold">
            <Headphones className="h-6 w-6 text-primary" />
            {isAr ? 'الدعم الفني ونظام التذاكر (SLA)' : 'Customer Support & Ticketing (SLA)'}
          </h1>
          <p className="mt-1 text-sm text-muted-foreground">
            {isAr
              ? 'إدارة التذاكر، الملاحظات الداخلية، التصعيد، ومتابعة أزمنة الاستجابة والحل (SLA).'
              : 'Manage support tickets, internal notes, escalations, and SLA compliance.'}
          </p>
        </div>
        {canCreate && (
          <Button onClick={() => setCreateOpen(true)}>
            <Plus className="h-4 w-4" />
            {isAr ? 'إنشاء تذكرة جديدة' : 'Create Ticket'}
          </Button>
        )}
      </div>

      <div className="grid gap-3 sm:grid-cols-2 lg:grid-cols-5">
        <StatCard title={isAr ? 'إجمالي التذاكر' : 'Total Tickets'} value={stats.total ?? 0} />
        <StatCard title={isAr ? 'مفتوحة / جديدة' : 'Open / New'} value={(stats.open ?? 0) + (stats.newCount ?? 0)} />
        <StatCard title={isAr ? 'قيد المعالجة' : 'In Progress'} value={stats.inProgress ?? 0} />
        <StatCard title={isAr ? 'متأخرة عن SLA' : 'SLA Overdue'} value={stats.overdueSla ?? 0} />
        <StatCard title={isAr ? 'متوسط الحل (دقيقة)' : 'Avg Resolution (m)'} value={stats.avgResolutionMinutes ?? 0} />
      </div>

      <Card className="p-4">
        <div className="mb-4 flex flex-wrap items-center justify-between gap-2">
          <Select
            className="w-48"
            value={statusFilter}
            onChange={(e) => setStatusFilter(e.target.value)}
          >
            <option value="">{isAr ? 'كل الحالات' : 'All Statuses'}</option>
            <option value="open">Open</option>
            <option value="in_progress">In Progress</option>
            <option value="waiting_customer">Waiting Customer</option>
            <option value="resolved">Resolved</option>
            <option value="closed">Closed</option>
          </Select>
        </div>

        <div className="overflow-x-auto">
          <table className="w-full text-sm">
            <thead>
              <tr className="border-b text-start text-xs text-muted-foreground">
                <th className="p-2">{isAr ? 'المرجع' : 'Ref'}</th>
                <th className="p-2">{isAr ? 'الموضوع' : 'Subject'}</th>
                <th className="p-2">{isAr ? 'التصنيف' : 'Category'}</th>
                <th className="p-2">{isAr ? 'الأولوية' : 'Priority'}</th>
                <th className="p-2">{isAr ? 'الحالة' : 'Status'}</th>
                <th className="p-2">{isAr ? 'إجراءات' : 'Actions'}</th>
              </tr>
            </thead>
            <tbody>
              {tickets.map((t) => (
                <tr key={t.id} className="border-b">
                  <td className="p-2 font-mono text-xs">{t.referenceNumber}</td>
                  <td className="p-2 font-medium">{t.subject}</td>
                  <td className="p-2 text-xs">{t.category}</td>
                  <td className="p-2"><StatusBadge status={t.priority} /></td>
                  <td className="p-2"><StatusBadge status={t.status} /></td>
                  <td className="p-2">
                    <div className="flex gap-2">
                      <Button size="sm" variant="outline" onClick={() => setSelected(t)}>
                        <MessageSquare className="h-3.5 w-3.5" />
                        {isAr ? 'عرض / رد' : 'Open'}
                      </Button>
                      {canEscalate && t.priority !== 'urgent' && (
                        <Button size="sm" variant="destructive" onClick={() => escalateMut.mutate(t.id)}>
                          <AlertTriangle className="h-3.5 w-3.5" />
                          {isAr ? 'تصعيد' : 'Escalate'}
                        </Button>
                      )}
                    </div>
                  </td>
                </tr>
              ))}
              {tickets.length === 0 && (
                <tr>
                  <td colSpan={6} className="p-6 text-center text-muted-foreground">
                    {isAr ? 'لا توجد تذاكر حالياً.' : 'No support tickets found.'}
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </Card>

      <Modal
        open={Boolean(selected)}
        onClose={() => setSelected(null)}
        title={selected ? `${selected.referenceNumber} — ${selected.subject}` : ''}
      >
        {selected && (
          <div className="space-y-4">
            <p className="rounded-lg bg-muted/50 p-3 text-sm">{selected.description}</p>
            <div className="max-h-56 space-y-2 overflow-y-auto">
              {(selected.responses ?? []).map((r: any, idx: number) => (
                <div
                  key={r.id ?? idx}
                  className={`rounded-lg border p-2.5 text-xs ${
                    r.isInternalNote ? 'border-amber-500/40 bg-amber-500/10' : 'bg-card'
                  }`}
                >
                  <div className="mb-1 flex items-center justify-between font-semibold">
                    <span>
                      {r.isInternalNote ? (isAr ? 'ملاحظة داخلية' : 'Internal Note') : r.senderType}
                    </span>
                    <span className="text-muted-foreground">
                      {r.createdAt ? new Date(r.createdAt).toLocaleString() : ''}
                    </span>
                  </div>
                  <p>{r.body}</p>
                </div>
              ))}
            </div>
            {canUpdate && (
              <div className="space-y-2 border-t pt-3">
                <Textarea
                  value={replyText}
                  onChange={(e) => setReplyText(e.target.value)}
                  placeholder={isAr ? 'اكتب الرد أو الملاحظة الداخلية...' : 'Write reply or internal note...'}
                />
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <label className="flex items-center gap-2 text-xs font-medium">
                    <input
                      type="checkbox"
                      checked={isInternalNote}
                      onChange={(e) => setIsInternalNote(e.target.checked)}
                    />
                    <ShieldAlert className="h-3.5 w-3.5 text-amber-500" />
                    {isAr ? 'ملاحظة داخلية للموظفين فقط' : 'Internal Staff Note Only'}
                  </label>
                  <Select
                    className="w-40"
                    value={nextStatus}
                    onChange={(e) => setNextStatus(e.target.value)}
                  >
                    <option value="in_progress">In Progress</option>
                    <option value="waiting_customer">Waiting Customer</option>
                    <option value="resolved">Resolved</option>
                    <option value="closed">Closed</option>
                  </Select>
                  <Button
                    onClick={() => replyMut.mutate()}
                    disabled={!replyText.trim() || replyMut.isPending}
                  >
                    <Send className="h-3.5 w-3.5" />
                    {isAr ? 'إرسال' : 'Send'}
                  </Button>
                </div>
              </div>
            )}
          </div>
        )}
      </Modal>

      <Modal
        open={createOpen}
        onClose={() => setCreateOpen(false)}
        title={isAr ? 'إنشاء تذكرة دعم بالنيابة عن عميل' : 'Create Support Ticket'}
      >
        <div className="space-y-3">
          <Input
            placeholder="Customer User UUID"
            value={newTicket.userId}
            onChange={(e) => setNewTicket({ ...newTicket, userId: e.target.value })}
          />
          <Select
            value={newTicket.category}
            onChange={(e) => setNewTicket({ ...newTicket, category: e.target.value })}
          >
            <option value="account">Account</option>
            <option value="login">Login</option>
            <option value="listings">Listings</option>
            <option value="sellers">Sellers</option>
            <option value="chat">Chat</option>
            <option value="media">Media / Video</option>
            <option value="app_issue">App Issue</option>
            <option value="complaint">Complaint</option>
          </Select>
          <Input
            placeholder={isAr ? 'عنوان المشكلة' : 'Subject'}
            value={newTicket.subject}
            onChange={(e) => setNewTicket({ ...newTicket, subject: e.target.value })}
          />
          <Textarea
            placeholder={isAr ? 'تفاصيل المشكلة' : 'Description'}
            value={newTicket.description}
            onChange={(e) => setNewTicket({ ...newTicket, description: e.target.value })}
          />
          <Select
            value={newTicket.priority}
            onChange={(e) => setNewTicket({ ...newTicket, priority: e.target.value })}
          >
            <option value="low">Low</option>
            <option value="medium">Medium</option>
            <option value="high">High</option>
            <option value="urgent">Urgent</option>
          </Select>
          <div className="flex justify-end gap-2">
            <Button variant="outline" onClick={() => setCreateOpen(false)}>
              {isAr ? 'إلغاء' : 'Cancel'}
            </Button>
            <Button
              onClick={() => createMut.mutate()}
              disabled={!newTicket.userId || !newTicket.subject || createMut.isPending}
            >
              {isAr ? 'إنشاء' : 'Create'}
            </Button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
