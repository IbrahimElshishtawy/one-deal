import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { ArrowRightLeft, MessageCircle, Send, XCircle } from 'lucide-react';
import { apiClient } from '../../core/api/client';
import { useAuth } from '../../core/auth/AuthContext';
import { useI18n } from '../../core/i18n/I18nContext';
import {
  Button,
  Card,
  ErrorState,
  Input,
  LoadingState,
  StatusBadge,
} from '../../components/ui';

export function LiveChatPage() {
  const { locale } = useI18n();
  const { hasPermission } = useAuth();
  const qc = useQueryClient();
  const isAr = locale === 'ar';
  const canManage = hasPermission('live_chat.manage');

  const [activeId, setActiveId] = useState<string | null>(null);
  const [message, setMessage] = useState('');

  const chatQ = useQuery({
    queryKey: ['admin-live-chat'],
    queryFn: ({ signal }) =>
      apiClient.get<{ sessions: any[]; cannedResponses: any[] }>(
        '/admin/live-chat/sessions',
        undefined,
        { signal },
      ),
  });

  const sendMut = useMutation({
    mutationFn: () =>
      apiClient.post(`/admin/live-chat/sessions/${activeId}/messages`, {
        body: message,
      }),
    onSuccess: () => {
      setMessage('');
      qc.invalidateQueries({ queryKey: ['admin-live-chat'] });
    },
  });

  const closeMut = useMutation({
    mutationFn: (id: string) =>
      apiClient.post(`/admin/live-chat/sessions/${id}/close`, {}),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['admin-live-chat'] }),
  });

  const convertMut = useMutation({
    mutationFn: (id: string) =>
      apiClient.post(`/admin/live-chat/sessions/${id}/convert-to-ticket`, {}),
    onSuccess: () => qc.invalidateQueries({ queryKey: ['admin-live-chat'] }),
  });

  if (chatQ.isLoading) return <LoadingState />;
  if (chatQ.isError) return <ErrorState onRetry={() => chatQ.refetch()} />;

  const sessions = chatQ.data?.sessions ?? [];
  const canned = chatQ.data?.cannedResponses ?? [];
  const activeSession = sessions.find((s) => s.id === activeId) ?? sessions[0] ?? null;

  return (
    <div className="space-y-4">
      <div>
        <h1 className="flex items-center gap-2 text-2xl font-bold">
          <MessageCircle className="h-6 w-6 text-primary" />
          {isAr ? 'محادثات الدعم الفني المباشرة' : 'Support Live Chat'}
        </h1>
        <p className="mt-1 text-xs text-muted-foreground">
          {isAr
            ? 'محادثات الدعم المباشر مع العملاء (معزولة تماماً عن المحادثات الخاصة بين البائع والمشتري).'
            : 'Dedicated customer support live chats (strictly isolated from private buyer-seller conversations).'}
        </p>
      </div>

      <div className="grid gap-4 lg:grid-cols-3">
        <Card className="space-y-2 p-3">
          {sessions.map((s) => (
            <button
              key={s.id}
              type="button"
              onClick={() => setActiveId(s.id)}
              className={`w-full rounded-lg border p-3 text-start text-sm transition ${
                activeSession?.id === s.id ? 'border-primary bg-primary/5' : 'hover:bg-muted'
              }`}
            >
              <div className="flex items-center justify-between">
                <span className="font-semibold">{s.subject || 'Support Chat'}</span>
                <StatusBadge status={s.status} />
              </div>
              <p className="mt-1 font-mono text-[11px] text-muted-foreground">
                User: {s.userId.slice(0, 8)}...
              </p>
            </button>
          ))}
          {sessions.length === 0 && (
            <p className="py-8 text-center text-sm text-muted-foreground">
              {isAr ? 'لا توجد محادثات دعم نشطة حالياً.' : 'No support chat sessions yet.'}
            </p>
          )}
        </Card>

        <Card className="flex flex-col justify-between p-4 lg:col-span-2">
          {activeSession ? (
            <>
              <div className="flex flex-wrap items-center justify-between gap-2 border-b pb-3">
                <div>
                  <p className="font-bold">{activeSession.subject || 'Support Chat'}</p>
                  <p className="text-xs text-muted-foreground">Status: {activeSession.status}</p>
                </div>
                {canManage && activeSession.status !== 'CLOSED' && (
                  <div className="flex gap-2">
                    <Button size="sm" variant="outline" onClick={() => convertMut.mutate(activeSession.id)}>
                      <ArrowRightLeft className="h-3.5 w-3.5" />
                      {isAr ? 'تحويل لتذكرة' : 'Convert to Ticket'}
                    </Button>
                    <Button size="sm" variant="destructive" onClick={() => closeMut.mutate(activeSession.id)}>
                      <XCircle className="h-3.5 w-3.5" />
                      {isAr ? 'إغلاق' : 'Close'}
                    </Button>
                  </div>
                )}
              </div>

              <div className="my-4 max-h-80 space-y-2 overflow-y-auto">
                {(activeSession.messages ?? []).map((m: any) => (
                  <div
                    key={m.id}
                    className={`max-w-[80%] rounded-xl p-3 text-sm ${
                      m.senderType === 'STAFF'
                        ? 'ms-auto bg-primary text-primary-foreground'
                        : 'bg-muted'
                    }`}
                  >
                    <p>{m.body}</p>
                  </div>
                ))}
              </div>

              {canManage && activeSession.status !== 'CLOSED' && (
                <div className="space-y-2 border-t pt-3">
                  <div className="flex flex-wrap gap-1.5">
                    {canned.map((c) => (
                      <button
                        key={c.id}
                        type="button"
                        onClick={() => setMessage(isAr ? c.bodyAr : c.bodyEn)}
                        className="rounded-full border bg-muted/60 px-2.5 py-1 text-xs hover:bg-muted"
                      >
                        {c.shortcut}
                      </button>
                    ))}
                  </div>
                  <div className="flex gap-2">
                    <Input
                      value={message}
                      onChange={(e) => setMessage(e.target.value)}
                      placeholder={isAr ? 'اكتب ردك...' : 'Type your reply...'}
                    />
                    <Button
                      onClick={() => {
                        setActiveId(activeSession.id);
                        sendMut.mutate();
                      }}
                      disabled={!message.trim() || sendMut.isPending}
                    >
                      <Send className="h-4 w-4" />
                    </Button>
                  </div>
                </div>
              )}
            </>
          ) : (
            <p className="py-12 text-center text-sm text-muted-foreground">
              {isAr ? 'اختر محادثة للبدء.' : 'Select a support chat session.'}
            </p>
          )}
        </Card>
      </div>
    </div>
  );
}
