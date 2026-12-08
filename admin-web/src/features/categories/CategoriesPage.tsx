import React, { useMemo, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  Archive,
  ArrowDown,
  ArrowUp,
  Edit,
  Globe,
  Home,
  Plus,
  Search,
  Sliders,
  Star,
} from 'lucide-react';
import { apiClient } from '../../core/api/client';
import { useI18n } from '../../core/i18n/I18nContext';
import { PermissionGate } from '../../core/auth/PermissionGate';
import {
  Button,
  Card,
  ConfirmDialog,
  ErrorState,
  Input,
  LoadingState,
  Modal,
  Select,
  StatusBadge,
  Textarea,
} from '../../components/ui';

interface CategoryField {
  id: string;
  fieldKey: string;
  labelAr: string;
  labelEn: string;
  fieldType: string;
  isRequired: boolean;
  isFilterable: boolean;
  sortOrder: number;
  isActive: boolean;
}

interface CategoryItem {
  id: string;
  parentId: string | null;
  nameAr: string;
  nameEn: string;
  descriptionAr?: string | null;
  descriptionEn?: string | null;
  slug: string;
  iconUrl?: string | null;
  imageUrl?: string | null;
  bannerUrl?: string | null;
  sortOrder: number;
  isActive: boolean;
  isFeatured?: boolean;
  showOnHome?: boolean;
  homeProductsLimit?: number;
  countryCodes?: string[];
  archivedAt?: string | null;
  _count?: { listings: number; fields: number };
  fields?: CategoryField[];
  children?: CategoryItem[];
}

function flattenTree(
  nodes: CategoryItem[],
  depth = 0,
): Array<{ item: CategoryItem; depth: number }> {
  const out: Array<{ item: CategoryItem; depth: number }> = [];
  for (const node of nodes) {
    out.push({ item: node, depth });
    if (node.children && node.children.length > 0) {
      out.push(...flattenTree(node.children, depth + 1));
    }
  }
  return out;
}

