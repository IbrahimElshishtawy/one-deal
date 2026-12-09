import { useEffect, useMemo, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  ArrowDown,
  ArrowUp,
  CheckCircle2,
  Eye,
  FolderPlus,
  GripVertical,
  History,
  Pencil,
  Plus,
  RotateCcw,
  Sliders,
  Trash2,
  UploadCloud,
} from 'lucide-react';
import { apiClient } from '../../core/api/client';
import { useI18n } from '../../core/i18n/I18nContext';
import { PermissionGate } from '../../core/auth/PermissionGate';
import {
  Button,
  Card,
  ConfirmDialog,
  EmptyState,
  ErrorState,
  Input,
  LoadingState,
  Modal,
  Select,
  StatusBadge,
} from '../../components/ui';
import { useToast } from '../../components/ToastContext';
import {
  ALL_OPERATORS,
  AdminCategoryFiltersResponse,
  AdminCategoryNode,
  CONTROL_TYPES,
  DATA_TYPES,
  FilterConditionItem,
  FilterDefinitionItem,
  FilterOptionItem,
  evaluateFilterVisibility,
} from './filterBuilderTypes';

function flattenCategories(nodes: AdminCategoryNode[], depth = 0): Array<AdminCategoryNode & { depth: number }> {
  const out: Array<AdminCategoryNode & { depth: number }> = [];
  for (const n of nodes) {
    out.push({ ...n, depth });
    if (n.children && n.children.length > 0) {
      out.push(...flattenCategories(n.children, depth + 1));
    }
  }
  return out;
}

interface FilterFormState {
  id?: string;
  key: string;
  groupId: string;
  labelAr: string;
  labelEn: string;
  descriptionAr: string;
  descriptionEn: string;
  unitAr: string;
  unitEn: string;
  controlType: string;
  dataType: string;
  allowedOperators: string[];
  defaultOperator: string;
  minValue: string;
  maxValue: string;
  stepValue: string;
  isRequired: boolean;
  isMultiSelect: boolean;
  isSearchable: boolean;
  isVisible: boolean;
  isSortable: boolean;
  isActive: boolean;
  options: FilterOptionItem[];
  conditions: FilterConditionItem[];
}

const EMPTY_FORM: FilterFormState = {
  key: '',
  groupId: '',
  labelAr: '',
  labelEn: '',
  descriptionAr: '',
  descriptionEn: '',
  unitAr: '',
  unitEn: '',
  controlType: 'single_select',
  dataType: 'string',
  allowedOperators: ['eq', 'in'],
  defaultOperator: 'eq',
  minValue: '',
  maxValue: '',
  stepValue: '',
  isRequired: false,
  isMultiSelect: false,
  isSearchable: false,
  isVisible: true,
  isSortable: false,
  isActive: true,
  options: [],
  conditions: [],
};

