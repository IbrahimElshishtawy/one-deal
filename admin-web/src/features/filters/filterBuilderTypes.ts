export interface AdminCategoryNode {
  id: string;
  parentId: string | null;
  slug: string;
  nameAr: string;
  nameEn: string;
  isActive: boolean;
  children?: AdminCategoryNode[];
}

export interface FilterGroupItem {
  id: string;
  categoryId: string;
  key: string;
  labelAr: string;
  labelEn: string;
  descriptionAr?: string | null;
  descriptionEn?: string | null;
  icon?: string | null;
  sortOrder: number;
  isCollapsible: boolean;
  isExpandedByDefault: boolean;
  isActive: boolean;
}

export interface FilterOptionItem {
  id?: string;
  value: string;
  labelAr: string;
  labelEn: string;
  parentOptionValue?: string | null;
  colorHex?: string | null;
  sortOrder?: number;
  isActive?: boolean;
}

export interface FilterConditionItem {
  id?: string;
  dependsOnKey: string;
  operator: 'eq' | 'neq' | 'in' | 'not_in' | 'exists' | 'bool';
  expectedValue: unknown;
  logicGroup?: 'AND' | 'OR';
  action?: 'show' | 'hide' | 'require';
  isActive?: boolean;
}

export interface FilterDefinitionItem {
  id: string;
  categoryId: string;
  groupId: string | null;
  key: string;
  labelAr: string;
  labelEn: string;
  descriptionAr?: string | null;
  descriptionEn?: string | null;
  placeholderAr?: string | null;
  placeholderEn?: string | null;
  unitAr?: string | null;
  unitEn?: string | null;
  controlType: string;
  dataType: string;
  allowedOperators: string[];
  defaultOperator: string;
  minValue?: number | null;
  maxValue?: number | null;
  stepValue?: number | null;
  defaultValue?: unknown;
  validationRules?: Record<string, unknown>;
  uiConfig?: Record<string, unknown>;
  isRequired: boolean;
  isMultiSelect: boolean;
  isSearchable: boolean;
  isVisible: boolean;
  isFilterable: boolean;
  isSortable: boolean;
  isActive: boolean;
  sortOrder: number;
  options: FilterOptionItem[];
  conditions: FilterConditionItem[];
}

export interface FilterVersionItem {
  id: string;
  versionNumber: number;
  status: string;
  changeSummary?: string | null;
  publishedByAdminId?: string | null;
  publishedAt?: string | null;
  createdAt: string;
}

export interface AdminCategoryFiltersResponse {
  category: AdminCategoryNode;
  groups: FilterGroupItem[];
  definitions: FilterDefinitionItem[];
  versions: FilterVersionItem[];
}

export const CONTROL_TYPES = [
  { value: 'text', labelEn: 'Text', labelAr: 'نص' },
  { value: 'number', labelEn: 'Number', labelAr: 'رقم' },
  { value: 'number_range', labelEn: 'Number Range', labelAr: 'نطاق رقمي' },
  { value: 'price_range', labelEn: 'Price Range', labelAr: 'نطاق سعر' },
  { value: 'slider', labelEn: 'Slider', labelAr: 'شريط تمرير' },
  { value: 'boolean', labelEn: 'Boolean Switch', labelAr: 'نعم / لا' },
  { value: 'single_select', labelEn: 'Single Select', labelAr: 'اختيار واحد' },
  { value: 'multi_select', labelEn: 'Multi Select', labelAr: 'اختيار متعدد' },
  { value: 'searchable_select', labelEn: 'Searchable Select', labelAr: 'قائمة قابلة للبحث' },
  { value: 'date_range', labelEn: 'Date Range', labelAr: 'نطاق تاريخ' },
  { value: 'color_selector', labelEn: 'Color Selector', labelAr: 'اختيار اللون' },
  { value: 'size_selector', labelEn: 'Size Selector', labelAr: 'اختيار المقاس' },
  { value: 'location_selector', labelEn: 'Location Selector', labelAr: 'اختيار الموقع' },
  { value: 'tags', labelEn: 'Tags', labelAr: 'وسوم' },
  { value: 'dependent_select', labelEn: 'Dependent Select', labelAr: 'اختيار معتمد على فلتر آخر' },
] as const;

export const DATA_TYPES = [
  'string',
  'number',
  'boolean',
  'date',
  'array',
  'object',
] as const;

export const ALL_OPERATORS = [
  'eq',
  'neq',
  'gt',
  'lt',
  'gte',
  'lte',
  'between',
  'in',
  'not_in',
  'contains',
  'bool',
  'exists',
] as const;

/**
 * Pure client-side conditional visibility evaluator (mirrors Flutter & Backend).
 */
export function evaluateFilterVisibility(
  def: FilterDefinitionItem,
  values: Record<string, unknown>,
): boolean {
  const activeConds = (def.conditions || []).filter((c) => c.isActive !== false);
  if (activeConds.length === 0) return true;

  const evalSingle = (c: FilterConditionItem): boolean => {
    const actual = values[c.dependsOnKey];
    const expected = c.expectedValue;
    switch (c.operator) {
      case 'exists':
        return actual !== undefined && actual !== null && actual !== '';
      case 'bool':
        return Boolean(actual) === Boolean(expected);
      case 'eq':
        return String(actual ?? '') === String(expected ?? '');
      case 'neq':
        return actual === undefined || actual === null || actual === ''
          ? true
          : String(actual) !== String(expected ?? '');
      case 'in': {
        const list = Array.isArray(expected) ? expected.map(String) : [String(expected)];
        if (Array.isArray(actual)) return actual.some((v) => list.includes(String(v)));
        return actual !== undefined && actual !== null && list.includes(String(actual));
      }
      case 'not_in': {
        const list = Array.isArray(expected) ? expected.map(String) : [String(expected)];
        if (actual === undefined || actual === null || actual === '') return true;
        if (Array.isArray(actual)) return !actual.some((v) => list.includes(String(v)));
        return !list.includes(String(actual));
      }
      default:
        return true;
    }
  };

  let visible = true;
  for (const cond of activeConds) {
    const matched = evalSingle(cond);
    if (cond.action === 'hide') {
      if (matched) visible = false;
    } else if (cond.action === 'show' || !cond.action) {
      if (!matched) visible = false;
    }
  }
  return visible;
}
