import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { ArrowDown, ArrowUp, CheckCircle2, Layers, Plus, RotateCcw, ShieldAlert, Trash2 } from 'lucide-react';
import { Button, Card, EmptyState, ErrorState, LoadingState, StatusBadge } from '../../../components/ui';
import { PermissionGate } from '../../../core/auth/PermissionGate';
import { uleApi } from '../api/uleApi';
import {
  ALLOWED_WORKFLOWS_BY_ACTION,
  ULE_ALLOWED_COMPONENTS,
  ULE_SECTIONS,
  type UleAllowedComponent,
  type UlePageTemplate,
  type UleTemplateSlot,
} from '../types/ule.types';
import { isWorkflowCompatibleWithAction, validateTemplateSlots } from '../validation/uleValidation';

type UleTab = 'overview' | 'builder' | 'attributes' | 'policies' | 'market_prices';

export function UleManagementPage() {
  const queryClient = useQueryClient();
  const [activeTab, setActiveTab] = useState<UleTab>('overview');
  const [selectedSection, setSelectedSection] = useState<string>('real-estate');
  const [editingTemplate, setEditingTemplate] = useState<UlePageTemplate | null>(null);
  const [draftSlots, setDraftSlots] = useState<UleTemplateSlot[]>([]);
  const [builderErrors, setBuilderErrors] = useState<string[]>([]);
  const [marketPricesDraft, setMarketPricesDraft] = useState<
    Array<{
      key: string;
      nameAr: string;
      nameEn: string;
      price: number;
      unitAr: string;
      unitEn: string;
      changePercent: number;
    }>
  >([]);
  const [syncNotice, setSyncNotice] = useState<string | null>(null);

  const overviewQuery = useQuery({
    queryKey: ['ule', 'overview'],
    queryFn: uleApi.getOverview,
  });

  const templatesQuery = useQuery({
    queryKey: ['ule', 'templates', selectedSection],
    queryFn: () => uleApi.listTemplates(selectedSection),
    enabled: activeTab === 'builder',
  });

  const attributesQuery = useQuery({
    queryKey: ['ule', 'attributes', selectedSection],
    queryFn: () => uleApi.listAttributes(selectedSection),
    enabled: activeTab === 'attributes',
  });

  const policiesQuery = useQuery({
    queryKey: ['ule', 'policies', selectedSection],
    queryFn: () => uleApi.listActionPolicies(selectedSection),
    enabled: activeTab === 'policies',
  });

  const marketPricesQuery = useQuery({
    queryKey: ['ule', 'market-prices'],
    queryFn: async () => {
      const data = await uleApi.getBuildingMaterialsMarketPrices();
      setMarketPricesDraft(
        data.map((d) => ({
          key: d.key,
          nameAr: d.nameAr,
          nameEn: d.nameEn,
          price: d.price,
          unitAr: d.unitAr,
          unitEn: d.unitEn,
          changePercent: d.changePercent,
        })),
      );
      return data;
    },
    enabled: activeTab === 'market_prices',
  });

  const saveMarketPricesMutation = useMutation({
    mutationFn: () =>
      uleApi.updateBuildingMaterialsMarketPrices(marketPricesDraft),
    onSuccess: (res) => {
      setSyncNotice(
        `تم تحديث أسعار السوق ومزامنة ${res.syncedListingsCount} منتج مرتبط بالسعر المتغير.`,
      );
      queryClient.invalidateQueries({ queryKey: ['ule', 'market-prices'] });
    },
  });

  const saveDraftMutation = useMutation({
    mutationFn: ({ id, sections }: { id: string; sections: UleTemplateSlot[] }) =>
      uleApi.saveDraft(id, { sections }),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['ule'] });
    },
  });

  const publishMutation = useMutation({
    mutationFn: (id: string) => uleApi.publishTemplate(id),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['ule'] });
    },
  });

  const rollbackMutation = useMutation({
    mutationFn: ({ id, versionId }: { id: string; versionId: string }) =>
      uleApi.rollbackTemplate(id, versionId, 'Admin rollback from ULE Builder'),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['ule'] });
    },
  });

  const togglePolicyMutation = useMutation({
    mutationFn: (payload: {
      sectionSlug: string;
      actionType: string;
      isEnabled: boolean;
      workflowCode?: string;
    }) => uleApi.upsertActionPolicy(payload),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['ule', 'policies'] });
    },
  });

  const startEditingTemplate = (tpl: UlePageTemplate) => {
    setEditingTemplate(tpl);
    const latest = tpl.versions[0];
    setDraftSlots(latest?.layoutSchemaJson?.sections ?? []);
    setBuilderErrors([]);
  };

  const addComponentSlot = (key: UleAllowedComponent) => {
    if (draftSlots.some((s) => s.componentKey === key)) return;
    setDraftSlots((prev) => [
      ...prev,
      { componentKey: key, sortOrder: prev.length, visible: true },
    ]);
  };

  const moveSlot = (index: number, delta: -1 | 1) => {
    const target = index + delta;
    if (target < 0 || target >= draftSlots.length) return;
    const next = [...draftSlots];
    const [item] = next.splice(index, 1);
    next.splice(target, 0, item);
    setDraftSlots(next.map((s, idx) => ({ ...s, sortOrder: idx })));
  };

  const removeSlot = (index: number) => {
    setDraftSlots((prev) =>
      prev.filter((_, i) => i !== index).map((s, idx) => ({ ...s, sortOrder: idx })),
    );
  };

  const handleSaveDraft = () => {
    if (!editingTemplate) return;
    const check = validateTemplateSlots(draftSlots);
    setBuilderErrors(check.errors);
    if (!check.valid) return;
    saveDraftMutation.mutate({ id: editingTemplate.id, sections: draftSlots });
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="text-2xl font-bold tracking-tight">
            Universal Listing Experience (ULE)
          </h1>
          <p className="text-sm text-muted-foreground">
            إدارة قوالب صفحات التفاصيل المعتمدة، الخصائص الديناميكية، وسياسات إجراءات التعامل للأقسام الستة.
          </p>
        </div>

        <div className="flex flex-wrap gap-2">
          {(
            [
              ['overview', 'نظرة عامة'],
              ['builder', 'باني القوالب'],
              ['attributes', 'الخصائص الديناميكية'],
              ['policies', 'سياسات الإجراءات'],
              ['market_prices', 'أسعار السوق اليوم'],
            ] as const
          ).map(([id, label]) => (
            <Button
              key={id}
              variant={activeTab === id ? 'primary' : 'secondary'}
              onClick={() => setActiveTab(id)}
            >
              {label}
            </Button>
          ))}
        </div>
      </div>

      {activeTab !== 'overview' && activeTab !== 'market_prices' && (
        <div className="flex flex-wrap gap-2">
          {ULE_SECTIONS.map((sec) => (
            <Button
              key={sec.slug}
              size="sm"
              variant={selectedSection === sec.slug ? 'primary' : 'secondary'}
              onClick={() => {
                setSelectedSection(sec.slug);
                setEditingTemplate(null);
              }}
            >
              {sec.labelAr}
            </Button>
          ))}
        </div>
      )}

      {activeTab === 'overview' && (
        <>
          {overviewQuery.isLoading && <LoadingState />}
          {overviewQuery.isError && (
            <ErrorState
              message="تعذر تحميل إحصائيات ULE."
              onRetry={() => overviewQuery.refetch()}
            />
          )}
          {overviewQuery.data && (
            <div className="space-y-6">
              <div className="grid grid-cols-1 gap-4 md:grid-cols-4">
                <Card className="p-4">
                  <div className="text-xs text-muted-foreground">الأقسام النشطة</div>
                  <div className="mt-1 text-2xl font-bold">
                    {overviewQuery.data.sectionsCount}
                  </div>
                </Card>
                <Card className="p-4">
                  <div className="text-xs text-muted-foreground">
                    القوالب (منشور / مسودة / مؤرشف)
                  </div>
                  <div className="mt-1 text-2xl font-bold">
                    {overviewQuery.data.templates.published} /{' '}
                    {overviewQuery.data.templates.draft} /{' '}
                    {overviewQuery.data.templates.archived}
                  </div>
                </Card>
                <Card className="p-4">
                  <div className="text-xs text-muted-foreground">
                    الخصائص الديناميكية (مجموعات / تعريفات)
                  </div>
                  <div className="mt-1 text-2xl font-bold">
                    {overviewQuery.data.attributeGroupsCount} /{' '}
                    {overviewQuery.data.attributeDefinitionsCount}
                  </div>
                </Card>
                <Card className="p-4">
                  <div className="text-xs text-muted-foreground">سياسات الإجراءات</div>
                  <div className="mt-1 text-2xl font-bold">
                    {overviewQuery.data.actionPoliciesCount}
                  </div>
                </Card>
              </div>

              <Card className="p-4">
                <h2 className="mb-3 text-base font-semibold">آخر تعديلات الإدارة (Audit Logs)</h2>
                {overviewQuery.data.recentAuditLogs.length === 0 ? (
                  <EmptyState title="لا توجد سجلات تعديل بعد" />
                ) : (
                  <div className="divide-y divide-border text-sm">
                    {overviewQuery.data.recentAuditLogs.map((log) => (
                      <div key={log.id} className="flex items-center justify-between py-2">
                        <div>
                          <span className="font-medium">{log.action}</span>{' '}
                          <span className="text-muted-foreground">({log.targetEntity})</span>
                        </div>
                        <span className="text-xs text-muted-foreground">
                          {new Date(log.createdAt).toLocaleString()}
                        </span>
                      </div>
                    ))}
                  </div>
                )}
              </Card>
            </div>
          )}
        </>
      )}

      {activeTab === 'builder' && (
        <div className="grid grid-cols-1 gap-6 lg:grid-cols-3">
          <Card className="p-4 lg:col-span-1">
            <h2 className="mb-3 flex items-center gap-2 text-base font-semibold">
              <Layers className="h-4 w-4" /> قوالب القسم
            </h2>
            {templatesQuery.isLoading && <LoadingState />}
            {templatesQuery.data?.length === 0 && (
              <EmptyState title="لا توجد قوالب مخصصة لهذا القسم بعد" />
            )}
            <div className="space-y-2">
              {templatesQuery.data?.map((tpl) => (
                <div
                  key={tpl.id}
                  className="flex items-center justify-between rounded-lg border border-border p-3"
                >
                  <div>
                    <div className="font-medium">{tpl.nameAr}</div>
                    <div className="text-xs text-muted-foreground">{tpl.code}</div>
                  </div>
                  <div className="flex items-center gap-2">
                    <StatusBadge status={tpl.status} />
                    <Button size="sm" variant="secondary" onClick={() => startEditingTemplate(tpl)}>
                      تعديل
                    </Button>
                  </div>
                </div>
              ))}
            </div>
          </Card>

          <Card className="p-4 lg:col-span-2">
            {!editingTemplate ? (
              <EmptyState title="اختر قالباً من القائمة لبدء التعديل والمعاينة" />
            ) : (
              <div className="space-y-4">
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <div>
                    <h3 className="text-lg font-semibold">{editingTemplate.nameAr}</h3>
                    <p className="text-xs text-muted-foreground">
                      مكونات معتمدة فقط (Whitelisted) — لا يُسمح بحقن HTML أو Scripts.
                    </p>
                  </div>
                  <div className="flex gap-2">
                    <PermissionGate permission="listing_templates.update">
                      <Button onClick={handleSaveDraft} disabled={saveDraftMutation.isPending}>
                        حفظ مسودة
                      </Button>
                    </PermissionGate>
                    <PermissionGate permission="listing_templates.publish">
                      <Button
                        variant="primary"
                        onClick={() => publishMutation.mutate(editingTemplate.id)}
                        disabled={publishMutation.isPending || !editingTemplate.draftVersionId}
                      >
                        <CheckCircle2 className="mr-1 h-4 w-4" /> نشر النسخة
                      </Button>
                    </PermissionGate>
                  </div>
                </div>

                {builderErrors.length > 0 && (
                  <div className="rounded-lg border border-destructive/40 bg-destructive/10 p-3 text-sm text-destructive">
                    {builderErrors.map((err) => (
                      <div key={err}>{err}</div>
                    ))}
                  </div>
                )}

                <div className="space-y-2">
                  {draftSlots.map((slot, idx) => (
                    <div
                      key={slot.componentKey}
                      className="flex items-center justify-between rounded-lg border border-border px-3 py-2"
                    >
                      <span className="font-mono text-sm">{slot.componentKey}</span>
                      <div className="flex items-center gap-1">
                        <Button size="sm" variant="secondary" onClick={() => moveSlot(idx, -1)}>
                          <ArrowUp className="h-3.5 w-3.5" />
                        </Button>
                        <Button size="sm" variant="secondary" onClick={() => moveSlot(idx, 1)}>
                          <ArrowDown className="h-3.5 w-3.5" />
                        </Button>
                        <Button size="sm" variant="secondary" onClick={() => removeSlot(idx)}>
                          <Trash2 className="h-3.5 w-3.5" />
                        </Button>
                      </div>
                    </div>
                  ))}
                </div>

                <div>
                  <div className="mb-2 text-xs font-semibold text-muted-foreground">
                    إضافة مكون معتمد (Whitelisted Component)
                  </div>
                  <div className="flex flex-wrap gap-1.5">
                    {ULE_ALLOWED_COMPONENTS.filter(
                      (k) => !draftSlots.some((s) => s.componentKey === k),
                    ).map((key) => (
                      <Button
                        key={key}
                        size="sm"
                        variant="secondary"
                        onClick={() => addComponentSlot(key)}
                      >
                        <Plus className="mr-1 h-3 w-3" /> {key}
                      </Button>
                    ))}
                  </div>
                </div>

                {editingTemplate.versions.length > 1 && (
                  <div className="border-t border-border pt-3">
                    <div className="mb-2 text-xs font-semibold text-muted-foreground">
                      سجل الإصدارات (Version History & Rollback)
                    </div>
                    <div className="space-y-1.5">
                      {editingTemplate.versions.map((v) => (
                        <div
                          key={v.id}
                          className="flex items-center justify-between rounded border border-border px-3 py-1.5 text-xs"
                        >
                          <span>
                            v{v.versionNumber} — {v.status}
                          </span>
                          <PermissionGate permission="listing_templates.rollback">
                            {v.id !== editingTemplate.activeVersionId && (
                              <Button
                                size="sm"
                                variant="secondary"
                                onClick={() =>
                                  rollbackMutation.mutate({
                                    id: editingTemplate.id,
                                    versionId: v.id,
                                  })
                                }
                              >
                                <RotateCcw className="mr-1 h-3 w-3" /> استعادة
                              </Button>
                            )}
                          </PermissionGate>
                        </div>
                      ))}
                    </div>
                  </div>
                )}
              </div>
            )}
          </Card>
        </div>
      )}

      {activeTab === 'attributes' && (
        <Card className="p-4">
          <h2 className="mb-3 text-base font-semibold">الخصائص الديناميكية للقسم</h2>
          {attributesQuery.isLoading && <LoadingState />}
          {attributesQuery.data?.items.length === 0 && (
            <EmptyState title="لا توجد خصائص مخصصة لهذا القسم بعد" />
          )}
          <div className="divide-y divide-border text-sm">
            {attributesQuery.data?.items.map((attr) => (
              <div key={attr.id} className="flex items-center justify-between py-2.5">
                <div>
                  <div className="font-medium">
                    {attr.labelAr} <span className="font-mono text-xs text-muted-foreground">({attr.key})</span>
                  </div>
                  <div className="text-xs text-muted-foreground">
                    النوع: {attr.dataType} • الإصدار: v{attr.version}
                  </div>
                </div>
                <StatusBadge status={attr.isRequired ? 'REQUIRED' : 'OPTIONAL'} />
              </div>
            ))}
          </div>
        </Card>
      )}

      {activeTab === 'policies' && (
        <Card className="p-4 space-y-4">
          <div className="flex items-start gap-2 rounded-lg border border-amber-500/30 bg-amber-500/10 p-3 text-xs">
            <ShieldAlert className="mt-0.5 h-4 w-4 shrink-0 text-amber-400" />
            <div>
              <strong>تنبيه معماري:</strong> تنفيذ الإجراءات ينشئ{' '}
              <code>CommerceTransaction</code> بحالة <code>INITIATED</code> داخل
              Transaction Center الحالي لاستكماله، ولا ينفذ أي دفع مالي مباشر.
            </div>
          </div>

          {policiesQuery.isLoading && <LoadingState />}
          {policiesQuery.data?.length === 0 && (
            <EmptyState title="تستخدم سياسات القسم الافتراضية المعتمدة من Backend" />
          )}
          <div className="divide-y divide-border text-sm">
            {policiesQuery.data?.map((pol) => {
              const allowedWfs = ALLOWED_WORKFLOWS_BY_ACTION[pol.actionType] ?? [];
              const compatible =
                !pol.workflowCode ||
                isWorkflowCompatibleWithAction(pol.actionType, pol.workflowCode);
              return (
                <div key={pol.id} className="flex flex-wrap items-center justify-between gap-2 py-3">
                  <div>
                    <div className="font-medium">{pol.actionType}</div>
                    <div className="text-xs text-muted-foreground">
                      Workflow: {pol.workflowCode ?? allowedWfs[0]} {!compatible && '⚠️ غير متوافق'}
                    </div>
                  </div>
                  <PermissionGate permission="listing_actions.manage">
                    <Button
                      size="sm"
                      variant={pol.isEnabled ? 'primary' : 'secondary'}
                      onClick={() =>
                        togglePolicyMutation.mutate({
                          sectionSlug: pol.sectionSlug,
                          actionType: pol.actionType,
                          isEnabled: !pol.isEnabled,
                          workflowCode: pol.workflowCode ?? allowedWfs[0],
                        })
                      }
                    >
                      {pol.isEnabled ? 'مفعّل' : 'معطّل'}
                    </Button>
                  </PermissionGate>
                </div>
              );
            })}
          </div>
        </Card>
      )}

      {activeTab === 'market_prices' && (
        <Card className="p-4 space-y-4">
          <div className="flex flex-wrap items-center justify-between gap-2">
            <div>
              <h2 className="text-base font-semibold">
                مؤشر أسعار السوق اليوم — مواد البناء والتأسيس
              </h2>
              <p className="text-xs text-muted-foreground">
                تحديث الأسعار هنا يحدّث الشريط المتحرك في التطبيق ويضبط تلقائياً أسعار المنتجات المرتبطة بـ <code>marketPriceKey</code>.
              </p>
            </div>
            <PermissionGate permission="listing_configuration.manage">
              <Button
                variant="primary"
                onClick={() => saveMarketPricesMutation.mutate()}
                disabled={saveMarketPricesMutation.isPending}
              >
                حفظ وتحديث الأسعار
              </Button>
            </PermissionGate>
          </div>

          {syncNotice && (
            <div className="rounded-lg border border-emerald-500/30 bg-emerald-500/10 p-3 text-xs text-emerald-300">
              {syncNotice}
            </div>
          )}

          {marketPricesQuery.isLoading && <LoadingState />}
          <div className="space-y-3">
            {marketPricesDraft.map((item, idx) => (
              <div
                key={item.key}
                className="grid grid-cols-1 gap-2 rounded-lg border border-border p-3 md:grid-cols-4"
              >
                <div>
                  <div className="text-xs text-muted-foreground">الخامة ({item.key})</div>
                  <div className="font-semibold">{item.nameAr}</div>
                </div>
                <div>
                  <label className="text-xs text-muted-foreground">السعر ({item.unitAr})</label>
                  <input
                    type="number"
                    className="mt-1 w-full rounded border border-border bg-background px-2 py-1 text-sm"
                    value={item.price}
                    onChange={(e) => {
                      const next = [...marketPricesDraft];
                      next[idx] = { ...next[idx], price: Number(e.target.value) };
                      setMarketPricesDraft(next);
                    }}
                  />
                </div>
                <div>
                  <label className="text-xs text-muted-foreground">نسبة التغير (%)</label>
                  <input
                    type="number"
                    step="0.1"
                    className="mt-1 w-full rounded border border-border bg-background px-2 py-1 text-sm"
                    value={item.changePercent}
                    onChange={(e) => {
                      const next = [...marketPricesDraft];
                      next[idx] = {
                        ...next[idx],
                        changePercent: Number(e.target.value),
                      };
                      setMarketPricesDraft(next);
                    }}
                  />
                </div>
                <div className="flex items-end text-xs text-muted-foreground">
                  الوحدة: {item.unitAr}
                </div>
              </div>
            ))}
          </div>
        </Card>
      )}
    </div>
  );
}