export function FilterBuilderPage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';
  const queryClient = useQueryClient();
  const { notify } = useToast();
  const [searchParams, setSearchParams] = useSearchParams();

  const [selectedMainId, setSelectedMainId] = useState<string>('');
  const [selectedCategoryId, setSelectedCategoryId] = useState<string>(
    searchParams.get('categoryId') || '',
  );
  const [activeTab, setActiveTab] = useState<'builder' | 'preview' | 'versions'>('builder');
  const [draggedId, setDraggedId] = useState<string | null>(null);

  // Modals
  const [filterModalOpen, setFilterModalOpen] = useState(false);
  const [filterForm, setFilterForm] = useState<FilterFormState>(EMPTY_FORM);
  const [groupModalOpen, setGroupModalOpen] = useState(false);
  const [groupForm, setGroupForm] = useState({ key: '', labelAr: '', labelEn: '' });
  const [publishModalOpen, setPublishModalOpen] = useState(false);
  const [changeSummary, setChangeSummary] = useState('');
  const [deleteTarget, setDeleteTarget] = useState<FilterDefinitionItem | null>(null);
  const [rollbackVersion, setRollbackVersion] = useState<number | null>(null);

  // Preview interactive state
  const [previewValues, setPreviewValues] = useState<Record<string, unknown>>({});

  const categoriesQuery = useQuery({
    queryKey: ['admin-categories'],
    queryFn: ({ signal }) =>
      apiClient.get<AdminCategoryNode[]>('/admin/categories', undefined, { signal }),
  });

  const rootCategories = useMemo(
    () => (categoriesQuery.data || []).filter((c) => c.isActive),
    [categoriesQuery.data],
  );

  const flatCategories = useMemo(
    () => flattenCategories(rootCategories),
    [rootCategories],
  );

  useEffect(() => {
    if (!selectedCategoryId && rootCategories.length > 0) {
      setSelectedMainId(rootCategories[0].id);
      setSelectedCategoryId(rootCategories[0].id);
    } else if (selectedCategoryId && rootCategories.length > 0 && !selectedMainId) {
      const matchRoot = rootCategories.find(
        (r) =>
          r.id === selectedCategoryId ||
          flattenCategories(r.children || []).some((ch) => ch.id === selectedCategoryId),
      );
      if (matchRoot) setSelectedMainId(matchRoot.id);
    }
  }, [rootCategories, selectedCategoryId, selectedMainId]);

  const subcategoriesForMain = useMemo(() => {
    const main = rootCategories.find((r) => r.id === selectedMainId);
    return main ? flattenCategories(main.children || []) : [];
  }, [rootCategories, selectedMainId]);

  const filtersQuery = useQuery({
    queryKey: ['admin-category-filters', selectedCategoryId],
    enabled: Boolean(selectedCategoryId),
    queryFn: ({ signal }) =>
      apiClient.get<AdminCategoryFiltersResponse>(
        `/admin/filters/categories/${selectedCategoryId}`,
        undefined,
        { signal },
      ),
  });

  const refreshCategoryFilters = () => {
    queryClient.invalidateQueries({
      queryKey: ['admin-category-filters', selectedCategoryId],
    });
  };

  const createGroupMutation = useMutation({
    mutationFn: () =>
      apiClient.post(`/admin/filters/categories/${selectedCategoryId}/groups`, groupForm),
    onSuccess: () => {
      notify(isAr ? 'تم إنشاء مجموعة الفلاتر' : 'Filter group created', 'success');
      setGroupModalOpen(false);
      setGroupForm({ key: '', labelAr: '', labelEn: '' });
      refreshCategoryFilters();
    },
    onError: (err: any) => notify(err?.message || 'Failed to create group', 'error'),
  });

  const saveFilterMutation = useMutation({
    mutationFn: () => {
      const payload = {
        key: filterForm.key.trim(),
        groupId: filterForm.groupId || null,
        labelAr: filterForm.labelAr.trim(),
        labelEn: filterForm.labelEn.trim(),
        descriptionAr: filterForm.descriptionAr.trim() || undefined,
        descriptionEn: filterForm.descriptionEn.trim() || undefined,
        unitAr: filterForm.unitAr.trim() || undefined,
        unitEn: filterForm.unitEn.trim() || undefined,
        controlType: filterForm.controlType,
        dataType: filterForm.dataType,
        allowedOperators: filterForm.allowedOperators.length > 0 ? filterForm.allowedOperators : ['eq'],
        defaultOperator: filterForm.defaultOperator || 'eq',
        minValue: filterForm.minValue !== '' ? Number(filterForm.minValue) : null,
        maxValue: filterForm.maxValue !== '' ? Number(filterForm.maxValue) : null,
        stepValue: filterForm.stepValue !== '' ? Number(filterForm.stepValue) : null,
        isRequired: filterForm.isRequired,
        isMultiSelect: filterForm.isMultiSelect,
        isSearchable: filterForm.isSearchable,
        isVisible: filterForm.isVisible,
        isSortable: filterForm.isSortable,
        isActive: filterForm.isActive,
        options: filterForm.options
          .filter((o) => o.value.trim() && (o.labelAr.trim() || o.labelEn.trim()))
          .map((o, idx) => ({
            value: o.value.trim(),
            labelAr: o.labelAr.trim() || o.labelEn.trim(),
            labelEn: o.labelEn.trim() || o.labelAr.trim(),
            parentOptionValue: o.parentOptionValue?.trim() || null,
            colorHex: o.colorHex?.trim() || null,
            sortOrder: idx + 1,
          })),
        conditions: filterForm.conditions
          .filter((c) => c.dependsOnKey.trim())
          .map((c) => ({
            dependsOnKey: c.dependsOnKey.trim(),
            operator: c.operator,
            expectedValue: c.expectedValue,
            logicGroup: c.logicGroup || 'AND',
            action: c.action || 'show',
          })),
      };

      if (filterForm.id) {
        return apiClient.patch(`/admin/filters/definitions/${filterForm.id}`, payload);
      }
      return apiClient.post(
        `/admin/filters/categories/${selectedCategoryId}/definitions`,
        payload,
      );
    },
    onSuccess: () => {
      notify(
        filterForm.id
          ? isAr ? 'تم تحديث الفلتر' : 'Filter updated'
          : isAr ? 'تم إنشاء الفلتر' : 'Filter created',
        'success',
      );
      setFilterModalOpen(false);
      refreshCategoryFilters();
    },
    onError: (err: any) => notify(err?.message || 'Failed to save filter', 'error'),
  });

  const deleteFilterMutation = useMutation({
    mutationFn: (id: string) => apiClient.delete(`/admin/filters/definitions/${id}`),
    onSuccess: () => {
      notify(isAr ? 'تم حذف الفلتر' : 'Filter deleted', 'success');
      setDeleteTarget(null);
      refreshCategoryFilters();
    },
    onError: (err: any) => notify(err?.message || 'Failed to delete filter', 'error'),
  });

  const reorderMutation = useMutation({
    mutationFn: (items: Array<{ id: string; sortOrder: number }>) =>
      apiClient.patch(`/admin/filters/categories/${selectedCategoryId}/reorder`, { items }),
    onSuccess: () => {
      notify(isAr ? 'تم تحديث الترتيب' : 'Order updated', 'success');
      refreshCategoryFilters();
    },
    onError: (err: any) => notify(err?.message || 'Reorder failed', 'error'),
  });

  const publishMutation = useMutation({
    mutationFn: () =>
      apiClient.post(`/admin/filters/categories/${selectedCategoryId}/publish`, {
        changeSummary: changeSummary.trim() || undefined,
      }),
    onSuccess: () => {
      notify(
        isAr ? 'تم نشر إعدادات الفلاتر وتحديث التطبيق' : 'Filter configuration published',
        'success',
      );
      setPublishModalOpen(false);
      setChangeSummary('');
      refreshCategoryFilters();
    },
    onError: (err: any) => notify(err?.message || 'Publish failed', 'error'),
  });

  const rollbackMutation = useMutation({
    mutationFn: (versionNumber: number) =>
      apiClient.post(
        `/admin/filters/categories/${selectedCategoryId}/rollback/${versionNumber}`,
      ),
    onSuccess: () => {
      notify(isAr ? 'تم الاسترجاع إلى النسخة السابقة' : 'Rolled back successfully', 'success');
      setRollbackVersion(null);
      refreshCategoryFilters();
    },
    onError: (err: any) => notify(err?.message || 'Rollback failed', 'error'),
  });

  const openCreateModal = () => {
    setFilterForm({
      ...EMPTY_FORM,
      groupId: filtersQuery.data?.groups[0]?.id || '',
    });
    setFilterModalOpen(true);
  };

  const openEditModal = (def: FilterDefinitionItem) => {
    setFilterForm({
      id: def.id,
      key: def.key,
      groupId: def.groupId || '',
      labelAr: def.labelAr,
      labelEn: def.labelEn,
      descriptionAr: def.descriptionAr || '',
      descriptionEn: def.descriptionEn || '',
      unitAr: def.unitAr || '',
      unitEn: def.unitEn || '',
      controlType: def.controlType,
      dataType: def.dataType,
      allowedOperators: def.allowedOperators || ['eq'],
      defaultOperator: def.defaultOperator || 'eq',
      minValue: def.minValue !== null && def.minValue !== undefined ? String(def.minValue) : '',
      maxValue: def.maxValue !== null && def.maxValue !== undefined ? String(def.maxValue) : '',
      stepValue: def.stepValue !== null && def.stepValue !== undefined ? String(def.stepValue) : '',
      isRequired: def.isRequired,
      isMultiSelect: def.isMultiSelect,
      isSearchable: def.isSearchable,
      isVisible: def.isVisible,
      isSortable: def.isSortable,
      isActive: def.isActive,
      options: def.options || [],
      conditions: def.conditions || [],
    });
    setFilterModalOpen(true);
  };

  const handleReorder = (list: FilterDefinitionItem[], fromIdx: number, toIdx: number) => {
    if (toIdx < 0 || toIdx >= list.length || fromIdx === toIdx) return;
    const copy = [...list];
    const [moved] = copy.splice(fromIdx, 1);
    copy.splice(toIdx, 0, moved);
    reorderMutation.mutate(
      copy.map((item, idx) => ({ id: item.id, sortOrder: idx + 1 })),
    );
  };

  const definitions = filtersQuery.data?.definitions || [];
  const groups = filtersQuery.data?.groups || [];
  const versions = filtersQuery.data?.versions || [];

  const handleSelectCategory = (id: string) => {
    setSelectedCategoryId(id);
    setPreviewValues({});
    setSearchParams({ categoryId: id });
  };

  return (
    <div className="space-y-5">
      {/* Header */}
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h1 className="text-2xl font-bold tracking-tight flex items-center gap-2">
            <Sliders className="h-6 w-6 text-primary" />
            {isAr ? 'منشئ فلاتر الأقسام المتقدم' : 'Advanced Category Filter Builder'}
          </h1>
          <p className="text-sm text-muted-foreground mt-1">
            {isAr
              ? 'إدارة الفلاتر الديناميكية، الشروط التفاعلية، الترتيب، المعاينة، والنشر الفوري لتطبيق الموبايل'
              : 'Configure category-specific filters, conditional rules, ordering, live preview, and versioned publishing'}
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <PermissionGate permission="categories.update">
            <Button
              variant="outline"
              size="sm"
              onClick={() => setGroupModalOpen(true)}
              disabled={!selectedCategoryId}
            >
              <FolderPlus className="h-4 w-4 me-1.5" />
              {isAr ? 'مجموعة جديدة' : 'New Group'}
            </Button>
            <Button
              variant="secondary"
              size="sm"
              onClick={openCreateModal}
              disabled={!selectedCategoryId}
            >
              <Plus className="h-4 w-4 me-1.5" />
              {isAr ? 'إضافة فلتر' : 'Add Filter'}
            </Button>
            <Button
              variant="primary"
              size="sm"
              onClick={() => setPublishModalOpen(true)}
              disabled={!selectedCategoryId}
            >
              <UploadCloud className="h-4 w-4 me-1.5" />
              {isAr ? 'نشر الإعدادات' : 'Publish Config'}
            </Button>
          </PermissionGate>
        </div>
      </div>

      {/* Category & Subcategory Selector */}
      <Card className="p-4">
        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
          <div>
            <label className="block text-xs font-medium text-muted-foreground mb-1">
              {isAr ? 'القسم الرئيسي' : 'Main Category'}
            </label>
            <Select
              value={selectedMainId}
              onChange={(e) => {
                const nextMain = e.target.value;
                setSelectedMainId(nextMain);
                handleSelectCategory(nextMain);
              }}
            >
              {rootCategories.map((cat) => (
                <option key={cat.id} value={cat.id}>
                  {isAr ? `${cat.nameAr} (${cat.slug})` : `${cat.nameEn} (${cat.slug})`}
                </option>
              ))}
            </Select>
          </div>
          <div>
            <label className="block text-xs font-medium text-muted-foreground mb-1">
              {isAr ? 'القسم الفرعي (اختياري)' : 'Subcategory (Optional)'}
            </label>
            <Select
              value={selectedCategoryId === selectedMainId ? '' : selectedCategoryId}
              onChange={(e) => {
                const nextSub = e.target.value;
                handleSelectCategory(nextSub || selectedMainId);
              }}
            >
              <option value="">
                {isAr ? '— إعدادات القسم الرئيسي —' : '— Main Category Root —'}
              </option>
              {subcategoriesForMain.map((sub) => (
                <option key={sub.id} value={sub.id}>
                  {'— '.repeat(sub.depth)}
                  {isAr ? `${sub.nameAr} (${sub.slug})` : `${sub.nameEn} (${sub.slug})`}
                </option>
              ))}
            </Select>
          </div>
        </div>
      </Card>

      {/* Tabs */}
      <div className="inline-flex rounded-lg border bg-card p-1 gap-1">
        <button
          type="button"
          onClick={() => setActiveTab('builder')}
          className={`px-3 py-1.5 text-sm font-medium rounded-md transition ${
            activeTab === 'builder'
              ? 'bg-primary text-primary-foreground'
              : 'text-muted-foreground hover:text-foreground'
          }`}
        >
          <Sliders className="h-4 w-4 inline me-1.5" />
          {isAr ? `الفلاتر (${definitions.length})` : `Filters (${definitions.length})`}
        </button>
        <button
          type="button"
          onClick={() => setActiveTab('preview')}
          className={`px-3 py-1.5 text-sm font-medium rounded-md transition ${
            activeTab === 'preview'
              ? 'bg-primary text-primary-foreground'
              : 'text-muted-foreground hover:text-foreground'
          }`}
        >
          <Eye className="h-4 w-4 inline me-1.5" />
          {isAr ? 'معاينة تفاعلية' : 'Live Preview'}
        </button>
        <button
          type="button"
          onClick={() => setActiveTab('versions')}
          className={`px-3 py-1.5 text-sm font-medium rounded-md transition ${
            activeTab === 'versions'
              ? 'bg-primary text-primary-foreground'
              : 'text-muted-foreground hover:text-foreground'
          }`}
        >
          <History className="h-4 w-4 inline me-1.5" />
          {isAr ? `الإصدارات (${versions.length})` : `Versions (${versions.length})`}
        </button>
      </div>

      {/* Main Content */}
      {categoriesQuery.isLoading || filtersQuery.isLoading ? (
        <LoadingState />
      ) : filtersQuery.isError ? (
        <ErrorState
          message={isAr ? 'تعذر تحميل إعدادات الفلاتر' : 'Failed to load filter configuration'}
          onRetry={refreshCategoryFilters}
        />
      ) : activeTab === 'builder' ? (
        <div className="space-y-4">
          {/* Groups Summary */}
          {groups.length > 0 && (
            <div className="flex flex-wrap gap-2">
              {groups.map((g) => (
                <span
                  key={g.id}
                  className="inline-flex items-center gap-1.5 rounded-full border bg-card px-3 py-1 text-xs font-medium"
                >
                  {isAr ? g.labelAr : g.labelEn}
                  <span className="text-muted-foreground">({g.key})</span>
                </span>
              ))}
            </div>
          )}

          {definitions.length === 0 ? (
            <EmptyState
              title={isAr ? 'لا توجد فلاتر مخصصة لهذا القسم' : 'No custom filters configured'}
              description={
                isAr
                  ? 'أضف فلاتر جديدة مخصصة لهذا القسم ثم اضغط نشر لتفعيلها في تطبيق الموبايل.'
                  : 'Add category-specific filters and click Publish to make them live in the mobile app.'
              }
            />
          ) : (
            <Card className="divide-y">
              {definitions.map((def, index) => {
                const grp = groups.find((g) => g.id === def.groupId);
                return (
                  <div
                    key={def.id}
                    draggable
                    onDragStart={() => setDraggedId(def.id)}
                    onDragOver={(e) => e.preventDefault()}
                    onDrop={() => {
                      if (!draggedId || draggedId === def.id) return;
                      const fromIdx = definitions.findIndex((d) => d.id === draggedId);
                      handleReorder(definitions, fromIdx, index);
                      setDraggedId(null);
                    }}
                    className="flex flex-wrap items-center justify-between gap-3 p-4 hover:bg-muted/30 transition"
                  >
                    <div className="flex items-start gap-3">
                      <GripVertical className="h-5 w-5 text-muted-foreground cursor-grab mt-0.5 shrink-0" />
                      <div>
                        <div className="flex flex-wrap items-center gap-2">
                          <span className="font-semibold text-sm">
                            {isAr ? def.labelAr : def.labelEn}
                          </span>
                          <code className="text-xs bg-muted px-1.5 py-0.5 rounded">
                            {def.key}
                          </code>
                          <StatusBadge status={def.controlType} />
                          {grp && (
                            <span className="text-xs text-muted-foreground border rounded px-1.5 py-0.5">
                              {isAr ? grp.labelAr : grp.labelEn}
                            </span>
                          )}
                          {def.conditions.length > 0 && (
                            <span className="text-xs bg-amber-100 text-amber-800 dark:bg-amber-900/40 dark:text-amber-200 px-2 py-0.5 rounded-full">
                              {isAr
                                ? `${def.conditions.length} شرط ظهور`
                                : `${def.conditions.length} condition(s)`}
                            </span>
                          )}
                        </div>
                        <div className="flex flex-wrap items-center gap-2 mt-1 text-xs text-muted-foreground">
                          <span>{isAr ? 'النوع:' : 'Data:'} {def.dataType}</span>
                          <span>•</span>
                          <span>
                            {isAr ? 'المعاملات:' : 'Operators:'} {(def.allowedOperators || []).join(', ')}
                          </span>
                          {def.options.length > 0 && (
                            <>
                              <span>•</span>
                              <span>
                                {def.options.length} {isAr ? 'خيار' : 'options'}
                              </span>
                            </>
                          )}
                        </div>
                      </div>
                    </div>

                    <div className="flex items-center gap-1">
                      <PermissionGate permission="categories.update">
                        <Button
                          variant="ghost"
                          size="sm"
                          disabled={index === 0}
                          onClick={() => handleReorder(definitions, index, index - 1)}
                          aria-label="Move up"
                        >
                          <ArrowUp className="h-4 w-4" />
                        </Button>
                        <Button
                          variant="ghost"
                          size="sm"
                          disabled={index === definitions.length - 1}
                          onClick={() => handleReorder(definitions, index, index + 1)}
                          aria-label="Move down"
                        >
                          <ArrowDown className="h-4 w-4" />
                        </Button>
                        <Button
                          variant="ghost"
                          size="sm"
                          onClick={() => openEditModal(def)}
                          aria-label="Edit filter"
                        >
                          <Pencil className="h-4 w-4" />
                        </Button>
                      </PermissionGate>
                      <PermissionGate permission="categories.delete">
                        <Button
                          variant="ghost"
                          size="sm"
                          onClick={() => setDeleteTarget(def)}
                          aria-label="Delete filter"
                        >
                          <Trash2 className="h-4 w-4 text-destructive" />
                        </Button>
                      </PermissionGate>
                    </div>
                  </div>
                );
              })}
            </Card>
          )}
        </div>
      ) : activeTab === 'preview' ? (
        <Card className="p-5 max-w-2xl space-y-4">
          <div className="flex items-center justify-between">
            <div>
              <h2 className="font-semibold text-base">
                {isAr ? 'معاينة شاشة الفلاتر التفاعلية' : 'Interactive Mobile Filter Preview'}
              </h2>
              <p className="text-xs text-muted-foreground">
                {isAr
                  ? 'جرّب تغيير القيم لاختبار شروط الإظهار والإخفاء التلقائي'
                  : 'Toggle values below to verify conditional visibility rules live'}
              </p>
            </div>
            <Button variant="outline" size="sm" onClick={() => setPreviewValues({})}>
              {isAr ? 'إعادة ضبط' : 'Reset'}
            </Button>
          </div>

          <div className="space-y-4 divide-y">
            {definitions
              .filter((d) => d.isActive && d.isVisible)
              .filter((d) => evaluateFilterVisibility(d, previewValues))
              .map((def) => {
                const parentKey = (def.uiConfig as any)?.dependsOnKey as string | undefined;
                const parentVal = parentKey ? String(previewValues[parentKey] || '') : '';
                const visibleOptions = parentKey && parentVal
                  ? def.options.filter(
                      (o) => !o.parentOptionValue || o.parentOptionValue === parentVal,
                    )
                  : def.options;

                return (
                  <div key={def.id} className="pt-3 first:pt-0 space-y-1.5">
                    <label className="text-sm font-medium block">
                      {isAr ? def.labelAr : def.labelEn}
                      {def.unitAr || def.unitEn ? (
                        <span className="text-xs text-muted-foreground ms-1">
                          ({isAr ? def.unitAr : def.unitEn})
                        </span>
                      ) : null}
                    </label>
                    {def.controlType === 'boolean' ? (
                      <label className="inline-flex items-center gap-2 text-sm">
                        <input
                          type="checkbox"
                          checked={Boolean(previewValues[def.key])}
                          onChange={(e) =>
                            setPreviewValues((prev) => ({
                              ...prev,
                              [def.key]: e.target.checked,
                            }))
                          }
                        />
                        {isAr ? 'نعم' : 'Yes'}
                      </label>
                    ) : def.controlType === 'number_range' || def.controlType === 'price_range' ? (
                      <div className="grid grid-cols-2 gap-2">
                        <Input
                          type="number"
                          placeholder={isAr ? 'من' : 'Min'}
                          value={String((previewValues[def.key] as any)?.min ?? '')}
                          onChange={(e) =>
                            setPreviewValues((prev) => ({
                              ...prev,
                              [def.key]: {
                                ...(prev[def.key] as any),
                                min: e.target.value,
                              },
                            }))
                          }
                        />
                        <Input
                          type="number"
                          placeholder={isAr ? 'إلى' : 'Max'}
                          value={String((previewValues[def.key] as any)?.max ?? '')}
                          onChange={(e) =>
                            setPreviewValues((prev) => ({
                              ...prev,
                              [def.key]: {
                                ...(prev[def.key] as any),
                                max: e.target.value,
                              },
                            }))
                          }
                        />
                      </div>
                    ) : visibleOptions.length > 0 ? (
                      <Select
                        value={String(previewValues[def.key] ?? '')}
                        onChange={(e) =>
                          setPreviewValues((prev) => ({
                            ...prev,
                            [def.key]: e.target.value || undefined,
                          }))
                        }
                      >
                        <option value="">{isAr ? 'الكل' : 'Any'}</option>
                        {visibleOptions.map((opt) => (
                          <option key={opt.value} value={opt.value}>
                            {isAr ? opt.labelAr : opt.labelEn}
                          </option>
                        ))}
                      </Select>
                    ) : (
                      <Input
                        value={String(previewValues[def.key] ?? '')}
                        onChange={(e) =>
                          setPreviewValues((prev) => ({
                            ...prev,
                            [def.key]: e.target.value,
                          }))
                        }
                      />
                    )}
                  </div>
                );
              })}
          </div>
        </Card>
      ) : (
        <Card className="divide-y">
          {versions.length === 0 ? (
            <EmptyState
              title={isAr ? 'لا توجد إصدارات منشورة بعد' : 'No published versions yet'}
              description={
                isAr
                  ? 'اضغط على زر "نشر الإعدادات" لحفظ أول نسخة منشورة.'
                  : 'Click Publish Config to snapshot and publish v1.'
              }
            />
          ) : (
            versions.map((v) => (
              <div
                key={v.id}
                className="flex flex-wrap items-center justify-between gap-3 p-4"
              >
                <div>
                  <div className="flex items-center gap-2">
                    <span className="font-semibold">v{v.versionNumber}</span>
                    <StatusBadge status={v.status} />
                    {v.status === 'published' && (
                      <CheckCircle2 className="h-4 w-4 text-emerald-600" />
                    )}
                  </div>
                  <p className="text-xs text-muted-foreground mt-1">
                    {v.changeSummary || (isAr ? 'بدون ملاحظات' : 'No summary')} •{' '}
                    {new Date(v.publishedAt || v.createdAt).toLocaleString()}
                  </p>
                </div>
                {v.status !== 'published' && (
                  <PermissionGate permission="categories.update">
                    <Button
                      variant="outline"
                      size="sm"
                      onClick={() => setRollbackVersion(v.versionNumber)}
                    >
                      <RotateCcw className="h-4 w-4 me-1.5" />
                      {isAr ? 'استرجاع' : 'Roll back'}
                    </Button>
                  </PermissionGate>
                )}
              </div>
            ))
          )}
        </Card>
      )}

      {/* Create/Edit Filter Modal */}
      <Modal
        open={filterModalOpen}
        onClose={() => setFilterModalOpen(false)}
        title={
          filterForm.id
            ? isAr ? 'تعديل فلتر' : 'Edit Filter'
            : isAr ? 'إنشاء فلتر جديد' : 'Create Filter Definition'
        }
        maxWidth="max-w-3xl"
      >
        <div className="space-y-4 max-h-[75vh] overflow-y-auto pe-1">
          <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
            <div>
              <label className="block text-xs font-medium mb-1">
                {isAr ? 'المعرف الثابت (snake_case)' : 'Stable Key (snake_case)'}
              </label>
              <Input
                value={filterForm.key}
                disabled={Boolean(filterForm.id)}
                placeholder="e.g. area_sqm"
                onChange={(e) => setFilterForm({ ...filterForm, key: e.target.value })}
              />
            </div>
            <div>
              <label className="block text-xs font-medium mb-1">
                {isAr ? 'المجموعة' : 'Filter Group'}
              </label>
              <Select
                value={filterForm.groupId}
                onChange={(e) => setFilterForm({ ...filterForm, groupId: e.target.value })}
              >
                <option value="">{isAr ? 'بدون مجموعة' : 'No Group'}</option>
                {groups.map((g) => (
                  <option key={g.id} value={g.id}>
                    {isAr ? g.labelAr : g.labelEn}
                  </option>
                ))}
              </Select>
            </div>
            <div>
              <label className="block text-xs font-medium mb-1">
                {isAr ? 'الاسم بالعربية' : 'Arabic Label'}
              </label>
              <Input
                value={filterForm.labelAr}
                onChange={(e) => setFilterForm({ ...filterForm, labelAr: e.target.value })}
              />
            </div>
            <div>
              <label className="block text-xs font-medium mb-1">
                {isAr ? 'الاسم بالإنجليزية' : 'English Label'}
              </label>
              <Input
                value={filterForm.labelEn}
                onChange={(e) => setFilterForm({ ...filterForm, labelEn: e.target.value })}
              />
            </div>
            <div>
              <label className="block text-xs font-medium mb-1">
                {isAr ? 'نوع عنصر التحكم' : 'Control Type'}
              </label>
              <Select
                value={filterForm.controlType}
                onChange={(e) => setFilterForm({ ...filterForm, controlType: e.target.value })}
              >
                {CONTROL_TYPES.map((ct) => (
                  <option key={ct.value} value={ct.value}>
                    {isAr ? `${ct.labelAr} (${ct.value})` : `${ct.labelEn} (${ct.value})`}
                  </option>
                ))}
              </Select>
            </div>
            <div>
              <label className="block text-xs font-medium mb-1">
                {isAr ? 'نوع البيانات' : 'Data Type'}
              </label>
              <Select
                value={filterForm.dataType}
                onChange={(e) => setFilterForm({ ...filterForm, dataType: e.target.value })}
              >
                {DATA_TYPES.map((dt) => (
                  <option key={dt} value={dt}>
                    {dt}
                  </option>
                ))}
              </Select>
            </div>
          </div>

          {/* Min / Max / Step */}
          <div className="grid grid-cols-3 gap-3">
            <div>
              <label className="block text-xs font-medium mb-1">{isAr ? 'الحد الأدنى' : 'Min'}</label>
              <Input
                type="number"
                value={filterForm.minValue}
                onChange={(e) => setFilterForm({ ...filterForm, minValue: e.target.value })}
              />
            </div>
            <div>
              <label className="block text-xs font-medium mb-1">{isAr ? 'الحد الأقصى' : 'Max'}</label>
              <Input
                type="number"
                value={filterForm.maxValue}
                onChange={(e) => setFilterForm({ ...filterForm, maxValue: e.target.value })}
              />
            </div>
            <div>
              <label className="block text-xs font-medium mb-1">{isAr ? 'الخطوة' : 'Step'}</label>
              <Input
                type="number"
                value={filterForm.stepValue}
                onChange={(e) => setFilterForm({ ...filterForm, stepValue: e.target.value })}
              />
            </div>
          </div>

          {/* Operators */}
          <div>
            <label className="block text-xs font-medium mb-1.5">
              {isAr ? 'المعاملات المسموحة' : 'Allowed Operators'}
            </label>
            <div className="flex flex-wrap gap-2">
              {ALL_OPERATORS.map((op) => {
                const checked = filterForm.allowedOperators.includes(op);
                return (
                  <label
                    key={op}
                    className={`inline-flex items-center gap-1.5 text-xs px-2.5 py-1 rounded-full border cursor-pointer ${
                      checked ? 'bg-primary text-primary-foreground border-primary' : 'bg-card'
                    }`}
                  >
                    <input
                      type="checkbox"
                      className="hidden"
                      checked={checked}
                      onChange={() => {
                        const next = checked
                          ? filterForm.allowedOperators.filter((x) => x !== op)
                          : [...filterForm.allowedOperators, op];
                        setFilterForm({
                          ...filterForm,
                          allowedOperators: next,
                          defaultOperator: next[0] || 'eq',
                        });
                      }}
                    />
                    {op}
                  </label>
                );
              })}
            </div>
          </div>

          {/* Behavior Flags */}
          <div className="flex flex-wrap gap-4 text-xs">
            {(
              [
                ['isRequired', isAr ? 'مطلوب' : 'Required'],
                ['isMultiSelect', isAr ? 'اختيار متعدد' : 'Multi-select'],
                ['isSearchable', isAr ? 'بحث داخل الخيارات' : 'Searchable options'],
                ['isVisible', isAr ? 'ظاهر' : 'Visible'],
                ['isActive', isAr ? 'مفعّل' : 'Active'],
                ['isSortable', isAr ? 'قابل للترتيب' : 'Sortable'],
              ] as const
            ).map(([field, label]) => (
              <label key={field} className="inline-flex items-center gap-1.5">
                <input
                  type="checkbox"
                  checked={Boolean((filterForm as any)[field])}
                  onChange={(e) =>
                    setFilterForm({ ...filterForm, [field]: e.target.checked })
                  }
                />
                {label}
              </label>
            ))}
          </div>

          {/* Options Editor */}
          <div className="space-y-2 border-t pt-3">
            <div className="flex items-center justify-between">
              <span className="text-xs font-semibold">
                {isAr ? 'الخيارات المتاحة' : 'Available Options'}
              </span>
              <Button
                variant="outline"
                size="sm"
                onClick={() =>
                  setFilterForm({
                    ...filterForm,
                    options: [
                      ...filterForm.options,
                      { value: '', labelAr: '', labelEn: '', parentOptionValue: '', colorHex: '' },
                    ],
                  })
                }
              >
                <Plus className="h-3.5 w-3.5 me-1" />
                {isAr ? 'إضافة خيار' : 'Add Option'}
              </Button>
            </div>
            {filterForm.options.map((opt, idx) => (
              <div key={idx} className="grid grid-cols-12 gap-2 items-center">
                <Input
                  className="col-span-3"
                  placeholder="value"
                  value={opt.value}
                  onChange={(e) => {
                    const next = [...filterForm.options];
                    next[idx] = { ...opt, value: e.target.value };
                    setFilterForm({ ...filterForm, options: next });
                  }}
                />
                <Input
                  className="col-span-3"
                  placeholder={isAr ? 'الاسم عربي' : 'Arabic'}
                  value={opt.labelAr}
                  onChange={(e) => {
                    const next = [...filterForm.options];
                    next[idx] = { ...opt, labelAr: e.target.value };
                    setFilterForm({ ...filterForm, options: next });
                  }}
                />
                <Input
                  className="col-span-3"
                  placeholder={isAr ? 'الاسم إنجليزي' : 'English'}
                  value={opt.labelEn}
                  onChange={(e) => {
                    const next = [...filterForm.options];
                    next[idx] = { ...opt, labelEn: e.target.value };
                    setFilterForm({ ...filterForm, options: next });
                  }}
                />
                <Input
                  className="col-span-2"
                  placeholder="parent / #hex"
                  value={opt.parentOptionValue || opt.colorHex || ''}
                  onChange={(e) => {
                    const next = [...filterForm.options];
                    const v = e.target.value;
                    next[idx] = v.startsWith('#')
                      ? { ...opt, colorHex: v, parentOptionValue: '' }
                      : { ...opt, parentOptionValue: v, colorHex: '' };
                    setFilterForm({ ...filterForm, options: next });
                  }}
                />
                <Button
                  variant="ghost"
                  size="sm"
                  className="col-span-1"
                  onClick={() =>
                    setFilterForm({
                      ...filterForm,
                      options: filterForm.options.filter((_, i) => i !== idx),
                    })
                  }
                >
                  <Trash2 className="h-3.5 w-3.5 text-destructive" />
                </Button>
              </div>
            ))}
          </div>

          {/* Conditional Visibility Editor */}
          <div className="space-y-2 border-t pt-3">
            <div className="flex items-center justify-between">
              <span className="text-xs font-semibold">
                {isAr ? 'شروط الظهور التفاعلي' : 'Conditional Visibility Rules'}
              </span>
              <Button
                variant="outline"
                size="sm"
                onClick={() =>
                  setFilterForm({
                    ...filterForm,
                    conditions: [
                      ...filterForm.conditions,
                      {
                        dependsOnKey: '',
                        operator: 'eq',
                        expectedValue: '',
                        action: 'show',
                        logicGroup: 'AND',
                      },
                    ],
                  })
                }
              >
                <Plus className="h-3.5 w-3.5 me-1" />
                {isAr ? 'إضافة شرط' : 'Add Condition'}
              </Button>
            </div>
            {filterForm.conditions.map((cond, idx) => (
              <div key={idx} className="grid grid-cols-12 gap-2 items-center">
                <Input
                  className="col-span-4"
                  placeholder="dependsOnKey (e.g. property_type)"
                  value={cond.dependsOnKey}
                  onChange={(e) => {
                    const next = [...filterForm.conditions];
                    next[idx] = { ...cond, dependsOnKey: e.target.value };
                    setFilterForm({ ...filterForm, conditions: next });
                  }}
                />
                <Select
                  className="col-span-2"
                  value={cond.operator}
                  onChange={(e) => {
                    const next = [...filterForm.conditions];
                    next[idx] = { ...cond, operator: e.target.value as any };
                    setFilterForm({ ...filterForm, conditions: next });
                  }}
                >
                  <option value="eq">eq</option>
                  <option value="neq">neq</option>
                  <option value="in">in</option>
                  <option value="not_in">not_in</option>
                  <option value="bool">bool</option>
                  <option value="exists">exists</option>
                </Select>
                <Input
                  className="col-span-3"
                  placeholder="expected value"
                  value={
                    Array.isArray(cond.expectedValue)
                      ? cond.expectedValue.join(',')
                      : String(cond.expectedValue ?? '')
                  }
                  onChange={(e) => {
                    const next = [...filterForm.conditions];
                    const raw = e.target.value;
                    const parsed =
                      cond.operator === 'in' || cond.operator === 'not_in'
                        ? raw.split(',').map((s) => s.trim()).filter(Boolean)
                        : cond.operator === 'bool'
                          ? raw === 'true'
                          : raw;
                    next[idx] = { ...cond, expectedValue: parsed };
                    setFilterForm({ ...filterForm, conditions: next });
                  }}
                />
                <Select
                  className="col-span-2"
                  value={cond.action || 'show'}
                  onChange={(e) => {
                    const next = [...filterForm.conditions];
                    next[idx] = { ...cond, action: e.target.value as any };
                    setFilterForm({ ...filterForm, conditions: next });
                  }}
                >
                  <option value="show">show</option>
                  <option value="hide">hide</option>
                  <option value="require">require</option>
                </Select>
                <Button
                  variant="ghost"
                  size="sm"
                  className="col-span-1"
                  onClick={() =>
                    setFilterForm({
                      ...filterForm,
                      conditions: filterForm.conditions.filter((_, i) => i !== idx),
                    })
                  }
                >
                  <Trash2 className="h-3.5 w-3.5 text-destructive" />
                </Button>
              </div>
            ))}
          </div>

          <div className="flex justify-end gap-2 pt-3 border-t">
            <Button variant="outline" onClick={() => setFilterModalOpen(false)}>
              {isAr ? 'إلغاء' : 'Cancel'}
            </Button>
            <Button
              variant="primary"
              disabled={saveFilterMutation.isPending || !filterForm.key || !filterForm.labelAr}
              onClick={() => saveFilterMutation.mutate()}
            >
              {isAr ? 'حفظ الفلتر' : 'Save Filter'}
            </Button>
          </div>
        </div>
      </Modal>

      {/* New Group Modal */}
      <Modal
        open={groupModalOpen}
        onClose={() => setGroupModalOpen(false)}
        title={isAr ? 'إنشاء مجموعة فلاتر' : 'Create Filter Group'}
      >
        <div className="space-y-3">
          <Input
            placeholder="group_key (e.g. amenities)"
            value={groupForm.key}
            onChange={(e) => setGroupForm({ ...groupForm, key: e.target.value })}
          />
          <Input
            placeholder={isAr ? 'الاسم بالعربية' : 'Arabic Label'}
            value={groupForm.labelAr}
            onChange={(e) => setGroupForm({ ...groupForm, labelAr: e.target.value })}
          />
          <Input
            placeholder={isAr ? 'الاسم بالإنجليزية' : 'English Label'}
            value={groupForm.labelEn}
            onChange={(e) => setGroupForm({ ...groupForm, labelEn: e.target.value })}
          />
          <div className="flex justify-end gap-2 pt-2">
            <Button variant="outline" onClick={() => setGroupModalOpen(false)}>
              {isAr ? 'إلغاء' : 'Cancel'}
            </Button>
            <Button
              variant="primary"
              disabled={createGroupMutation.isPending || !groupForm.key || !groupForm.labelAr}
              onClick={() => createGroupMutation.mutate()}
            >
              {isAr ? 'إنشاء' : 'Create'}
            </Button>
          </div>
        </div>
      </Modal>

      {/* Publish Modal */}
      <Modal
        open={publishModalOpen}
        onClose={() => setPublishModalOpen(false)}
        title={isAr ? 'نشر إعدادات الفلاتر' : 'Publish Filter Configuration'}
      >
        <div className="space-y-3">
          <p className="text-sm text-muted-foreground">
            {isAr
              ? 'سيتم حفظ نسخة جديدة من الفلاتر وتحديث ذاكرة التخزين المؤقت لتظهر فوراً في تطبيق الموبايل.'
              : 'A new immutable version snapshot will be published and mobile caches invalidated immediately.'}
          </p>
          <Input
            placeholder={isAr ? 'ملخص التغييرات (اختياري)' : 'Change summary (optional)'}
            value={changeSummary}
            onChange={(e) => setChangeSummary(e.target.value)}
          />
          <div className="flex justify-end gap-2 pt-2">
            <Button variant="outline" onClick={() => setPublishModalOpen(false)}>
              {isAr ? 'إلغاء' : 'Cancel'}
            </Button>
            <Button
              variant="primary"
              disabled={publishMutation.isPending}
              onClick={() => publishMutation.mutate()}
            >
              {isAr ? 'نشر الآن' : 'Publish Now'}
            </Button>
          </div>
        </div>
      </Modal>

      {/* Delete Confirmation */}
      <ConfirmDialog
        open={Boolean(deleteTarget)}
        onClose={() => setDeleteTarget(null)}
        onConfirm={() => deleteTarget && deleteFilterMutation.mutate(deleteTarget.id)}
        title={isAr ? 'حذف الفلتر' : 'Delete Filter'}
        description={
          isAr
            ? `هل أنت متأكد من حذف الفلتر "${deleteTarget?.labelAr}"؟`
            : `Are you sure you want to delete "${deleteTarget?.labelEn}"?`
        }
        destructive
        loading={deleteFilterMutation.isPending}
      />

      {/* Rollback Confirmation */}
      <ConfirmDialog
        open={rollbackVersion !== null}
        onClose={() => setRollbackVersion(null)}
        onConfirm={() => rollbackVersion !== null && rollbackMutation.mutate(rollbackVersion)}
        title={isAr ? 'استرجاع إصدار سابق' : 'Roll Back Version'}
        description={
          isAr
            ? `سيتم تفعيل الإصدار v${rollbackVersion} كإصدار منشور جديد.`
            : `Version v${rollbackVersion} will be restored and published immediately.`
        }
        loading={rollbackMutation.isPending}
      />
    </div>
  );
}
