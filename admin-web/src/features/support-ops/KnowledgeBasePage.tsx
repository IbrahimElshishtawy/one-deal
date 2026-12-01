import React, { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { BookOpen, Plus } from 'lucide-react';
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
  StatusBadge,
  Textarea,
} from '../../components/ui';

export function KnowledgeBasePage() {
  const { locale } = useI18n();
  const { hasPermission } = useAuth();
  const qc = useQueryClient();
  const isAr = locale === 'ar';
  const canManage = hasPermission('knowledge_base.manage');

  const [open, setOpen] = useState(false);
  const [form, setForm] = useState({
    slug: '',
    category: 'FAQ',
    titleAr: '',
    titleEn: '',
    bodyAr: '',
    bodyEn: '',
    audience: 'BOTH',
    isPublished: true,
  });

  const kbQ = useQuery({
    queryKey: ['admin-knowledge-base'],
    queryFn: ({ signal }) =>
      apiClient.get<any[]>('/admin/knowledge-base', undefined, { signal }),
  });

  const saveMut = useMutation({
    mutationFn: () => apiClient.post('/admin/knowledge-base', form),
    onSuccess: () => {
      setOpen(false);
      setForm({ slug: '', category: 'FAQ', titleAr: '', titleEn: '', bodyAr: '', bodyEn: '', audience: 'BOTH', isPublished: true });
      qc.invalidateQueries({ queryKey: ['admin-knowledge-base'] });
    },
  });

  if (kbQ.isLoading) return <LoadingState />;
  if (kbQ.isError) return <ErrorState onRetry={() => kbQ.refetch()} />;

  const articles = kbQ.data ?? [];

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div>
          <h1 className="flex items-center gap-2 text-2xl font-bold">
            <BookOpen className="h-6 w-6 text-primary" />
            {isAr ? 'قاعدة المعرفة والمساعدة' : 'Knowledge Base'}
          </h1>
          <p className="mt-1 text-sm text-muted-foreground">
            {isAr
              ? 'مقالات الدعم الداخلي وأدلة المساعدة المنشورة داخل تطبيق Deal One.'
              : 'Internal support guides and public help articles published to the Deal One mobile app.'}
          </p>
        </div>
        {canManage && (
          <Button onClick={() => setOpen(true)}>
            <Plus className="h-4 w-4" />
            {isAr ? 'مقال جديد' : 'New Article'}
          </Button>
        )}
      </div>

      <div className="grid gap-4 md:grid-cols-2">
        {articles.map((a) => (
          <Card key={a.id} className="space-y-2 p-4">
            <div className="flex items-center justify-between">
              <span className="font-mono text-xs text-muted-foreground">{a.category} · {a.audience}</span>
              <StatusBadge status={a.isPublished ? 'published' : 'draft'} />
            </div>
            <h3 className="font-bold">{isAr ? a.titleAr : a.titleEn}</h3>
            <p className="line-clamp-3 text-xs text-muted-foreground">
              {isAr ? a.bodyAr : a.bodyEn}
            </p>
          </Card>
        ))}
        {articles.length === 0 && (
          <Card className="p-6 text-center text-sm text-muted-foreground md:col-span-2">
            {isAr ? 'لا توجد مقالات في قاعدة المعرفة بعد.' : 'No knowledge base articles yet.'}
          </Card>
        )}
      </div>

      <Modal open={open} onClose={() => setOpen(false)} title={isAr ? 'إضافة / تعديل مقال' : 'Save Knowledge Base Article'}>
        <div className="space-y-3">
          <Input placeholder="slug (e.g. how-to-verify-seller)" value={form.slug} onChange={(e) => setForm({ ...form, slug: e.target.value })} />
          <div className="grid gap-2 sm:grid-cols-2">
            <Select value={form.category} onChange={(e) => setForm({ ...form, category: e.target.value })}>
              <option value="FAQ">FAQ</option>
              <option value="LOGIN">Login Issues</option>
              <option value="CREATE_LISTING">Create Listing</option>
              <option value="SELLER_VERIFICATION">Seller Verification</option>
              <option value="AD_POLICY">Ad Policy</option>
              <option value="USAGE_POLICY">Usage Policy</option>
              <option value="TROUBLESHOOTING">Troubleshooting</option>
            </Select>
            <Select value={form.audience} onChange={(e) => setForm({ ...form, audience: e.target.value })}>
              <option value="BOTH">Internal + Public App</option>
              <option value="PUBLIC_APP">Public App Only</option>
              <option value="INTERNAL_SUPPORT">Internal Support Only</option>
            </Select>
          </div>
          <Input placeholder="Title (AR)" value={form.titleAr} onChange={(e) => setForm({ ...form, titleAr: e.target.value })} />
          <Input placeholder="Title (EN)" value={form.titleEn} onChange={(e) => setForm({ ...form, titleEn: e.target.value })} />
          <Textarea placeholder="Body (AR)" value={form.bodyAr} onChange={(e) => setForm({ ...form, bodyAr: e.target.value })} />
          <Textarea placeholder="Body (EN)" value={form.bodyEn} onChange={(e) => setForm({ ...form, bodyEn: e.target.value })} />
          <div className="flex justify-end gap-2">
            <Button variant="outline" onClick={() => setOpen(false)}>{isAr ? 'إلغاء' : 'Cancel'}</Button>
            <Button onClick={() => saveMut.mutate()} disabled={!form.slug || !form.titleAr || saveMut.isPending}>
              {isAr ? 'حفظ المقال' : 'Save Article'}
            </Button>
          </div>
        </div>
      </Modal>
    </div>
  );
}