export function CategoriesPage() {
  const { locale } = useI18n();
  const isAr = locale === 'ar';
  const qc = useQueryClient();

  const [search, setSearch] = useState('');
  const [filterMode, setFilterMode] = useState<
    'all' | 'active' | 'featured' | 'home'
  >('all');
  const [createOpen, setCreateOpen] = useState(false);
  const [editingCat, setEditingCat] = useState<CategoryItem | null>(null);
  const [fieldsCat, setFieldsCat] = useState<CategoryItem | null>(null);
  const [archiveTarget, setArchiveTarget] = useState<CategoryItem | null>(null);

  const [formState, setFormState] = useState({
    slug: '',
    nameAr: '',
    nameEn: '',
    descriptionAr: '',
    descriptionEn: '',
    parentId: '',
    imageUrl: '',
    bannerUrl: '',
    iconUrl: '',
    sortOrder: 0,
    isActive: true,
    isFeatured: false,
    showOnHome: false,
    homeProductsLimit: 6,
    countryCodesText: 'EG, SA, AE',
  });

  const [fieldForm, setFieldForm] = useState({
    fieldKey: '',
    labelAr: '',
    labelEn: '',
    fieldType: 'select',
    isRequired: false,
    isFilterable: true,
    optionsText: '',
    sortOrder: 0,
  });

  const query = useQuery({
    queryKey: ['admin-categories'],
    queryFn: ({ signal }) =>
      apiClient.get<CategoryItem[]>('/admin/categories', undefined, { signal }),
  });

  const flatAll = useMemo(() => flattenTree(query.data ?? []), [query.data]);

  const filteredFlat = useMemo(() => {
    const q = search.trim().toLowerCase();
    return flatAll.filter(({ item }) => {
      if (filterMode === 'active' && !item.isActive) return false;
      if (filterMode === 'featured' && !item.isFeatured) return false;
      if (filterMode === 'home' && !item.showOnHome) return false;
      if (!q) return true;
      return (
        item.nameAr.toLowerCase().includes(q) ||
        item.nameEn.toLowerCase().includes(q) ||
        item.slug.toLowerCase().includes(q)
      );
    });
  }, [flatAll, search, filterMode]);

  const openCreateModal = (parentId = '') => {
    setEditingCat(null);
    setFormState({
      slug: '',
      nameAr: '',
      nameEn: '',
      descriptionAr: '',
      descriptionEn: '',
      parentId,
      imageUrl: '',
      bannerUrl: '',
      iconUrl: '',
      sortOrder: 0,
      isActive: true,
      isFeatured: false,
      showOnHome: false,
      homeProductsLimit: 6,
      countryCodesText: 'EG, SA, AE',
    });
    setCreateOpen(true);
  };

  const openEditModal = (cat: CategoryItem) => {
    setEditingCat(cat);
    setFormState({
      slug: cat.slug,
      nameAr: cat.nameAr,
      nameEn: cat.nameEn,
      descriptionAr: cat.descriptionAr ?? '',
      descriptionEn: cat.descriptionEn ?? '',
      parentId: cat.parentId ?? '',
      imageUrl: cat.imageUrl ?? '',
      bannerUrl: cat.bannerUrl ?? '',
      iconUrl: cat.iconUrl ?? '',
      sortOrder: cat.sortOrder,
      isActive: cat.isActive,
      isFeatured: Boolean(cat.isFeatured),
      showOnHome: Boolean(cat.showOnHome),
      homeProductsLimit: cat.homeProductsLimit ?? 6,
      countryCodesText: (cat.countryCodes ?? ['EG']).join(', '),
    });
    setCreateOpen(true);
  };

  const saveCategoryMutation = useMutation({
    mutationFn: () => {
      const countryCodes = formState.countryCodesText
        .split(',')
        .map((c) => c.trim().toUpperCase())
        .filter(Boolean);

      const payload = {
        slug: formState.slug.trim(),
        nameAr: formState.nameAr.trim(),
        nameEn: formState.nameEn.trim(),
        descriptionAr: formState.descriptionAr.trim() || undefined,
        descriptionEn: formState.descriptionEn.trim() || undefined,
        parentId: formState.parentId || undefined,
        imageUrl: formState.imageUrl.trim() || undefined,
        bannerUrl: formState.bannerUrl.trim() || undefined,
        iconUrl: formState.iconUrl.trim() || undefined,
        sortOrder: Number(formState.sortOrder) || 0,
        isActive: formState.isActive,
        isFeatured: formState.isFeatured,
        showOnHome: formState.showOnHome,
        homeProductsLimit: Math.max(1, Number(formState.homeProductsLimit) || 6),
        countryCodes: countryCodes.length > 0 ? countryCodes : ['EG'],
      };

      if (editingCat) {
        return apiClient.patch(`/admin/categories/${editingCat.id}`, payload);
      }
      return apiClient.post('/admin/categories', payload);
    },
    onSuccess: () => {
      setCreateOpen(false);
      setEditingCat(null);
      void qc.invalidateQueries({ queryKey: ['admin-categories'] });
    },
  });

  const quickToggleMutation = useMutation({
    mutationFn: ({
      id,
      patch,
    }: {
      id: string;
      patch: Record<string, unknown>;
    }) => apiClient.patch(`/admin/categories/${id}`, patch),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ['admin-categories'] });
    },
  });

  const reorderMutation = useMutation({
    mutationFn: (items: Array<{ id: string; sortOrder: number }>) =>
      apiClient.patch('/admin/categories/reorder', { items }),
    onSuccess: () => {
      void qc.invalidateQueries({ queryKey: ['admin-categories'] });
    },
  });

  const archiveMutation = useMutation({
    mutationFn: (id: string) => apiClient.delete(`/admin/categories/${id}`),
    onSuccess: () => {
      setArchiveTarget(null);
      void qc.invalidateQueries({ queryKey: ['admin-categories'] });
    },
  });

  const upsertFieldMutation = useMutation({
    mutationFn: () => {
      const options = fieldForm.optionsText
        .split(',')
        .map((o) => o.trim())
        .filter(Boolean);
      return apiClient.post(`/admin/categories/${fieldsCat!.id}/fields`, {
        fieldKey: fieldForm.fieldKey.trim(),
        labelAr: fieldForm.labelAr.trim(),
        labelEn: fieldForm.labelEn.trim(),
        fieldType: fieldForm.fieldType,
        isRequired: fieldForm.isRequired,
        isFilterable: fieldForm.isFilterable,
        sortOrder: Number(fieldForm.sortOrder) || 0,
        ...(options.length > 0 ? { validationRules: { options } } : {}),
      });
    },
    onSuccess: () => {
      setFieldForm({
        fieldKey: '',
        labelAr: '',
        labelEn: '',
        fieldType: 'select',
        isRequired: false,
        isFilterable: true,
        optionsText: '',
        sortOrder: 0,
      });
      void qc.invalidateQueries({ queryKey: ['admin-categories'] });
    },
  });

  const moveOrder = (item: CategoryItem, delta: number) => {
    const nextOrder = Math.max(0, (item.sortOrder ?? 0) + delta);
    reorderMutation.mutate([{ id: item.id, sortOrder: nextOrder }]);
  };

  if (query.isLoading) return <LoadingState />;
  if (query.isError) {
    return (
      <ErrorState
        message={(query.error as Error)?.message || 'Failed to load categories'}
        onRetry={() => query.refetch()}
      />
    );
  }

  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <div>
          <h2 className="text-2xl font-bold">
            {isAr ? 'إدارة الأقسام والتصنيفات العالمية' : 'Global Categories & Taxonomy'}
          </h2>
          <p className="text-sm text-muted-foreground">
            {isAr
              ? 'إدارة الشجرة الهرمية، الأقسام الفرعية، الظهور بالرئيسية، الفلاتر، والانتشار الجغرافي'
              : 'Manage multi-level hierarchy, home showcase sections, dynamic filters, and country availability'}
          </p>
        </div>
        <PermissionGate permission="categories.create">
          <Button onClick={() => openCreateModal('')}>
            <Plus className="h-4 w-4" />
            {isAr ? 'إضافة قسم جديد' : 'Add Category'}
          </Button>
        </PermissionGate>
      </div>

      {/* Search & Filter Toolbar */}
      <Card className="p-3">
        <div className="flex flex-wrap items-center gap-3">
          <div className="relative min-w-[220px] flex-1">
            <Search className="pointer-events-none absolute start-3 top-2.5 h-4 w-4 text-muted-foreground" />
            <Input
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder={
                isAr ? 'ابحث بالاسم أو المعرف (slug)...' : 'Search by name or slug...'
              }
              className="ps-9"
            />
          </div>
          <Select
            value={filterMode}
            onChange={(e) => setFilterMode(e.target.value as any)}
          >
            <option value="all">{isAr ? 'جميع الأقسام' : 'All Categories'}</option>
            <option value="active">{isAr ? 'النشطة فقط' : 'Active Only'}</option>
            <option value="featured">{isAr ? 'المميزة (Featured)' : 'Featured'}</option>
            <option value="home">{isAr ? 'الظاهرة بالرئيسية' : 'Shown on Home'}</option>
          </Select>
        </div>
      </Card>

      {/* Multi-level Recursive List */}
      <Card className="divide-y overflow-hidden">
        {filteredFlat.map(({ item, depth }) => (
          <div
            key={item.id}
            className="flex flex-wrap items-center justify-between gap-3 px-4 py-3 hover:bg-muted/30"
            style={{ paddingInlineStart: `${16 + depth * 24}px` }}
          >
            <div className="min-w-0 flex-1">
              <div className="flex flex-wrap items-center gap-2">
                <span className="font-semibold">
                  {isAr ? item.nameAr : item.nameEn}
                </span>
                <span className="text-xs text-muted-foreground">
                  ({isAr ? item.nameEn : item.nameAr})
                </span>
                <code className="rounded bg-muted px-1.5 py-0.5 text-[11px]">
                  {item.slug}
                </code>
                <StatusBadge status={item.isActive ? 'active' : 'inactive'} />
                {item.isFeatured && (
                  <span className="inline-flex items-center gap-1 rounded-full bg-amber-100 px-2 py-0.5 text-[11px] font-medium text-amber-800">
                    <Star className="h-3 w-3" />
                    {isAr ? 'مميز' : 'Featured'}
                  </span>
                )}
                {item.showOnHome && (
                  <span className="inline-flex items-center gap-1 rounded-full bg-blue-100 px-2 py-0.5 text-[11px] font-medium text-blue-800">
                    <Home className="h-3 w-3" />
                    {isAr
                      ? `الرئيسية (${item.homeProductsLimit ?? 6})`
                      : `Home (${item.homeProductsLimit ?? 6})`}
                  </span>
                )}
              </div>
              <div className="mt-1 flex flex-wrap items-center gap-3 text-xs text-muted-foreground">
                <span>
                  {isAr ? 'الترتيب:' : 'Order:'} {item.sortOrder}
                </span>
                <span>
                  {isAr ? 'المنتجات:' : 'Listings:'} {item._count?.listings ?? 0}
                </span>
                <span>
                  {isAr ? 'الفلاتر:' : 'Fields:'} {item._count?.fields ?? 0}
                </span>
                <span className="inline-flex items-center gap-1">
                  <Globe className="h-3 w-3" />
                  {(item.countryCodes ?? ['EG']).join(', ')}
                </span>
              </div>
            </div>

            <div className="flex flex-wrap items-center gap-1">
              <PermissionGate permission="categories.update">
                <Button
                  size="sm"
                  variant="ghost"
                  title={isAr ? 'تحريك لأعلى' : 'Move Up'}
                  onClick={() => moveOrder(item, -1)}
                >
                  <ArrowUp className="h-3.5 w-3.5" />
                </Button>
                <Button
                  size="sm"
                  variant="ghost"
                  title={isAr ? 'تحريك لأسفل' : 'Move Down'}
                  onClick={() => moveOrder(item, 1)}
                >
                  <ArrowDown className="h-3.5 w-3.5" />
                </Button>
                <Button
                  size="sm"
                  variant="ghost"
                  title={isAr ? 'تبديل الظهور بالرئيسية' : 'Toggle Home Visibility'}
                  onClick={() =>
                    quickToggleMutation.mutate({
                      id: item.id,
                      patch: { showOnHome: !item.showOnHome },
                    })
                  }
                >
                  <Home
                    className={`h-4 w-4 ${
                      item.showOnHome ? 'text-blue-600' : 'text-muted-foreground'
                    }`}
                  />
                </Button>
                <Button
                  size="sm"
                  variant="ghost"
                  title={isAr ? 'تبديل التمييز' : 'Toggle Featured'}
                  onClick={() =>
                    quickToggleMutation.mutate({
                      id: item.id,
                      patch: { isFeatured: !item.isFeatured },
                    })
                  }
                >
                  <Star
                    className={`h-4 w-4 ${
                      item.isFeatured ? 'text-amber-500' : 'text-muted-foreground'
                    }`}
                  />
                </Button>
                <Button
                  size="sm"
                  variant="ghost"
                  title={isAr ? 'إدارة الفلاتر والخصائص' : 'Manage Fields'}
                  onClick={() => setFieldsCat(item)}
                >
                  <Sliders className="h-4 w-4" />
                </Button>
                <Button
                  size="sm"
                  variant="ghost"
                  title={isAr ? 'تعديل القسم' : 'Edit Category'}
                  onClick={() => openEditModal(item)}
                >
                  <Edit className="h-4 w-4" />
                </Button>
              </PermissionGate>
              <PermissionGate permission="categories.create">
                <Button
                  size="sm"
                  variant="outline"
                  onClick={() => openCreateModal(item.id)}
                >
                  <Plus className="h-3.5 w-3.5" />
                  {isAr ? 'فرعي' : 'Sub'}
                </Button>
              </PermissionGate>
              <PermissionGate permission="categories.delete">
                <Button
                  size="sm"
                  variant="ghost"
                  className="text-destructive"
                  title={isAr ? 'حذف / أرشفة' : 'Archive / Delete'}
                  onClick={() => setArchiveTarget(item)}
                >
                  <Archive className="h-4 w-4" />
                </Button>
              </PermissionGate>
            </div>
          </div>
        ))}
      </Card>

      {/* Create / Edit Category Modal */}
      <Modal
        open={createOpen}
        onClose={() => setCreateOpen(false)}
        title={
          editingCat
            ? isAr
              ? 'تعديل القسم'
              : 'Edit Category'
            : isAr
              ? 'إنشاء قسم جديد'
              : 'Create Category'
        }
        maxWidth="max-w-2xl"
      >
        <div className="grid grid-cols-1 gap-3 sm:grid-cols-2">
          <div>
            <label className="text-xs font-medium">Slug</label>
            <Input
              value={formState.slug}
              onChange={(e) => setFormState((s) => ({ ...s, slug: e.target.value }))}
              placeholder="e.g. smart-lighting"
            />
          </div>
          <div>
            <label className="text-xs font-medium">
              {isAr ? 'القسم الأب' : 'Parent Category'}
            </label>
            <Select
              value={formState.parentId}
              onChange={(e) =>
                setFormState((s) => ({ ...s, parentId: e.target.value }))
              }
            >
              <option value="">{isAr ? 'قسم رئيسي (Root)' : 'Root Category'}</option>
              {flatAll
                .filter(({ item }) => item.id !== editingCat?.id)
                .map(({ item, depth }) => (
                  <option key={item.id} value={item.id}>
                    {'— '.repeat(depth)}
                    {isAr ? item.nameAr : item.nameEn}
                  </option>
                ))}
            </Select>
          </div>
          <div>
            <label className="text-xs font-medium">
              {isAr ? 'الاسم بالعربية' : 'Arabic Name'}
            </label>
            <Input
              value={formState.nameAr}
              onChange={(e) =>
                setFormState((s) => ({ ...s, nameAr: e.target.value }))
              }
            />
          </div>
          <div>
            <label className="text-xs font-medium">
              {isAr ? 'الاسم بالإنجليزية' : 'English Name'}
            </label>
            <Input
              value={formState.nameEn}
              onChange={(e) =>
                setFormState((s) => ({ ...s, nameEn: e.target.value }))
              }
            />
          </div>
          <div>
            <label className="text-xs font-medium">
              {isAr ? 'الوصف بالعربية' : 'Arabic Description'}
            </label>
            <Textarea
              value={formState.descriptionAr}
              onChange={(e) =>
                setFormState((s) => ({ ...s, descriptionAr: e.target.value }))
              }
              rows={2}
            />
          </div>
          <div>
            <label className="text-xs font-medium">
              {isAr ? 'الوصف بالإنجليزية' : 'English Description'}
            </label>
            <Textarea
              value={formState.descriptionEn}
              onChange={(e) =>
                setFormState((s) => ({ ...s, descriptionEn: e.target.value }))
              }
              rows={2}
            />
          </div>
          <div>
            <label className="text-xs font-medium">
              {isAr ? 'رابط صورة القسم' : 'Category Image URL'}
            </label>
            <Input
              value={formState.imageUrl}
              onChange={(e) =>
                setFormState((s) => ({ ...s, imageUrl: e.target.value }))
              }
              placeholder="https://..."
            />
          </div>
          <div>
            <label className="text-xs font-medium">
              {isAr ? 'رابط البنر (Banner URL)' : 'Banner Image URL'}
            </label>
            <Input
              value={formState.bannerUrl}
              onChange={(e) =>
                setFormState((s) => ({ ...s, bannerUrl: e.target.value }))
              }
              placeholder="https://..."
            />
          </div>
          <div>
            <label className="text-xs font-medium">
              {isAr ? 'ترتيب العرض' : 'Display Order'}
            </label>
            <Input
              type="number"
              value={formState.sortOrder}
              onChange={(e) =>
                setFormState((s) => ({ ...s, sortOrder: Number(e.target.value) }))
              }
            />
          </div>
          <div>
            <label className="text-xs font-medium">
              {isAr ? 'عدد المنتجات بالرئيسية' : 'Home Products Limit'}
            </label>
            <Input
              type="number"
              min={1}
              max={24}
              value={formState.homeProductsLimit}
              onChange={(e) =>
                setFormState((s) => ({
                  ...s,
                  homeProductsLimit: Number(e.target.value),
                }))
              }
            />
          </div>
          <div className="sm:col-span-2">
            <label className="text-xs font-medium">
              {isAr ? 'الدول المتاح بها (مفصولة بفاصلة)' : 'Country Codes (comma-separated)'}
            </label>
            <Input
              value={formState.countryCodesText}
              onChange={(e) =>
                setFormState((s) => ({ ...s, countryCodesText: e.target.value }))
              }
              placeholder="EG, SA, AE, KW"
            />
          </div>
          <div className="flex flex-wrap gap-4 sm:col-span-2">
            <label className="flex items-center gap-2 text-sm">
              <input
                type="checkbox"
                checked={formState.isActive}
                onChange={(e) =>
                  setFormState((s) => ({ ...s, isActive: e.target.checked }))
                }
              />
              {isAr ? 'نشط' : 'Active'}
            </label>
            <label className="flex items-center gap-2 text-sm">
              <input
                type="checkbox"
                checked={formState.isFeatured}
                onChange={(e) =>
                  setFormState((s) => ({ ...s, isFeatured: e.target.checked }))
                }
              />
              {isAr ? 'قسم مميز (Featured)' : 'Featured'}
            </label>
            <label className="flex items-center gap-2 text-sm">
              <input
                type="checkbox"
                checked={formState.showOnHome}
                onChange={(e) =>
                  setFormState((s) => ({ ...s, showOnHome: e.target.checked }))
                }
              />
              {isAr ? 'إظهار في الصفحة الرئيسية' : 'Show on Home Screen'}
            </label>
          </div>
        </div>
        <div className="mt-4 flex justify-end gap-2">
          <Button variant="outline" onClick={() => setCreateOpen(false)}>
            {isAr ? 'إلغاء' : 'Cancel'}
          </Button>
          <Button
            onClick={() => saveCategoryMutation.mutate()}
            disabled={saveCategoryMutation.isPending}
          >
            {isAr ? 'حفظ' : 'Save'}
          </Button>
        </div>
      </Modal>

      {/* Dynamic Fields Modal */}
      <Modal
        open={Boolean(fieldsCat)}
        onClose={() => setFieldsCat(null)}
        title={
          fieldsCat
            ? `${isAr ? 'فلاتر وخصائص:' : 'Dynamic Fields:'} ${
                isAr ? fieldsCat.nameAr : fieldsCat.nameEn
              }`
            : ''
        }
        maxWidth="max-w-2xl"
      >
        <div className="space-y-4">
          <div className="grid grid-cols-1 gap-2 sm:grid-cols-2">
            <Input
              placeholder="fieldKey (e.g. brand)"
              value={fieldForm.fieldKey}
              onChange={(e) =>
                setFieldForm((f) => ({ ...f, fieldKey: e.target.value }))
              }
            />
            <Select
              value={fieldForm.fieldType}
              onChange={(e) =>
                setFieldForm((f) => ({ ...f, fieldType: e.target.value }))
              }
            >
              <option value="select">select</option>
              <option value="text">text</option>
              <option value="number">number</option>
              <option value="boolean">boolean</option>
              <option value="multi_select">multi_select</option>
            </Select>
            <Input
              placeholder={isAr ? 'الاسم بالعربية' : 'Arabic Label'}
              value={fieldForm.labelAr}
              onChange={(e) =>
                setFieldForm((f) => ({ ...f, labelAr: e.target.value }))
              }
            />
            <Input
              placeholder={isAr ? 'الاسم بالإنجليزية' : 'English Label'}
              value={fieldForm.labelEn}
              onChange={(e) =>
                setFieldForm((f) => ({ ...f, labelEn: e.target.value }))
              }
            />
            <div className="sm:col-span-2">
              <Input
                placeholder={
                  isAr
                    ? 'خيارات القائمة (مفصولة بفاصلة)'
                    : 'Select options (comma-separated)'
                }
                value={fieldForm.optionsText}
                onChange={(e) =>
                  setFieldForm((f) => ({ ...f, optionsText: e.target.value }))
                }
              />
            </div>
          </div>
          <Button
            size="sm"
            onClick={() => upsertFieldMutation.mutate()}
            disabled={upsertFieldMutation.isPending}
          >
            {isAr ? 'إضافة / تحديث الفلتر' : 'Save Field'}
          </Button>

          <div className="divide-y rounded-lg border">
            {(fieldsCat?.fields ?? []).map((f) => (
              <div
                key={f.id}
                className="flex items-center justify-between px-3 py-2 text-xs"
              >
                <div>
                  <span className="font-semibold">{f.labelAr}</span> ({f.labelEn}) •{' '}
                  <code>{f.fieldKey}</code> • {f.fieldType}
                </div>
                <StatusBadge status={f.isActive ? 'active' : 'inactive'} />
              </div>
            ))}
          </div>
        </div>
      </Modal>

      <ConfirmDialog
        open={Boolean(archiveTarget)}
        onClose={() => setArchiveTarget(null)}
        title={isAr ? 'حذف أو أرشفة القسم' : 'Archive / Delete Category'}
        description={
          isAr
            ? `هل تريد حذف/إيقاف القسم "${archiveTarget?.nameAr}"؟ إذا كان يحتوي على منتجات سيتم إيقافه بأمان.`
            : `Delete or safely deactivate "${archiveTarget?.nameEn}"?`
        }
        destructive
        loading={archiveMutation.isPending}
        onConfirm={() => {
          if (archiveTarget) archiveMutation.mutate(archiveTarget.id);
        }}
      />
    </div>
  );
}
