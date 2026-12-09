import { PrismaClient, Prisma } from '@prisma/client';

const prisma = new PrismaClient();

interface SeedOption {
  value: string;
  labelAr: string;
  labelEn: string;
  parentOptionValue?: string;
  colorHex?: string;
}

interface SeedCondition {
  dependsOnKey: string;
  operator: 'eq' | 'neq' | 'in' | 'not_in' | 'exists' | 'bool';
  expectedValue: unknown;
  logicGroup?: 'AND' | 'OR';
  action?: 'show' | 'hide' | 'require';
}

interface SeedFilterDef {
  key: string;
  groupKey: string;
  labelAr: string;
  labelEn: string;
  descriptionAr?: string;
  descriptionEn?: string;
  unitAr?: string;
  unitEn?: string;
  controlType: string;
  dataType: 'string' | 'number' | 'boolean' | 'date' | 'array' | 'object';
  allowedOperators: string[];
  defaultOperator: string;
  minValue?: number;
  maxValue?: number;
  stepValue?: number;
  isRequired?: boolean;
  isMultiSelect?: boolean;
  isSearchable?: boolean;
  isSortable?: boolean;
  uiConfig?: Record<string, unknown>;
  options?: SeedOption[];
  conditions?: SeedCondition[];
}

interface SeedGroup {
  key: string;
  labelAr: string;
  labelEn: string;
  icon?: string;
  sortOrder: number;
  isExpandedByDefault?: boolean;
}

interface CategoryFilterSeed {
  slug: string;
  groups: SeedGroup[];
  definitions: SeedFilterDef[];
}

const COLOR_OPTIONS: SeedOption[] = [
  { value: 'white', labelAr: 'أبيض', labelEn: 'White', colorHex: '#FFFFFF' },
  { value: 'black', labelAr: 'أسود', labelEn: 'Black', colorHex: '#111827' },
  { value: 'silver', labelAr: 'فضي', labelEn: 'Silver', colorHex: '#9CA3AF' },
  { value: 'gray', labelAr: 'رمادي', labelEn: 'Gray', colorHex: '#6B7280' },
  { value: 'blue', labelAr: 'أزرق', labelEn: 'Blue', colorHex: '#2563EB' },
  { value: 'red', labelAr: 'أحمر', labelEn: 'Red', colorHex: '#DC2626' },
  { value: 'green', labelAr: 'أخضر', labelEn: 'Green', colorHex: '#16A34A' },
  { value: 'beige', labelAr: 'بيج', labelEn: 'Beige', colorHex: '#D6C7B2' },
  { value: 'brown', labelAr: 'بني', labelEn: 'Brown', colorHex: '#78350F' },
  { value: 'gold', labelAr: 'ذهبي', labelEn: 'Gold', colorHex: '#D97706' },
];

const CAR_BRAND_OPTIONS: SeedOption[] = [
  { value: 'toyota', labelAr: 'تويوتا', labelEn: 'Toyota' },
  { value: 'hyundai', labelAr: 'هيونداي', labelEn: 'Hyundai' },
  { value: 'kia', labelAr: 'كيا', labelEn: 'Kia' },
  { value: 'mercedes', labelAr: 'مرسيدس', labelEn: 'Mercedes-Benz' },
  { value: 'bmw', labelAr: 'بي إم دبليو', labelEn: 'BMW' },
  { value: 'nissan', labelAr: 'نيسان', labelEn: 'Nissan' },
  { value: 'chevrolet', labelAr: 'شيفروليه', labelEn: 'Chevrolet' },
  { value: 'mg', labelAr: 'إم جي', labelEn: 'MG' },
  { value: 'skoda', labelAr: 'سكودا', labelEn: 'Skoda' },
  { value: 'volkswagen', labelAr: 'فولكس فاجن', labelEn: 'Volkswagen' },
  { value: 'peugeot', labelAr: 'بيجو', labelEn: 'Peugeot' },
  { value: 'honda', labelAr: 'هوندا', labelEn: 'Honda' },
];

const CAR_MODEL_OPTIONS: SeedOption[] = [
  { value: 'corolla', labelAr: 'كورولا', labelEn: 'Corolla', parentOptionValue: 'toyota' },
  { value: 'camry', labelAr: 'كامري', labelEn: 'Camry', parentOptionValue: 'toyota' },
  { value: 'yaris', labelAr: 'ياريس', labelEn: 'Yaris', parentOptionValue: 'toyota' },
  { value: 'elantra', labelAr: 'إلنترا', labelEn: 'Elantra', parentOptionValue: 'hyundai' },
  { value: 'tucson', labelAr: 'توسان', labelEn: 'Tucson', parentOptionValue: 'hyundai' },
  { value: 'accent', labelAr: 'أكسنت', labelEn: 'Accent', parentOptionValue: 'hyundai' },
  { value: 'cerato', labelAr: 'سيراتو', labelEn: 'Cerato', parentOptionValue: 'kia' },
  { value: 'sportage', labelAr: 'سبورتاج', labelEn: 'Sportage', parentOptionValue: 'kia' },
  { value: 'c_class', labelAr: 'C-Class', labelEn: 'C-Class', parentOptionValue: 'mercedes' },
  { value: 'e_class', labelAr: 'E-Class', labelEn: 'E-Class', parentOptionValue: 'mercedes' },
  { value: '3_series', labelAr: 'الفئة الثالثة', labelEn: '3 Series', parentOptionValue: 'bmw' },
  { value: 'sunny', labelAr: 'صني', labelEn: 'Sunny', parentOptionValue: 'nissan' },
  { value: 'qashqai', labelAr: 'قشقاي', labelEn: 'Qashqai', parentOptionValue: 'nissan' },
  { value: 'optra', labelAr: 'أوبترا', labelEn: 'Optra', parentOptionValue: 'chevrolet' },
  { value: 'mg5', labelAr: 'MG 5', labelEn: 'MG 5', parentOptionValue: 'mg' },
  { value: 'octavia', labelAr: 'أوكتافيا', labelEn: 'Octavia', parentOptionValue: 'skoda' },
];

const FINISHING_OPTIONS: SeedOption[] = [
  { value: 'super_lux', labelAr: 'سوبر لوكس', labelEn: 'Super Lux' },
  { value: 'ultra_lux', labelAr: 'ألترا لوكس', labelEn: 'Ultra Lux' },
  { value: 'lux', labelAr: 'لوكس', labelEn: 'Lux' },
  { value: 'semi_finished', labelAr: 'نصف تشطيب', labelEn: 'Semi-Finished' },
  { value: 'core_shell', labelAr: 'على الطوب الأحمر', labelEn: 'Core & Shell' },
];

const PAYMENT_METHOD_OPTIONS: SeedOption[] = [
  { value: 'cash', labelAr: 'كاش', labelEn: 'Cash' },
  { value: 'installments', labelAr: 'تقسيط', labelEn: 'Installments' },
  { value: 'cash_or_installments', labelAr: 'كاش أو تقسيط', labelEn: 'Cash or Installments' },
  { value: 'mortgage', labelAr: 'تمويل عقاري', labelEn: 'Mortgage' },
];

const RENTAL_PERIOD_OPTIONS: SeedOption[] = [
  { value: 'daily', labelAr: 'يومي', labelEn: 'Daily' },
  { value: 'monthly', labelAr: 'شهري', labelEn: 'Monthly' },
  { value: 'yearly', labelAr: 'سنوي', labelEn: 'Yearly' },
];

const UNIT_OF_MEASURE_OPTIONS: SeedOption[] = [
  { value: 'unit', labelAr: 'بالقطعة', labelEn: 'Per Unit' },
  { value: 'meter', labelAr: 'بالمتر', labelEn: 'Per Meter' },
  { value: 'sqm', labelAr: 'بالمتر المربع', labelEn: 'Per m²' },
  { value: 'kg', labelAr: 'بالكيلوجرام', labelEn: 'Per Kg' },
  { value: 'ton', labelAr: 'بالطن', labelEn: 'Per Ton' },
  { value: 'box', labelAr: 'بالكرتونة', labelEn: 'Per Box' },
  { value: 'bag', labelAr: 'بالشكارة', labelEn: 'Per Bag' },
];

const SEEDS: CategoryFilterSeed[] = [
  // =========================================================================
  // 1. REAL ESTATE (Root + Residential + Commercial + Land)
  // =========================================================================
  {
    slug: 'real-estate',
    groups: [
      { key: 'transaction', labelAr: 'نوع العقار والمعاملة', labelEn: 'Property & Transaction', icon: 'home', sortOrder: 1 },
      { key: 'specs', labelAr: 'مواصفات العقار', labelEn: 'Property Specifications', icon: 'sliders', sortOrder: 2 },
      { key: 'payment', labelAr: 'الدفع والتسليم', labelEn: 'Payment & Delivery', icon: 'credit_card', sortOrder: 3, isExpandedByDefault: false },
    ],
    definitions: [
      {
        key: 'property_type',
        groupKey: 'transaction',
        labelAr: 'نوع العقار',
        labelEn: 'Property Type',
        controlType: 'single_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in', 'neq'],
        defaultOperator: 'eq',
        isMultiSelect: true,
        options: [
          { value: 'apartment', labelAr: 'شقة', labelEn: 'Apartment' },
          { value: 'villa', labelAr: 'فيلا', labelEn: 'Villa' },
          { value: 'house', labelAr: 'منزل', labelEn: 'House' },
          { value: 'studio', labelAr: 'استوديو', labelEn: 'Studio' },
          { value: 'duplex', labelAr: 'دوبلكس', labelEn: 'Duplex' },
          { value: 'penthouse', labelAr: 'بنتهاوس', labelEn: 'Penthouse' },
          { value: 'land', labelAr: 'أرض', labelEn: 'Land' },
          { value: 'commercial', labelAr: 'عقار تجاري', labelEn: 'Commercial' },
          { value: 'office', labelAr: 'مكتب إداري', labelEn: 'Office' },
          { value: 'shop', labelAr: 'محل تجاري', labelEn: 'Shop' },
          { value: 'warehouse', labelAr: 'مخزن', labelEn: 'Warehouse' },
        ],
      },
      {
        key: 'rental_period',
        groupKey: 'transaction',
        labelAr: 'مدة الإيجار',
        labelEn: 'Rental Period',
        controlType: 'single_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'eq',
        options: RENTAL_PERIOD_OPTIONS,
        conditions: [{ dependsOnKey: 'listingKind', operator: 'eq', expectedValue: 'rent', action: 'show' }],
      },
      {
        key: 'area_sqm',
        groupKey: 'specs',
        labelAr: 'المساحة',
        labelEn: 'Area',
        unitAr: 'م²',
        unitEn: 'm²',
        controlType: 'number_range',
        dataType: 'number',
        allowedOperators: ['between', 'gte', 'lte', 'eq'],
        defaultOperator: 'between',
        minValue: 20,
        maxValue: 5000,
        stepValue: 10,
        isSortable: true,
      },
      {
        key: 'rooms',
        groupKey: 'specs',
        labelAr: 'عدد الغرف',
        labelEn: 'Bedrooms',
        controlType: 'number_range',
        dataType: 'number',
        allowedOperators: ['eq', 'gte', 'lte', 'between', 'in'],
        defaultOperator: 'between',
        minValue: 1,
        maxValue: 12,
        stepValue: 1,
        conditions: [
          { dependsOnKey: 'property_type', operator: 'not_in', expectedValue: ['land', 'commercial', 'office', 'shop', 'warehouse'], action: 'show' },
        ],
      },
      {
        key: 'baths',
        groupKey: 'specs',
        labelAr: 'عدد الحمامات',
        labelEn: 'Bathrooms',
        controlType: 'number_range',
        dataType: 'number',
        allowedOperators: ['eq', 'gte', 'lte', 'between'],
        defaultOperator: 'gte',
        minValue: 1,
        maxValue: 8,
        stepValue: 1,
        conditions: [
          { dependsOnKey: 'property_type', operator: 'not_in', expectedValue: ['land', 'warehouse'], action: 'show' },
        ],
      },
      {
        key: 'finishing',
        groupKey: 'specs',
        labelAr: 'نوع التشطيب',
        labelEn: 'Finishing Type',
        controlType: 'multi_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'in',
        isMultiSelect: true,
        options: FINISHING_OPTIONS,
        conditions: [{ dependsOnKey: 'property_type', operator: 'neq', expectedValue: 'land', action: 'show' }],
      },
      {
        key: 'furnished',
        groupKey: 'specs',
        labelAr: 'مفروش',
        labelEn: 'Furnished',
        controlType: 'boolean',
        dataType: 'boolean',
        allowedOperators: ['bool', 'eq'],
        defaultOperator: 'bool',
        conditions: [{ dependsOnKey: 'property_type', operator: 'not_in', expectedValue: ['land', 'warehouse'], action: 'show' }],
      },
      {
        key: 'land_type',
        groupKey: 'specs',
        labelAr: 'نوع الأرض',
        labelEn: 'Land Type',
        controlType: 'single_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'eq',
        options: [
          { value: 'residential', labelAr: 'سكنية', labelEn: 'Residential' },
          { value: 'commercial', labelAr: 'تجارية', labelEn: 'Commercial' },
          { value: 'agricultural', labelAr: 'زراعية', labelEn: 'Agricultural' },
          { value: 'industrial', labelAr: 'صناعية', labelEn: 'Industrial' },
        ],
        conditions: [{ dependsOnKey: 'property_type', operator: 'eq', expectedValue: 'land', action: 'show' }],
      },
      {
        key: 'commercial_license',
        groupKey: 'specs',
        labelAr: 'رخصة تجارية',
        labelEn: 'Commercial License',
        controlType: 'boolean',
        dataType: 'boolean',
        allowedOperators: ['bool', 'eq'],
        defaultOperator: 'bool',
        conditions: [{ dependsOnKey: 'property_type', operator: 'in', expectedValue: ['commercial', 'office', 'shop', 'warehouse'], action: 'show' }],
      },
      {
        key: 'payment_method',
        groupKey: 'payment',
        labelAr: 'طريقة الدفع',
        labelEn: 'Payment Method',
        controlType: 'single_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'eq',
        options: PAYMENT_METHOD_OPTIONS,
      },
      {
        key: 'installment_available',
        groupKey: 'payment',
        labelAr: 'متاح بالتقسيط',
        labelEn: 'Installment Available',
        controlType: 'boolean',
        dataType: 'boolean',
        allowedOperators: ['bool', 'eq'],
        defaultOperator: 'bool',
      },
      {
        key: 'in_compound',
        groupKey: 'payment',
        labelAr: 'داخل كمبوند',
        labelEn: 'Inside Compound',
        controlType: 'boolean',
        dataType: 'boolean',
        allowedOperators: ['bool', 'eq'],
        defaultOperator: 'bool',
      },
    ],
  },
  {
    slug: 'apartments-for-sale',
    groups: [
      { key: 'specs', labelAr: 'مواصفات الشقة', labelEn: 'Apartment Specs', icon: 'home', sortOrder: 1 },
      { key: 'amenities', labelAr: 'المرافق والكماليات', labelEn: 'Amenities & Utilities', icon: 'sparkles', sortOrder: 2 },
      { key: 'payment', labelAr: 'السداد والتسليم', labelEn: 'Payment & Delivery', icon: 'credit_card', sortOrder: 3, isExpandedByDefault: false },
    ],
    definitions: [
      {
        key: 'property_type',
        groupKey: 'specs',
        labelAr: 'نوع الوحدة',
        labelEn: 'Unit Style',
        controlType: 'single_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'eq',
        options: [
          { value: 'apartment', labelAr: 'شقة', labelEn: 'Apartment' },
          { value: 'duplex', labelAr: 'دوبلكس', labelEn: 'Duplex' },
          { value: 'penthouse', labelAr: 'بنتهاوس', labelEn: 'Penthouse' },
          { value: 'studio', labelAr: 'استوديو', labelEn: 'Studio' },
        ],
      },
      { key: 'rooms', groupKey: 'specs', labelAr: 'عدد الغرف', labelEn: 'Bedrooms', controlType: 'number_range', dataType: 'number', allowedOperators: ['eq', 'gte', 'lte', 'between'], defaultOperator: 'between', minValue: 1, maxValue: 10, stepValue: 1 },
      { key: 'baths', groupKey: 'specs', labelAr: 'عدد الحمامات', labelEn: 'Bathrooms', controlType: 'number_range', dataType: 'number', allowedOperators: ['eq', 'gte', 'lte', 'between'], defaultOperator: 'gte', minValue: 1, maxValue: 6, stepValue: 1 },
      { key: 'living_rooms', groupKey: 'specs', labelAr: 'غرف المعيشة', labelEn: 'Living Rooms', controlType: 'number', dataType: 'number', allowedOperators: ['eq', 'gte', 'lte'], defaultOperator: 'gte', minValue: 0, maxValue: 4, stepValue: 1 },
      { key: 'area_sqm', groupKey: 'specs', labelAr: 'المساحة', labelEn: 'Area', unitAr: 'م²', unitEn: 'm²', controlType: 'number_range', dataType: 'number', allowedOperators: ['between', 'gte', 'lte'], defaultOperator: 'between', minValue: 40, maxValue: 600, stepValue: 10, isSortable: true },
      { key: 'floor', groupKey: 'specs', labelAr: 'الدور', labelEn: 'Floor Number', controlType: 'number_range', dataType: 'number', allowedOperators: ['eq', 'gte', 'lte', 'between'], defaultOperator: 'between', minValue: 0, maxValue: 30, stepValue: 1 },
      { key: 'total_floors', groupKey: 'specs', labelAr: 'إجمالي الأدوار', labelEn: 'Total Floors', controlType: 'number_range', dataType: 'number', allowedOperators: ['gte', 'lte', 'between'], defaultOperator: 'between', minValue: 1, maxValue: 40, stepValue: 1 },
      { key: 'building_age', groupKey: 'specs', labelAr: 'عمر المبنى (سنة)', labelEn: 'Building Age (yrs)', controlType: 'number_range', dataType: 'number', allowedOperators: ['lte', 'between'], defaultOperator: 'lte', minValue: 0, maxValue: 60, stepValue: 1 },
      { key: 'finishing', groupKey: 'specs', labelAr: 'التشطيب', labelEn: 'Finishing', controlType: 'multi_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: FINISHING_OPTIONS },
      { key: 'furnished', groupKey: 'specs', labelAr: 'مفروشة', labelEn: 'Furnished', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_balcony', groupKey: 'amenities', labelAr: 'بلكونة', labelEn: 'Balcony', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_elevator', groupKey: 'amenities', labelAr: 'أسانسير', labelEn: 'Elevator', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_garage', groupKey: 'amenities', labelAr: 'جراج خاص', labelEn: 'Private Garage', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_security', groupKey: 'amenities', labelAr: 'أمن وحراسة', labelEn: 'Security', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_ac', groupKey: 'amenities', labelAr: 'تكييف', labelEn: 'Air Conditioning', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_natural_gas', groupKey: 'amenities', labelAr: 'غاز طبيعي', labelEn: 'Natural Gas', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_electricity', groupKey: 'amenities', labelAr: 'عداد كهرباء', labelEn: 'Electricity Meter', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_water', groupKey: 'amenities', labelAr: 'عداد مياه', labelEn: 'Water Meter', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'in_compound', groupKey: 'amenities', labelAr: 'داخل كمبوند', labelEn: 'In Compound', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'payment_method', groupKey: 'payment', labelAr: 'طريقة الدفع', labelEn: 'Payment Method', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: PAYMENT_METHOD_OPTIONS },
      { key: 'installment_available', groupKey: 'payment', labelAr: 'تقسيط متاح', labelEn: 'Installments', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      {
        key: 'down_payment',
        groupKey: 'payment',
        labelAr: 'المقدم',
        labelEn: 'Down Payment',
        unitAr: 'ج.م',
        unitEn: 'EGP',
        controlType: 'number_range',
        dataType: 'number',
        allowedOperators: ['lte', 'between'],
        defaultOperator: 'lte',
        minValue: 0,
        maxValue: 5000000,
        stepValue: 50000,
        conditions: [{ dependsOnKey: 'installment_available', operator: 'bool', expectedValue: true, action: 'show' }],
      },
      {
        key: 'delivery_status',
        groupKey: 'payment',
        labelAr: 'حالة الاستلام',
        labelEn: 'Delivery Status',
        controlType: 'single_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'eq',
        options: [
          { value: 'ready_to_move', labelAr: 'استلام فوري', labelEn: 'Ready to Move' },
          { value: 'under_construction', labelAr: 'تحت الإنشاء', labelEn: 'Under Construction' },
        ],
      },
      {
        key: 'ownership_status',
        groupKey: 'payment',
        labelAr: 'حالة الملكية',
        labelEn: 'Ownership Status',
        controlType: 'single_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'eq',
        options: [
          { value: 'registered', labelAr: 'مسجل شهر عقاري', labelEn: 'Registered Deed' },
          { value: 'contract', labelAr: 'عقد ابتدائي / توكيل', labelEn: 'Primary Contract' },
          { value: 'compound_contract', labelAr: 'عقد شركة / كمبوند', labelEn: 'Developer Contract' },
        ],
      },
    ],
  },
  {
    slug: 'apartments-for-rent',
    groups: [
      { key: 'rental', labelAr: 'تفاصيل الإيجار', labelEn: 'Rental Terms', icon: 'calendar', sortOrder: 1 },
      { key: 'specs', labelAr: 'مواصفات الشقة', labelEn: 'Apartment Specs', icon: 'home', sortOrder: 2 },
      { key: 'amenities', labelAr: 'المرافق', labelEn: 'Amenities', icon: 'sparkles', sortOrder: 3, isExpandedByDefault: false },
    ],
    definitions: [
      { key: 'rental_period', groupKey: 'rental', labelAr: 'مدة الإيجار', labelEn: 'Rental Period', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: RENTAL_PERIOD_OPTIONS },
      { key: 'rooms', groupKey: 'specs', labelAr: 'عدد الغرف', labelEn: 'Bedrooms', controlType: 'number_range', dataType: 'number', allowedOperators: ['eq', 'gte', 'lte', 'between'], defaultOperator: 'between', minValue: 1, maxValue: 8, stepValue: 1 },
      { key: 'baths', groupKey: 'specs', labelAr: 'عدد الحمامات', labelEn: 'Bathrooms', controlType: 'number_range', dataType: 'number', allowedOperators: ['eq', 'gte', 'between'], defaultOperator: 'gte', minValue: 1, maxValue: 5, stepValue: 1 },
      { key: 'area_sqm', groupKey: 'specs', labelAr: 'المساحة', labelEn: 'Area', unitAr: 'م²', unitEn: 'm²', controlType: 'number_range', dataType: 'number', allowedOperators: ['between', 'gte', 'lte'], defaultOperator: 'between', minValue: 35, maxValue: 500, stepValue: 10 },
      { key: 'floor', groupKey: 'specs', labelAr: 'الدور', labelEn: 'Floor', controlType: 'number_range', dataType: 'number', allowedOperators: ['eq', 'between'], defaultOperator: 'between', minValue: 0, maxValue: 25, stepValue: 1 },
      { key: 'finishing', groupKey: 'specs', labelAr: 'التشطيب', labelEn: 'Finishing', controlType: 'multi_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: FINISHING_OPTIONS },
      { key: 'furnished', groupKey: 'specs', labelAr: 'مفروشة', labelEn: 'Furnished', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_elevator', groupKey: 'amenities', labelAr: 'أسانسير', labelEn: 'Elevator', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_ac', groupKey: 'amenities', labelAr: 'تكييف', labelEn: 'Air Conditioning', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_natural_gas', groupKey: 'amenities', labelAr: 'غاز طبيعي', labelEn: 'Natural Gas', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'in_compound', groupKey: 'amenities', labelAr: 'داخل كمبوند', labelEn: 'In Compound', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
  {
    slug: 'villas-for-sale',
    groups: [
      { key: 'specs', labelAr: 'مواصفات الفيلا', labelEn: 'Villa Specifications', icon: 'home', sortOrder: 1 },
      { key: 'amenities', labelAr: 'المميزات والمرافق', labelEn: 'Villa Amenities', icon: 'sparkles', sortOrder: 2 },
      { key: 'payment', labelAr: 'الدفع والتسليم', labelEn: 'Payment & Delivery', icon: 'credit_card', sortOrder: 3, isExpandedByDefault: false },
    ],
    definitions: [
      { key: 'rooms', groupKey: 'specs', labelAr: 'عدد الغرف', labelEn: 'Bedrooms', controlType: 'number_range', dataType: 'number', allowedOperators: ['eq', 'gte', 'between'], defaultOperator: 'between', minValue: 2, maxValue: 15, stepValue: 1 },
      { key: 'baths', groupKey: 'specs', labelAr: 'عدد الحمامات', labelEn: 'Bathrooms', controlType: 'number_range', dataType: 'number', allowedOperators: ['eq', 'gte', 'between'], defaultOperator: 'gte', minValue: 2, maxValue: 12, stepValue: 1 },
      { key: 'area_sqm', groupKey: 'specs', labelAr: 'مساحة المباني', labelEn: 'Built-up Area', unitAr: 'م²', unitEn: 'm²', controlType: 'number_range', dataType: 'number', allowedOperators: ['between', 'gte', 'lte'], defaultOperator: 'between', minValue: 150, maxValue: 2500, stepValue: 25 },
      { key: 'land_area_sqm', groupKey: 'specs', labelAr: 'مساحة الأرض', labelEn: 'Land Area', unitAr: 'م²', unitEn: 'm²', controlType: 'number_range', dataType: 'number', allowedOperators: ['between', 'gte', 'lte'], defaultOperator: 'between', minValue: 200, maxValue: 5000, stepValue: 50 },
      { key: 'finishing', groupKey: 'specs', labelAr: 'التشطيب', labelEn: 'Finishing', controlType: 'multi_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: FINISHING_OPTIONS },
      { key: 'furnished', groupKey: 'specs', labelAr: 'مفروشة', labelEn: 'Furnished', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_pool', groupKey: 'amenities', labelAr: 'حمام سباحة', labelEn: 'Swimming Pool', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_garden', groupKey: 'amenities', labelAr: 'حديقة خاصة', labelEn: 'Private Garden', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_garage', groupKey: 'amenities', labelAr: 'جراج خاص', labelEn: 'Private Garage', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_security', groupKey: 'amenities', labelAr: 'أمن 24 ساعة', labelEn: '24/7 Security', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'in_compound', groupKey: 'amenities', labelAr: 'داخل كمبوند', labelEn: 'In Compound', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'payment_method', groupKey: 'payment', labelAr: 'طريقة الدفع', labelEn: 'Payment Method', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: PAYMENT_METHOD_OPTIONS },
      { key: 'installment_available', groupKey: 'payment', labelAr: 'تقسيط متاح', labelEn: 'Installment Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
  {
    slug: 'villas-for-rent',
    groups: [
      { key: 'rental', labelAr: 'مدة الإيجار', labelEn: 'Rental Terms', icon: 'calendar', sortOrder: 1 },
      { key: 'specs', labelAr: 'مواصفات الفيلا', labelEn: 'Villa Specs', icon: 'home', sortOrder: 2 },
    ],
    definitions: [
      { key: 'rental_period', groupKey: 'rental', labelAr: 'مدة الإيجار', labelEn: 'Rental Period', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: RENTAL_PERIOD_OPTIONS },
      { key: 'rooms', groupKey: 'specs', labelAr: 'عدد الغرف', labelEn: 'Bedrooms', controlType: 'number_range', dataType: 'number', allowedOperators: ['eq', 'gte', 'between'], defaultOperator: 'between', minValue: 2, maxValue: 12, stepValue: 1 },
      { key: 'baths', groupKey: 'specs', labelAr: 'عدد الحمامات', labelEn: 'Bathrooms', controlType: 'number_range', dataType: 'number', allowedOperators: ['eq', 'gte', 'between'], defaultOperator: 'gte', minValue: 2, maxValue: 10, stepValue: 1 },
      { key: 'area_sqm', groupKey: 'specs', labelAr: 'المساحة', labelEn: 'Area', unitAr: 'م²', unitEn: 'm²', controlType: 'number_range', dataType: 'number', allowedOperators: ['between', 'gte', 'lte'], defaultOperator: 'between', minValue: 150, maxValue: 2500, stepValue: 25 },
      { key: 'furnished', groupKey: 'specs', labelAr: 'مفروشة', labelEn: 'Furnished', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_pool', groupKey: 'specs', labelAr: 'حمام سباحة', labelEn: 'Swimming Pool', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_garden', groupKey: 'specs', labelAr: 'حديقة', labelEn: 'Garden', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
  {
    slug: 'commercial-units',
    groups: [
      { key: 'commercial', labelAr: 'مواصفات الوحدة التجارية', labelEn: 'Commercial Unit Specs', icon: 'building', sortOrder: 1 },
      { key: 'utilities', labelAr: 'التراخيص والمرافق', labelEn: 'Licenses & Utilities', icon: 'shield', sortOrder: 2 },
    ],
    definitions: [
      {
        key: 'unit_type',
        groupKey: 'commercial',
        labelAr: 'نوع الوحدة',
        labelEn: 'Unit Type',
        controlType: 'multi_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'in',
        isMultiSelect: true,
        options: [
          { value: 'shop', labelAr: 'محل تجاري', labelEn: 'Shop' },
          { value: 'office', labelAr: 'مكتب إداري', labelEn: 'Office' },
          { value: 'warehouse', labelAr: 'مخزن', labelEn: 'Warehouse' },
          { value: 'clinic', labelAr: 'عيادة', labelEn: 'Clinic' },
          { value: 'showroom', labelAr: 'معرض', labelEn: 'Showroom' },
        ],
      },
      { key: 'area_sqm', groupKey: 'commercial', labelAr: 'المساحة', labelEn: 'Area', unitAr: 'م²', unitEn: 'm²', controlType: 'number_range', dataType: 'number', allowedOperators: ['between', 'gte', 'lte'], defaultOperator: 'between', minValue: 15, maxValue: 5000, stepValue: 10 },
      { key: 'floor', groupKey: 'commercial', labelAr: 'الدور', labelEn: 'Floor', controlType: 'number_range', dataType: 'number', allowedOperators: ['eq', 'between'], defaultOperator: 'between', minValue: 0, maxValue: 25, stepValue: 1 },
      { key: 'finishing', groupKey: 'commercial', labelAr: 'التشطيب', labelEn: 'Finishing', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: FINISHING_OPTIONS },
      { key: 'commercial_license', groupKey: 'utilities', labelAr: 'رخصة تجارية / إدارية', labelEn: 'Commercial License', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_electricity', groupKey: 'utilities', labelAr: 'كهرباء 3 فاز / عداد', labelEn: 'Electricity', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_ac', groupKey: 'utilities', labelAr: 'تكييف مركزي', labelEn: 'Air Conditioning', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'payment_method', groupKey: 'utilities', labelAr: 'طريقة الدفع', labelEn: 'Payment Method', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: PAYMENT_METHOD_OPTIONS },
    ],
  },
  {
    slug: 'lands-for-sale',
    groups: [
      { key: 'land', labelAr: 'مواصفات الأرض', labelEn: 'Land Specifications', icon: 'map', sortOrder: 1 },
      { key: 'legal', labelAr: 'الملكية والمرافق', labelEn: 'Ownership & Utilities', icon: 'file_check', sortOrder: 2 },
    ],
    definitions: [
      {
        key: 'land_type',
        groupKey: 'land',
        labelAr: 'نوع الأرض',
        labelEn: 'Land Type',
        controlType: 'multi_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'in',
        isMultiSelect: true,
        options: [
          { value: 'residential', labelAr: 'سكنية', labelEn: 'Residential' },
          { value: 'commercial', labelAr: 'تجارية', labelEn: 'Commercial' },
          { value: 'agricultural', labelAr: 'زراعية', labelEn: 'Agricultural' },
          { value: 'industrial', labelAr: 'صناعية', labelEn: 'Industrial' },
        ],
      },
      { key: 'area_sqm', groupKey: 'land', labelAr: 'مساحة الأرض', labelEn: 'Land Area', unitAr: 'م²', unitEn: 'm²', controlType: 'number_range', dataType: 'number', allowedOperators: ['between', 'gte', 'lte'], defaultOperator: 'between', minValue: 100, maxValue: 100000, stepValue: 50, isSortable: true },
      {
        key: 'ownership_status',
        groupKey: 'legal',
        labelAr: 'حالة الملكية',
        labelEn: 'Ownership Status',
        controlType: 'single_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'eq',
        options: [
          { value: 'registered', labelAr: 'مسجلة شهر عقاري', labelEn: 'Registered Deed' },
          { value: 'allocation', labelAr: 'تخصيص جهاز المدينة', labelEn: 'City Authority Allocation' },
          { value: 'contract', labelAr: 'عقد بيع ابتدائي', labelEn: 'Primary Contract' },
        ],
      },
      { key: 'has_electricity', groupKey: 'legal', labelAr: 'مرافق كهرباء', labelEn: 'Electricity Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_water', groupKey: 'legal', labelAr: 'مرافق مياه', labelEn: 'Water Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'has_natural_gas', groupKey: 'legal', labelAr: 'غاز طبيعي', labelEn: 'Natural Gas', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'installment_available', groupKey: 'legal', labelAr: 'تقسيط متاح', labelEn: 'Installment Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },

  // =========================================================================
  // 2. CARS & AUTOMOTIVE (Root + Cars Sale/Rent + Motorcycles + Trucks + Separate Auto Parts)
  // =========================================================================
  {
    slug: 'cars',
    groups: [
      { key: 'vehicle', labelAr: 'بيانات المركبة', labelEn: 'Vehicle Information', icon: 'car', sortOrder: 1 },
      { key: 'technical', labelAr: 'المواصفات الفنية', labelEn: 'Technical Specs', icon: 'settings', sortOrder: 2 },
    ],
    definitions: [
      {
        key: 'vehicle_type',
        groupKey: 'vehicle',
        labelAr: 'نوع المركبة',
        labelEn: 'Vehicle Type',
        controlType: 'single_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'eq',
        options: [
          { value: 'car', labelAr: 'سيارة ملاكي', labelEn: 'Passenger Car' },
          { value: 'motorcycle', labelAr: 'دراجة نارية', labelEn: 'Motorcycle' },
          { value: 'truck', labelAr: 'شاحنة / نقل', labelEn: 'Truck' },
          { value: 'spare_part', labelAr: 'قطع غيار', labelEn: 'Spare Parts' },
        ],
      },
      { key: 'brand', groupKey: 'vehicle', labelAr: 'الماركة', labelEn: 'Make / Brand', controlType: 'searchable_select', dataType: 'string', allowedOperators: ['eq', 'in', 'contains'], defaultOperator: 'eq', isSearchable: true, isMultiSelect: true, options: CAR_BRAND_OPTIONS },
      { key: 'model', groupKey: 'vehicle', labelAr: 'الموديل', labelEn: 'Model', controlType: 'dependent_select', dataType: 'string', allowedOperators: ['eq', 'in', 'contains'], defaultOperator: 'eq', isSearchable: true, uiConfig: { dependsOnKey: 'brand' }, options: CAR_MODEL_OPTIONS },
      { key: 'year', groupKey: 'vehicle', labelAr: 'سنة الصنع', labelEn: 'Model Year', controlType: 'number_range', dataType: 'number', allowedOperators: ['eq', 'gte', 'lte', 'between'], defaultOperator: 'between', minValue: 1985, maxValue: 2027, stepValue: 1, isSortable: true },
      {
        key: 'mileage_km',
        groupKey: 'technical',
        labelAr: 'الكيلومترات',
        labelEn: 'Mileage',
        unitAr: 'كم',
        unitEn: 'km',
        controlType: 'number_range',
        dataType: 'number',
        allowedOperators: ['lte', 'gte', 'between'],
        defaultOperator: 'between',
        minValue: 0,
        maxValue: 500000,
        stepValue: 5000,
        isSortable: true,
        conditions: [{ dependsOnKey: 'vehicle_type', operator: 'neq', expectedValue: 'spare_part', action: 'show' }],
      },
      {
        key: 'transmission',
        groupKey: 'technical',
        labelAr: 'ناقل الحركة',
        labelEn: 'Transmission',
        controlType: 'single_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'eq',
        options: [
          { value: 'automatic', labelAr: 'أوتوماتيك', labelEn: 'Automatic' },
          { value: 'manual', labelAr: 'مانيوال', labelEn: 'Manual' },
          { value: 'cvt', labelAr: 'CVT', labelEn: 'CVT' },
        ],
        conditions: [{ dependsOnKey: 'vehicle_type', operator: 'in', expectedValue: ['car', 'truck'], action: 'show' }],
      },
      {
        key: 'fuel_type',
        groupKey: 'technical',
        labelAr: 'نوع الوقود',
        labelEn: 'Fuel Type',
        controlType: 'multi_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'in',
        isMultiSelect: true,
        options: [
          { value: 'petrol', labelAr: 'بنزين', labelEn: 'Petrol' },
          { value: 'diesel', labelAr: 'سولار / ديزل', labelEn: 'Diesel' },
          { value: 'hybrid', labelAr: 'هايبرد', labelEn: 'Hybrid' },
          { value: 'electric', labelAr: 'كهرباء', labelEn: 'Electric' },
          { value: 'natural_gas', labelAr: 'غاز طبيعي', labelEn: 'Natural Gas' },
        ],
        conditions: [{ dependsOnKey: 'vehicle_type', operator: 'neq', expectedValue: 'spare_part', action: 'show' }],
      },
    ],
  },
  {
    slug: 'cars-for-sale',
    groups: [
      { key: 'vehicle', labelAr: 'بيانات السيارة', labelEn: 'Vehicle Information', icon: 'car', sortOrder: 1 },
      { key: 'technical', labelAr: 'المواصفات الفنية', labelEn: 'Technical Specifications', icon: 'settings', sortOrder: 2 },
      { key: 'history', labelAr: 'الحالة والتاريخ والتمويل', labelEn: 'History & Financing', icon: 'shield', sortOrder: 3, isExpandedByDefault: false },
    ],
    definitions: [
      { key: 'brand', groupKey: 'vehicle', labelAr: 'الماركة', labelEn: 'Make', controlType: 'searchable_select', dataType: 'string', allowedOperators: ['eq', 'in', 'contains'], defaultOperator: 'eq', isSearchable: true, isMultiSelect: true, options: CAR_BRAND_OPTIONS },
      { key: 'model', groupKey: 'vehicle', labelAr: 'الموديل', labelEn: 'Model', controlType: 'dependent_select', dataType: 'string', allowedOperators: ['eq', 'in', 'contains'], defaultOperator: 'eq', isSearchable: true, uiConfig: { dependsOnKey: 'brand' }, options: CAR_MODEL_OPTIONS },
      { key: 'year', groupKey: 'vehicle', labelAr: 'سنة الموديل', labelEn: 'Model Year', controlType: 'number_range', dataType: 'number', allowedOperators: ['eq', 'gte', 'lte', 'between'], defaultOperator: 'between', minValue: 1985, maxValue: 2027, stepValue: 1, isSortable: true },
      { key: 'trim', groupKey: 'vehicle', labelAr: 'الفئة', labelEn: 'Trim', controlType: 'text', dataType: 'string', allowedOperators: ['eq', 'contains'], defaultOperator: 'contains' },
      {
        key: 'body_style',
        groupKey: 'vehicle',
        labelAr: 'شكل الهيكل',
        labelEn: 'Body Style',
        controlType: 'multi_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'in',
        isMultiSelect: true,
        options: [
          { value: 'sedan', labelAr: 'سيدان', labelEn: 'Sedan' },
          { value: 'suv', labelAr: 'SUV / دفع رباعي', labelEn: 'SUV' },
          { value: 'hatchback', labelAr: 'هاتشباك', labelEn: 'Hatchback' },
          { value: 'coupe', labelAr: 'كوبيه', labelEn: 'Coupe' },
          { value: 'pickup', labelAr: 'بيك أب', labelEn: 'Pickup' },
          { value: 'van', labelAr: 'فان / عائلي', labelEn: 'Van / MPV' },
        ],
      },
      { key: 'mileage_km', groupKey: 'vehicle', labelAr: 'الكيلومترات', labelEn: 'Mileage', unitAr: 'كم', unitEn: 'km', controlType: 'number_range', dataType: 'number', allowedOperators: ['lte', 'gte', 'between'], defaultOperator: 'between', minValue: 0, maxValue: 500000, stepValue: 5000, isSortable: true },
      {
        key: 'transmission',
        groupKey: 'technical',
        labelAr: 'ناقل الحركة',
        labelEn: 'Transmission',
        controlType: 'single_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'eq',
        options: [
          { value: 'automatic', labelAr: 'أوتوماتيك', labelEn: 'Automatic' },
          { value: 'manual', labelAr: 'مانيوال', labelEn: 'Manual' },
          { value: 'cvt', labelAr: 'CVT', labelEn: 'CVT' },
        ],
      },
      { key: 'engine_cc', groupKey: 'technical', labelAr: 'سعة المحرك', labelEn: 'Engine Capacity', unitAr: 'سي سي', unitEn: 'cc', controlType: 'number_range', dataType: 'number', allowedOperators: ['gte', 'lte', 'between'], defaultOperator: 'between', minValue: 800, maxValue: 6500, stepValue: 100 },
      {
        key: 'fuel_type',
        groupKey: 'technical',
        labelAr: 'نوع الوقود',
        labelEn: 'Fuel Type',
        controlType: 'multi_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'in',
        isMultiSelect: true,
        options: [
          { value: 'petrol', labelAr: 'بنزين', labelEn: 'Petrol' },
          { value: 'diesel', labelAr: 'ديزل', labelEn: 'Diesel' },
          { value: 'hybrid', labelAr: 'هايبرد', labelEn: 'Hybrid' },
          { value: 'electric', labelAr: 'كهرباء', labelEn: 'Electric' },
          { value: 'natural_gas', labelAr: 'غاز طبيعي', labelEn: 'Natural Gas' },
        ],
      },
      { key: 'horsepower', groupKey: 'technical', labelAr: 'القوة الحصانية', labelEn: 'Horsepower', unitAr: 'حصان', unitEn: 'HP', controlType: 'number_range', dataType: 'number', allowedOperators: ['gte', 'lte', 'between'], defaultOperator: 'between', minValue: 60, maxValue: 1000, stepValue: 10 },
      { key: 'cylinders', groupKey: 'technical', labelAr: 'عدد السلندرات', labelEn: 'Cylinders', controlType: 'single_select', dataType: 'number', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: '3', labelAr: '3 سلندر', labelEn: '3 Cylinders' },
        { value: '4', labelAr: '4 سلندر', labelEn: '4 Cylinders' },
        { value: '6', labelAr: '6 سلندر', labelEn: '6 Cylinders' },
        { value: '8', labelAr: '8 سلندر', labelEn: '8 Cylinders' },
      ] },
      {
        key: 'drive_type',
        groupKey: 'technical',
        labelAr: 'نظام الدفع',
        labelEn: 'Drive Type',
        controlType: 'single_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'eq',
        options: [
          { value: 'fwd', labelAr: 'جر أمامي', labelEn: 'FWD' },
          { value: 'rwd', labelAr: 'دفع خلفي', labelEn: 'RWD' },
          { value: 'awd', labelAr: 'دفع رباعي', labelEn: 'AWD / 4WD' },
        ],
      },
      { key: 'seats', groupKey: 'technical', labelAr: 'عدد المقاعد', labelEn: 'Seats', controlType: 'single_select', dataType: 'number', allowedOperators: ['eq', 'gte'], defaultOperator: 'eq', options: [
        { value: '2', labelAr: '2 مقعد', labelEn: '2 Seats' },
        { value: '5', labelAr: '5 مقاعد', labelEn: '5 Seats' },
        { value: '7', labelAr: '7 مقاعد', labelEn: '7 Seats' },
      ] },
      { key: 'doors', groupKey: 'technical', labelAr: 'عدد الأبواب', labelEn: 'Doors', controlType: 'single_select', dataType: 'number', allowedOperators: ['eq'], defaultOperator: 'eq', options: [
        { value: '2', labelAr: 'بابين', labelEn: '2 Doors' },
        { value: '4', labelAr: '4 أبواب', labelEn: '4 Doors' },
        { value: '5', labelAr: '5 أبواب', labelEn: '5 Doors' },
      ] },
      { key: 'exterior_color', groupKey: 'technical', labelAr: 'اللون الخارجي', labelEn: 'Exterior Color', controlType: 'color_selector', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: COLOR_OPTIONS },
      { key: 'interior_color', groupKey: 'technical', labelAr: 'اللون الداخلي', labelEn: 'Interior Color', controlType: 'color_selector', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: COLOR_OPTIONS },
      { key: 'accident_free', groupKey: 'history', labelAr: 'بدون حوادث', labelEn: 'Accident Free', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'original_paint', groupKey: 'history', labelAr: 'فابريكا بالكامل', labelEn: 'Original Paint', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'service_history', groupKey: 'history', labelAr: 'صيانات توكيل منتظمة', labelEn: 'Full Service History', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'license_valid', groupKey: 'history', labelAr: 'رخصة سارية', labelEn: 'Valid License', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'insured', groupKey: 'history', labelAr: 'تأمين شامل', labelEn: 'Insured', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'previous_owners', groupKey: 'history', labelAr: 'عدد الملاك السابقين', labelEn: 'Previous Owners', controlType: 'number', dataType: 'number', allowedOperators: ['eq', 'lte'], defaultOperator: 'lte', minValue: 0, maxValue: 10, stepValue: 1 },
      {
        key: 'origin_type',
        groupKey: 'history',
        labelAr: 'بلد المنشأ / التجميع',
        labelEn: 'Origin',
        controlType: 'single_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'eq',
        options: [
          { value: 'imported', labelAr: 'مستوردة', labelEn: 'Imported' },
          { value: 'local', labelAr: 'تجميع محلي', labelEn: 'Locally Assembled' },
        ],
      },
      { key: 'financing_available', groupKey: 'history', labelAr: 'تقسيط / تمويل متاح', labelEn: 'Financing Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'exchange_available', groupKey: 'history', labelAr: 'قابل للبدل', labelEn: 'Exchange Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
  {
    slug: 'cars-for-rent',
    groups: [{ key: 'rental', labelAr: 'بيانات سيارة الإيجار', labelEn: 'Rental Car Details', icon: 'car', sortOrder: 1 }],
    definitions: [
      { key: 'brand', groupKey: 'rental', labelAr: 'الماركة', labelEn: 'Make', controlType: 'searchable_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', isSearchable: true, options: CAR_BRAND_OPTIONS },
      { key: 'model', groupKey: 'rental', labelAr: 'الموديل', labelEn: 'Model', controlType: 'dependent_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', uiConfig: { dependsOnKey: 'brand' }, options: CAR_MODEL_OPTIONS },
      { key: 'year', groupKey: 'rental', labelAr: 'سنة الصنع', labelEn: 'Year', controlType: 'number_range', dataType: 'number', allowedOperators: ['gte', 'lte', 'between'], defaultOperator: 'between', minValue: 2015, maxValue: 2027, stepValue: 1 },
      { key: 'rental_rate_period', groupKey: 'rental', labelAr: 'نظام التأجير', labelEn: 'Rental Period', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'daily', labelAr: 'يومي', labelEn: 'Daily' },
        { value: 'weekly', labelAr: 'أسبوعي', labelEn: 'Weekly' },
        { value: 'monthly', labelAr: 'شهري', labelEn: 'Monthly' },
      ] },
      { key: 'with_driver', groupKey: 'rental', labelAr: 'بسائق', labelEn: 'With Driver', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'transmission', groupKey: 'rental', labelAr: 'ناقل الحركة', labelEn: 'Transmission', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'automatic', labelAr: 'أوتوماتيك', labelEn: 'Automatic' },
        { value: 'manual', labelAr: 'مانيوال', labelEn: 'Manual' },
      ] },
    ],
  },
  {
    slug: 'motorcycles',
    groups: [{ key: 'moto', labelAr: 'مواصفات الدراجة', labelEn: 'Motorcycle Specs', icon: 'bike', sortOrder: 1 }],
    definitions: [
      { key: 'brand', groupKey: 'moto', labelAr: 'الماركة', labelEn: 'Brand', controlType: 'searchable_select', dataType: 'string', allowedOperators: ['eq', 'in', 'contains'], defaultOperator: 'eq', isSearchable: true, options: [
        { value: 'honda', labelAr: 'هوندا', labelEn: 'Honda' },
        { value: 'yamaha', labelAr: 'ياماها', labelEn: 'Yamaha' },
        { value: 'suzuki', labelAr: 'سوزوكي', labelEn: 'Suzuki' },
        { value: 'sym', labelAr: 'إس واي إم', labelEn: 'SYM' },
        { value: 'benelli', labelAr: 'بينيلي', labelEn: 'Benelli' },
        { value: 'bajaj', labelAr: 'باجاج', labelEn: 'Bajaj' },
      ] },
      { key: 'engine_cc', groupKey: 'moto', labelAr: 'سعة المحرك', labelEn: 'Engine CC', unitAr: 'سي سي', unitEn: 'cc', controlType: 'number_range', dataType: 'number', allowedOperators: ['gte', 'lte', 'between'], defaultOperator: 'between', minValue: 50, maxValue: 1800, stepValue: 50 },
      { key: 'year', groupKey: 'moto', labelAr: 'سنة الصنع', labelEn: 'Year', controlType: 'number_range', dataType: 'number', allowedOperators: ['gte', 'lte', 'between'], defaultOperator: 'between', minValue: 2000, maxValue: 2027, stepValue: 1 },
      { key: 'mileage_km', groupKey: 'moto', labelAr: 'الكيلومترات', labelEn: 'Mileage', unitAr: 'كم', unitEn: 'km', controlType: 'number_range', dataType: 'number', allowedOperators: ['lte', 'between'], defaultOperator: 'between', minValue: 0, maxValue: 150000, stepValue: 1000 },
    ],
  },
  {
    slug: 'heavy-trucks',
    groups: [{ key: 'truck', labelAr: 'مواصفات الشاحنة / المعدة', labelEn: 'Heavy Vehicle Specs', icon: 'truck', sortOrder: 1 }],
    definitions: [
      { key: 'vehicle_type', groupKey: 'truck', labelAr: 'نوع المعدة', labelEn: 'Vehicle Type', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'truck', labelAr: 'شاحنة نقل', labelEn: 'Cargo Truck' },
        { value: 'trailer', labelAr: 'تريلا / مقطورة', labelEn: 'Trailer' },
        { value: 'excavator', labelAr: 'حفار / لودر', labelEn: 'Excavator / Loader' },
        { value: 'forklift', labelAr: 'كلارك / رافعة', labelEn: 'Forklift' },
      ] },
      { key: 'brand', groupKey: 'truck', labelAr: 'الماركة', labelEn: 'Brand', controlType: 'text', dataType: 'string', allowedOperators: ['eq', 'contains'], defaultOperator: 'contains' },
      { key: 'year', groupKey: 'truck', labelAr: 'سنة الصنع', labelEn: 'Year', controlType: 'number_range', dataType: 'number', allowedOperators: ['gte', 'lte', 'between'], defaultOperator: 'between', minValue: 1990, maxValue: 2027, stepValue: 1 },
      { key: 'fuel_type', groupKey: 'truck', labelAr: 'الوقود', labelEn: 'Fuel Type', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'diesel', labelAr: 'سولار / ديزل', labelEn: 'Diesel' },
        { value: 'petrol', labelAr: 'بنزين', labelEn: 'Petrol' },
      ] },
    ],
  },
  {
    slug: 'auto-parts',
    groups: [
      { key: 'compatibility', labelAr: 'التوافق مع السيارة', labelEn: 'Vehicle Compatibility', icon: 'wrench', sortOrder: 1 },
      { key: 'part_details', labelAr: 'بيانات قطعة الغيار', labelEn: 'Part Specifications', icon: 'package', sortOrder: 2 },
    ],
    definitions: [
      { key: 'compatible_make', groupKey: 'compatibility', labelAr: 'الماركة المتوافقة', labelEn: 'Compatible Make', controlType: 'searchable_select', dataType: 'string', allowedOperators: ['eq', 'in', 'contains'], defaultOperator: 'eq', isSearchable: true, options: CAR_BRAND_OPTIONS },
      { key: 'compatible_model', groupKey: 'compatibility', labelAr: 'الموديل المتوافق', labelEn: 'Compatible Model', controlType: 'dependent_select', dataType: 'string', allowedOperators: ['eq', 'in', 'contains'], defaultOperator: 'eq', uiConfig: { dependsOnKey: 'compatible_make' }, options: CAR_MODEL_OPTIONS },
      { key: 'compatible_year', groupKey: 'compatibility', labelAr: 'سنة الموديل المتوافقة', labelEn: 'Compatible Year', controlType: 'number_range', dataType: 'number', allowedOperators: ['eq', 'gte', 'lte', 'between'], defaultOperator: 'between', minValue: 1990, maxValue: 2027, stepValue: 1 },
      {
        key: 'part_type',
        groupKey: 'part_details',
        labelAr: 'تصنيف القطعة',
        labelEn: 'Part Category',
        controlType: 'multi_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'in',
        isMultiSelect: true,
        options: [
          { value: 'engine', labelAr: 'محرك وميكانيكا', labelEn: 'Engine & Mechanical' },
          { value: 'body', labelAr: 'بودي وإكصدامات', labelEn: 'Body & Exterior' },
          { value: 'electrical', labelAr: 'كهرباء وإضاءة', labelEn: 'Electrical & Lighting' },
          { value: 'suspension', labelAr: 'عفشة وفرامل', labelEn: 'Suspension & Brakes' },
          { value: 'tires', labelAr: 'كاوتش وجنوط', labelEn: 'Tires & Rims' },
          { value: 'interior', labelAr: 'صالون وفرش', labelEn: 'Interior' },
          { value: 'accessories', labelAr: 'إكسسوارات', labelEn: 'Accessories' },
        ],
      },
      { key: 'part_number', groupKey: 'part_details', labelAr: 'رقم القطعة (OEM)', labelEn: 'Part Number', controlType: 'text', dataType: 'string', allowedOperators: ['eq', 'contains'], defaultOperator: 'contains' },
      {
        key: 'part_origin',
        groupKey: 'part_details',
        labelAr: 'أصلي / تجاري',
        labelEn: 'Original / Aftermarket',
        controlType: 'single_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'eq',
        options: [
          { value: 'original', labelAr: 'أصلي (OEM)', labelEn: 'Original (OEM)' },
          { value: 'aftermarket', labelAr: 'بديل / تجاري', labelEn: 'Aftermarket' },
        ],
      },
      { key: 'warranty_available', groupKey: 'part_details', labelAr: 'بضمان', labelEn: 'With Warranty', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },

  // =========================================================================
  // 3. BUILDING & ELECTRICAL MATERIALS (Unit-Aware Pricing!)
  // =========================================================================
  {
    slug: 'building-materials',
    groups: [
      { key: 'classification', labelAr: 'تصنيف المنتج', labelEn: 'Product Classification', icon: 'layers', sortOrder: 1 },
      { key: 'commercial', labelAr: 'التسعير والتوريد التجاري', labelEn: 'Commercial & Unit Pricing', icon: 'package', sortOrder: 2 },
    ],
    definitions: [
      { key: 'brand', groupKey: 'classification', labelAr: 'العلامة التجارية / المصنع', labelEn: 'Brand / Manufacturer', controlType: 'text', dataType: 'string', allowedOperators: ['eq', 'contains'], defaultOperator: 'contains' },
      { key: 'material', groupKey: 'classification', labelAr: 'الخامة', labelEn: 'Material', controlType: 'text', dataType: 'string', allowedOperators: ['eq', 'contains'], defaultOperator: 'contains' },
      {
        key: 'unit_of_measure',
        groupKey: 'commercial',
        labelAr: 'وحدة التسعير',
        labelEn: 'Pricing Unit',
        controlType: 'single_select',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'eq',
        uiConfig: { unitAwarePriceKey: true },
        options: UNIT_OF_MEASURE_OPTIONS,
      },
      { key: 'min_order_qty', groupKey: 'commercial', labelAr: 'الحد الأدنى للطلب', labelEn: 'Minimum Order Qty', controlType: 'number_range', dataType: 'number', allowedOperators: ['lte', 'gte', 'between'], defaultOperator: 'lte', minValue: 1, maxValue: 10000, stepValue: 1 },
      { key: 'wholesale_available', groupKey: 'commercial', labelAr: 'بيع بالجملة', labelEn: 'Wholesale Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'retail_available', groupKey: 'commercial', labelAr: 'بيع قطاعي', labelEn: 'Retail Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'bulk_discount', groupKey: 'commercial', labelAr: 'خصم كميات', labelEn: 'Bulk Discounts', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'delivery_available', groupKey: 'commercial', labelAr: 'توصيل للموقع', labelEn: 'Delivery Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'warranty_available', groupKey: 'commercial', labelAr: 'شهادة ضمان / جودة', labelEn: 'Warranty Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
  {
    slug: 'steel-rebar',
    groups: [
      { key: 'technical', labelAr: 'مواصفات الحديد', labelEn: 'Steel Specifications', icon: 'layers', sortOrder: 1 },
      { key: 'commercial', labelAr: 'الوحدة والكمية', labelEn: 'Unit & Order Terms', icon: 'package', sortOrder: 2 },
    ],
    definitions: [
      { key: 'brand', groupKey: 'technical', labelAr: 'المصنع', labelEn: 'Manufacturer', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'ezz', labelAr: 'حديد عز', labelEn: 'Ezz Steel' },
        { value: 'bishay', labelAr: 'بشاي', labelEn: 'Beshay' },
        { value: 'suez', labelAr: 'السويس للصلب', labelEn: 'Suez Steel' },
        { value: 'egyptian_steel', labelAr: 'حديد المصريين', labelEn: 'Egyptian Steel' },
      ] },
      { key: 'grade', groupKey: 'technical', labelAr: 'الرتبة / المعيار', labelEn: 'Grade / Standard', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'B400DWR', labelAr: 'B400DWR', labelEn: 'B400DWR' },
        { value: 'B500DWR', labelAr: 'B500DWR', labelEn: 'B500DWR' },
      ] },
      { key: 'thickness_mm', groupKey: 'technical', labelAr: 'القطر (مم)', labelEn: 'Diameter (mm)', unitAr: 'مم', unitEn: 'mm', controlType: 'multi_select', dataType: 'number', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: [
        { value: '8', labelAr: '8 مم', labelEn: '8 mm' },
        { value: '10', labelAr: '10 مم', labelEn: '10 mm' },
        { value: '12', labelAr: '12 مم', labelEn: '12 mm' },
        { value: '16', labelAr: '16 مم', labelEn: '16 mm' },
        { value: '20', labelAr: '20 مم', labelEn: '20 mm' },
      ] },
      { key: 'unit_of_measure', groupKey: 'commercial', labelAr: 'وحدة التسعير', labelEn: 'Pricing Unit', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', uiConfig: { unitAwarePriceKey: true }, options: UNIT_OF_MEASURE_OPTIONS },
      { key: 'min_order_tons', groupKey: 'commercial', labelAr: 'أقل كمية (طن)', labelEn: 'Min Order (Tons)', unitAr: 'طن', unitEn: 'tons', controlType: 'number_range', dataType: 'number', allowedOperators: ['lte', 'between'], defaultOperator: 'lte', minValue: 1, maxValue: 500, stepValue: 1 },
      { key: 'wholesale_available', groupKey: 'commercial', labelAr: 'بيع بالجملة', labelEn: 'Wholesale', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'delivery_available', groupKey: 'commercial', labelAr: 'توصيل متاح', labelEn: 'Delivery Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
  {
    slug: 'cement-gypsum',
    groups: [{ key: 'specs', labelAr: 'مواصفات الأسمنت والجبس', labelEn: 'Cement & Gypsum Specs', icon: 'layers', sortOrder: 1 }],
    definitions: [
      { key: 'brand', groupKey: 'specs', labelAr: 'العلامة التجارية', labelEn: 'Brand', controlType: 'text', dataType: 'string', allowedOperators: ['eq', 'contains'], defaultOperator: 'contains' },
      { key: 'cement_type', groupKey: 'specs', labelAr: 'النوع', labelEn: 'Type', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'portland_42_5', labelAr: 'بورتلاندي 42.5', labelEn: 'Portland 42.5' },
        { value: 'resistant', labelAr: 'مقاوم للأملاح', labelEn: 'Sulfate Resistant' },
        { value: 'white', labelAr: 'أسمنت أبيض', labelEn: 'White Cement' },
        { value: 'gypsum', labelAr: 'جبس بناء', labelEn: 'Gypsum' },
      ] },
      { key: 'unit_of_measure', groupKey: 'specs', labelAr: 'وحدة التسعير', labelEn: 'Pricing Unit', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', uiConfig: { unitAwarePriceKey: true }, options: UNIT_OF_MEASURE_OPTIONS },
      { key: 'delivery_available', groupKey: 'specs', labelAr: 'توصيل متاح', labelEn: 'Delivery Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
  {
    slug: 'electrical-supplies',
    groups: [
      { key: 'electrical', labelAr: 'المواصفات الكهربائية', labelEn: 'Electrical Specifications', icon: 'zap', sortOrder: 1 },
      { key: 'commercial', labelAr: 'التوريد والضمان', labelEn: 'Supply & Warranty', icon: 'package', sortOrder: 2 },
    ],
    definitions: [
      { key: 'brand', groupKey: 'electrical', labelAr: 'الماركة', labelEn: 'Brand', controlType: 'searchable_select', dataType: 'string', allowedOperators: ['eq', 'in', 'contains'], defaultOperator: 'eq', isSearchable: true, options: [
        { value: 'elsewedy', labelAr: 'السويدي', labelEn: 'El Sewedy' },
        { value: 'schneider', labelAr: 'شنايدر', labelEn: 'Schneider Electric' },
        { value: 'abb', labelAr: 'ABB', labelEn: 'ABB' },
        { value: 'venus', labelAr: 'فينوس', labelEn: 'Venus' },
        { value: 'sanchee', labelAr: 'سانشي', labelEn: 'Sanchi' },
      ] },
      { key: 'item_type', groupKey: 'electrical', labelAr: 'نوع المنتج', labelEn: 'Item Type', controlType: 'multi_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: [
        { value: 'cables', labelAr: 'كابلات وأسلاك', labelEn: 'Cables & Wires' },
        { value: 'breakers', labelAr: 'قواطع ولوحات', labelEn: 'Breakers & Panels' },
        { value: 'switches', labelAr: 'مفاتيح وبرايز', labelEn: 'Switches & Sockets' },
        { value: 'lighting', labelAr: 'كشافات ولمبات', labelEn: 'Lighting' },
      ] },
      { key: 'voltage_v', groupKey: 'electrical', labelAr: 'الجهد الكهربائي', labelEn: 'Voltage', unitAr: 'فولت', unitEn: 'V', controlType: 'single_select', dataType: 'number', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: '12', labelAr: '12 فولت', labelEn: '12V' },
        { value: '24', labelAr: '24 فولت', labelEn: '24V' },
        { value: '220', labelAr: '220 فولت', labelEn: '220V' },
        { value: '380', labelAr: '380 فولت', labelEn: '380V' },
      ] },
      { key: 'power_w', groupKey: 'electrical', labelAr: 'القدرة', labelEn: 'Power', unitAr: 'وات', unitEn: 'W', controlType: 'number_range', dataType: 'number', allowedOperators: ['gte', 'lte', 'between'], defaultOperator: 'between', minValue: 1, maxValue: 50000, stepValue: 10 },
      { key: 'current_a', groupKey: 'electrical', labelAr: 'شدة التيار', labelEn: 'Current', unitAr: 'أمبير', unitEn: 'A', controlType: 'number_range', dataType: 'number', allowedOperators: ['gte', 'lte', 'between'], defaultOperator: 'between', minValue: 1, maxValue: 1000, stepValue: 5 },
      { key: 'unit_of_measure', groupKey: 'commercial', labelAr: 'وحدة التسعير', labelEn: 'Pricing Unit', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', uiConfig: { unitAwarePriceKey: true }, options: UNIT_OF_MEASURE_OPTIONS },
      { key: 'warranty_available', groupKey: 'commercial', labelAr: 'بضمان', labelEn: 'Warranty', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'wholesale_available', groupKey: 'commercial', labelAr: 'جملة متاح', labelEn: 'Wholesale', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
  {
    slug: 'bricks-blocks',
    groups: [{ key: 'specs', labelAr: 'مواصفات الطوب والبلوكات', labelEn: 'Bricks & Blocks Specs', icon: 'layers', sortOrder: 1 }],
    definitions: [
      { key: 'brick_type', groupKey: 'specs', labelAr: 'نوع الطوب', labelEn: 'Brick Type', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'red_clay', labelAr: 'طوب أحمر طفلي', labelEn: 'Red Clay Brick' },
        { value: 'cement', labelAr: 'طوب أسمنتي', labelEn: 'Cement Block' },
        { value: 'lightweight', labelAr: 'طوب خفيف عازل', labelEn: 'Lightweight Block' },
      ] },
      { key: 'unit_of_measure', groupKey: 'specs', labelAr: 'وحدة التسعير', labelEn: 'Pricing Unit', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', uiConfig: { unitAwarePriceKey: true }, options: UNIT_OF_MEASURE_OPTIONS },
      { key: 'delivery_available', groupKey: 'specs', labelAr: 'توصيل متاح', labelEn: 'Delivery Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
  {
    slug: 'plumbing-pipes',
    groups: [{ key: 'specs', labelAr: 'مواصفات السباكة والمواسير', labelEn: 'Plumbing & Pipes Specs', icon: 'layers', sortOrder: 1 }],
    definitions: [
      { key: 'brand', groupKey: 'specs', labelAr: 'الماركة', labelEn: 'Brand', controlType: 'text', dataType: 'string', allowedOperators: ['eq', 'contains'], defaultOperator: 'contains' },
      { key: 'pipe_material', groupKey: 'specs', labelAr: 'الخامة', labelEn: 'Pipe Material', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'ppr', labelAr: 'بولي بروبيلين (PPR)', labelEn: 'PPR' },
        { value: 'pvc', labelAr: 'PVC', labelEn: 'PVC' },
        { value: 'upvc', labelAr: 'UPVC', labelEn: 'UPVC' },
        { value: 'copper', labelAr: 'نحاس', labelEn: 'Copper' },
      ] },
      { key: 'unit_of_measure', groupKey: 'specs', labelAr: 'وحدة التسعير', labelEn: 'Pricing Unit', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', uiConfig: { unitAwarePriceKey: true }, options: UNIT_OF_MEASURE_OPTIONS },
      { key: 'warranty_available', groupKey: 'specs', labelAr: 'بضمان', labelEn: 'Warranty', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
  {
    slug: 'paints-coatings',
    groups: [{ key: 'specs', labelAr: 'مواصفات الدهانات والعوازل', labelEn: 'Paints & Coatings Specs', icon: 'palette', sortOrder: 1 }],
    definitions: [
      { key: 'brand', groupKey: 'specs', labelAr: 'الماركة', labelEn: 'Brand', controlType: 'text', dataType: 'string', allowedOperators: ['eq', 'contains'], defaultOperator: 'contains' },
      { key: 'finish_type', groupKey: 'specs', labelAr: 'نوع التشطيب', labelEn: 'Finish Type', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'matte', labelAr: 'مطفي', labelEn: 'Matte' },
        { value: 'semi_gloss', labelAr: 'نصف لامع', labelEn: 'Semi-Gloss' },
        { value: 'gloss', labelAr: 'لامع', labelEn: 'Gloss' },
        { value: 'waterproof', labelAr: 'عازل مائي / حراري', labelEn: 'Waterproof / Thermal' },
      ] },
      { key: 'color', groupKey: 'specs', labelAr: 'اللون', labelEn: 'Color', controlType: 'color_selector', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: COLOR_OPTIONS },
      { key: 'unit_of_measure', groupKey: 'specs', labelAr: 'وحدة التسعير', labelEn: 'Pricing Unit', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', uiConfig: { unitAwarePriceKey: true }, options: UNIT_OF_MEASURE_OPTIONS },
    ],
  },

  // =========================================================================
  // 4. APPLIANCES, FURNITURE & DECOR (Strictly Separated Branches!)
  // =========================================================================
  {
    slug: 'home-appliances',
    groups: [{ key: 'general', labelAr: 'مواصفات عامة', labelEn: 'General Specifications', icon: 'sliders', sortOrder: 1 }],
    definitions: [
      { key: 'brand', groupKey: 'general', labelAr: 'الماركة', labelEn: 'Brand', controlType: 'text', dataType: 'string', allowedOperators: ['eq', 'contains'], defaultOperator: 'contains' },
      { key: 'color', groupKey: 'general', labelAr: 'اللون', labelEn: 'Color', controlType: 'color_selector', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: COLOR_OPTIONS },
      { key: 'delivery_available', groupKey: 'general', labelAr: 'توصيل متاح', labelEn: 'Delivery Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
  {
    slug: 'electronics-appliances',
    groups: [{ key: 'appliance', labelAr: 'مواصفات الأجهزة الكهربائية', labelEn: 'Appliance Specifications', icon: 'cpu', sortOrder: 1 }],
    definitions: [
      { key: 'brand', groupKey: 'appliance', labelAr: 'الماركة', labelEn: 'Brand', controlType: 'searchable_select', dataType: 'string', allowedOperators: ['eq', 'in', 'contains'], defaultOperator: 'eq', isSearchable: true, options: [
        { value: 'samsung', labelAr: 'سامسونج', labelEn: 'Samsung' },
        { value: 'lg', labelAr: 'إل جي', labelEn: 'LG' },
        { value: 'sharp', labelAr: 'شارب', labelEn: 'Sharp' },
        { value: 'toshiba', labelAr: 'توشيبا', labelEn: 'Toshiba' },
        { value: 'fresh', labelAr: 'فريش', labelEn: 'Fresh' },
        { value: 'tornado', labelAr: 'تورنيدو', labelEn: 'Tornado' },
        { value: 'beko', labelAr: 'بيكو', labelEn: 'Beko' },
        { value: 'bosch', labelAr: 'بوش', labelEn: 'Bosch' },
      ] },
      { key: 'energy_efficiency', groupKey: 'appliance', labelAr: 'كفاءة الطاقة', labelEn: 'Energy Efficiency', controlType: 'multi_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: [
        { value: 'A+++', labelAr: 'A+++', labelEn: 'A+++' },
        { value: 'A++', labelAr: 'A++', labelEn: 'A++' },
        { value: 'A+', labelAr: 'A+', labelEn: 'A+' },
        { value: 'A', labelAr: 'A', labelEn: 'A' },
        { value: 'B', labelAr: 'B', labelEn: 'B' },
      ] },
      { key: 'color', groupKey: 'appliance', labelAr: 'اللون', labelEn: 'Color', controlType: 'color_selector', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: COLOR_OPTIONS },
      { key: 'warranty_years', groupKey: 'appliance', labelAr: 'سنوات الضمان', labelEn: 'Warranty (Years)', controlType: 'number_range', dataType: 'number', allowedOperators: ['gte', 'between'], defaultOperator: 'gte', minValue: 0, maxValue: 15, stepValue: 1 },
      { key: 'installation_available', groupKey: 'appliance', labelAr: 'تركيب متاح', labelEn: 'Installation Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'delivery_available', groupKey: 'appliance', labelAr: 'توصيل متاح', labelEn: 'Delivery Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
  {
    slug: 'refrigerators-freezers',
    groups: [{ key: 'fridge', labelAr: 'مواصفات الثلاجة / الفريزر', labelEn: 'Refrigerator Specs', icon: 'snowflake', sortOrder: 1 }],
    definitions: [
      { key: 'brand', groupKey: 'fridge', labelAr: 'الماركة', labelEn: 'Brand', controlType: 'searchable_select', dataType: 'string', allowedOperators: ['eq', 'in', 'contains'], defaultOperator: 'eq', isSearchable: true, options: [
        { value: 'sharp', labelAr: 'شارب', labelEn: 'Sharp' },
        { value: 'toshiba', labelAr: 'توشيبا', labelEn: 'Toshiba' },
        { value: 'samsung', labelAr: 'سامسونج', labelEn: 'Samsung' },
        { value: 'lg', labelAr: 'إل جي', labelEn: 'LG' },
        { value: 'fresh', labelAr: 'فريش', labelEn: 'Fresh' },
      ] },
      { key: 'capacity_liters', groupKey: 'fridge', labelAr: 'السعة اللترية', labelEn: 'Capacity', unitAr: 'لتر', unitEn: 'L', controlType: 'number_range', dataType: 'number', allowedOperators: ['gte', 'lte', 'between'], defaultOperator: 'between', minValue: 50, maxValue: 900, stepValue: 25 },
      { key: 'energy_efficiency', groupKey: 'fridge', labelAr: 'كفاءة الطاقة', labelEn: 'Energy Class', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'A+++', labelAr: 'A+++', labelEn: 'A+++' },
        { value: 'A++', labelAr: 'A++', labelEn: 'A++' },
        { value: 'A+', labelAr: 'A+', labelEn: 'A+' },
        { value: 'A', labelAr: 'A', labelEn: 'A' },
      ] },
      { key: 'color', groupKey: 'fridge', labelAr: 'اللون', labelEn: 'Color', controlType: 'color_selector', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: COLOR_OPTIONS },
      { key: 'warranty_years', groupKey: 'fridge', labelAr: 'سنوات الضمان', labelEn: 'Warranty (Years)', controlType: 'number', dataType: 'number', allowedOperators: ['gte', 'eq'], defaultOperator: 'gte', minValue: 0, maxValue: 15, stepValue: 1 },
      { key: 'delivery_available', groupKey: 'fridge', labelAr: 'توصيل متاح', labelEn: 'Delivery Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
  {
    slug: 'washing-machines',
    groups: [{ key: 'washer', labelAr: 'مواصفات الغسالة', labelEn: 'Washing Machine Specs', icon: 'sliders', sortOrder: 1 }],
    definitions: [
      { key: 'brand', groupKey: 'washer', labelAr: 'الماركة', labelEn: 'Brand', controlType: 'searchable_select', dataType: 'string', allowedOperators: ['eq', 'in', 'contains'], defaultOperator: 'eq', isSearchable: true, options: [
        { value: 'lg', labelAr: 'إل جي', labelEn: 'LG' },
        { value: 'samsung', labelAr: 'سامسونج', labelEn: 'Samsung' },
        { value: 'toshiba', labelAr: 'توشيبا', labelEn: 'Toshiba' },
        { value: 'zanussi', labelAr: 'زانوسي', labelEn: 'Zanussi' },
        { value: 'fresh', labelAr: 'فريش', labelEn: 'Fresh' },
      ] },
      { key: 'load_capacity_kg', groupKey: 'washer', labelAr: 'سعة التحميل', labelEn: 'Load Capacity', unitAr: 'كجم', unitEn: 'kg', controlType: 'number_range', dataType: 'number', allowedOperators: ['gte', 'lte', 'between'], defaultOperator: 'between', minValue: 5, maxValue: 20, stepValue: 1 },
      { key: 'loading_type', groupKey: 'washer', labelAr: 'نوع التحميل', labelEn: 'Loading Type', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'front', labelAr: 'تحميل أمامي (أوتوماتيك)', labelEn: 'Front Load' },
        { value: 'top', labelAr: 'تحميل علوي (فوق أوتوماتيك)', labelEn: 'Top Load' },
      ] },
      { key: 'energy_efficiency', groupKey: 'washer', labelAr: 'كفاءة الطاقة', labelEn: 'Energy Class', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'A+++', labelAr: 'A+++', labelEn: 'A+++' },
        { value: 'A++', labelAr: 'A++', labelEn: 'A++' },
        { value: 'A+', labelAr: 'A+', labelEn: 'A+' },
      ] },
      { key: 'installation_available', groupKey: 'washer', labelAr: 'تركيب متاح', labelEn: 'Installation Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
  {
    slug: 'tvs-audio',
    groups: [{ key: 'tv', labelAr: 'مواصفات الشاشة والصوت', labelEn: 'TV & Audio Specs', icon: 'tv', sortOrder: 1 }],
    definitions: [
      { key: 'brand', groupKey: 'tv', labelAr: 'الماركة', labelEn: 'Brand', controlType: 'text', dataType: 'string', allowedOperators: ['eq', 'contains'], defaultOperator: 'contains' },
      { key: 'screen_size_inches', groupKey: 'tv', labelAr: 'حجم الشاشة', labelEn: 'Screen Size', unitAr: 'بوصة', unitEn: 'inch', controlType: 'number_range', dataType: 'number', allowedOperators: ['gte', 'lte', 'between'], defaultOperator: 'between', minValue: 24, maxValue: 100, stepValue: 2 },
      { key: 'resolution', groupKey: 'tv', labelAr: 'دقة العرض', labelEn: 'Resolution', controlType: 'multi_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: [
        { value: 'HD', labelAr: 'HD', labelEn: 'HD' },
        { value: 'FHD', labelAr: 'Full HD', labelEn: 'Full HD' },
        { value: '4K', labelAr: '4K UHD', labelEn: '4K UHD' },
        { value: '8K', labelAr: '8K', labelEn: '8K' },
      ] },
      { key: 'smart_tv', groupKey: 'tv', labelAr: 'سمارت TV', labelEn: 'Smart TV', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
  {
    slug: 'cookers-ovens',
    groups: [{ key: 'cooker', labelAr: 'مواصفات البوتاجاز والفرن', labelEn: 'Cooker & Oven Specs', icon: 'flame', sortOrder: 1 }],
    definitions: [
      { key: 'brand', groupKey: 'cooker', labelAr: 'الماركة', labelEn: 'Brand', controlType: 'text', dataType: 'string', allowedOperators: ['eq', 'contains'], defaultOperator: 'contains' },
      { key: 'burners_count', groupKey: 'cooker', labelAr: 'عدد الشعلات', labelEn: 'Burners Count', controlType: 'single_select', dataType: 'number', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: '4', labelAr: '4 شعلة', labelEn: '4 Burners' },
        { value: '5', labelAr: '5 شعلة', labelEn: '5 Burners' },
        { value: '6', labelAr: '6 شعلة', labelEn: '6 Burners' },
      ] },
      { key: 'color', groupKey: 'cooker', labelAr: 'اللون', labelEn: 'Color', controlType: 'color_selector', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: COLOR_OPTIONS },
    ],
  },
  {
    slug: 'furniture',
    groups: [{ key: 'furniture', labelAr: 'مواصفات الأثاث', labelEn: 'Furniture Specifications', icon: 'sofa', sortOrder: 1 }],
    definitions: [
      { key: 'room_type', groupKey: 'furniture', labelAr: 'الغرفة', labelEn: 'Room Type', controlType: 'multi_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: [
        { value: 'living', labelAr: 'غرفة معيشة', labelEn: 'Living Room' },
        { value: 'bedroom', labelAr: 'غرفة نوم', labelEn: 'Bedroom' },
        { value: 'dining', labelAr: 'سفرة', labelEn: 'Dining Room' },
        { value: 'office', labelAr: 'مكتب', labelEn: 'Office' },
        { value: 'outdoor', labelAr: 'حدائق وخارجي', labelEn: 'Outdoor' },
        { value: 'kids', labelAr: 'غرف أطفال', labelEn: 'Kids Room' },
      ] },
      { key: 'material', groupKey: 'furniture', labelAr: 'الخامة', labelEn: 'Material', controlType: 'multi_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: [
        { value: 'wood', labelAr: 'خشب زان / طبيعي', labelEn: 'Solid Wood' },
        { value: 'mdf', labelAr: 'خشب MDF', labelEn: 'MDF' },
        { value: 'metal', labelAr: 'معدن', labelEn: 'Metal' },
        { value: 'fabric', labelAr: 'قماش / كتان', labelEn: 'Fabric' },
        { value: 'leather', labelAr: 'جلد', labelEn: 'Leather' },
        { value: 'marble', labelAr: 'رخام', labelEn: 'Marble' },
      ] },
      { key: 'style', groupKey: 'furniture', labelAr: 'الستايل', labelEn: 'Style', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'modern', labelAr: 'مودرن', labelEn: 'Modern' },
        { value: 'classic', labelAr: 'كلاسيك', labelEn: 'Classic' },
        { value: 'neo_classic', labelAr: 'نيو كلاسيك', labelEn: 'Neo-Classic' },
        { value: 'minimalist', labelAr: 'مينيمال', labelEn: 'Minimalist' },
      ] },
      { key: 'color', groupKey: 'furniture', labelAr: 'اللون', labelEn: 'Color', controlType: 'color_selector', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: COLOR_OPTIONS },
      { key: 'pieces_count', groupKey: 'furniture', labelAr: 'عدد القطع', labelEn: 'Number of Pieces', controlType: 'number_range', dataType: 'number', allowedOperators: ['eq', 'gte', 'between'], defaultOperator: 'between', minValue: 1, maxValue: 20, stepValue: 1 },
      { key: 'custom_made', groupKey: 'furniture', labelAr: 'تفصيل حسب الطلب', labelEn: 'Custom-Made Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
  {
    slug: 'home-decor',
    groups: [{ key: 'decor', labelAr: 'مواصفات الديكور', labelEn: 'Decor Specifications', icon: 'sparkles', sortOrder: 1 }],
    definitions: [
      { key: 'style', groupKey: 'decor', labelAr: 'الستايل', labelEn: 'Style', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'modern', labelAr: 'مودرن', labelEn: 'Modern' },
        { value: 'boho', labelAr: 'بوهو', labelEn: 'Boho' },
        { value: 'classic', labelAr: 'كلاسيك', labelEn: 'Classic' },
        { value: 'islamic', labelAr: 'إسلامي / شرقي', labelEn: 'Oriental' },
      ] },
      { key: 'material', groupKey: 'decor', labelAr: 'الخامة', labelEn: 'Material', controlType: 'multi_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: [
        { value: 'wood', labelAr: 'خشب', labelEn: 'Wood' },
        { value: 'metal', labelAr: 'معدن', labelEn: 'Metal' },
        { value: 'glass', labelAr: 'زجاج / كريستال', labelEn: 'Glass / Crystal' },
        { value: 'ceramic', labelAr: 'سيراميك / بورسلين', labelEn: 'Ceramic' },
        { value: 'fabric', labelAr: 'قماش', labelEn: 'Fabric' },
      ] },
      { key: 'color', groupKey: 'decor', labelAr: 'اللون', labelEn: 'Color', controlType: 'color_selector', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: COLOR_OPTIONS },
      { key: 'indoor_outdoor', groupKey: 'decor', labelAr: 'داخلي / خارجي', labelEn: 'Indoor / Outdoor', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'indoor', labelAr: 'داخلي', labelEn: 'Indoor' },
        { value: 'outdoor', labelAr: 'خارجي', labelEn: 'Outdoor' },
        { value: 'both', labelAr: 'داخلي وخارجي', labelEn: 'Both' },
      ] },
      { key: 'handmade', groupKey: 'decor', labelAr: 'صناعة يدوية', labelEn: 'Handmade', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },

  // =========================================================================
  // 5. FASHION & ACCESSORIES (Clothing / Shoes / Accessories + Size Systems)
  // =========================================================================
  {
    slug: 'fashion',
    groups: [{ key: 'fashion', labelAr: 'مواصفات الأزياء', labelEn: 'Fashion Details', icon: 'shirt', sortOrder: 1 }],
    definitions: [
      { key: 'fashion_type', groupKey: 'fashion', labelAr: 'النوع', labelEn: 'Fashion Type', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'clothing', labelAr: 'ملابس', labelEn: 'Clothing' },
        { value: 'shoes', labelAr: 'أحذية', labelEn: 'Shoes' },
        { value: 'accessories', labelAr: 'إكسسوارات وساعات', labelEn: 'Accessories' },
      ] },
      { key: 'gender', groupKey: 'fashion', labelAr: 'الفئة', labelEn: 'Target Audience', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'men', labelAr: 'رجالي', labelEn: 'Men' },
        { value: 'women', labelAr: 'حريمي', labelEn: 'Women' },
        { value: 'kids', labelAr: 'أطفال', labelEn: 'Kids' },
        { value: 'unisex', labelAr: 'للجنسين', labelEn: 'Unisex' },
      ] },
      { key: 'brand', groupKey: 'fashion', labelAr: 'الماركة', labelEn: 'Brand', controlType: 'text', dataType: 'string', allowedOperators: ['eq', 'contains'], defaultOperator: 'contains' },
      { key: 'size_system', groupKey: 'fashion', labelAr: 'نظام المقاسات', labelEn: 'Size System', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'INTL', labelAr: 'دولي (S/M/L/XL)', labelEn: 'International (S-XXL)' },
        { value: 'EU', labelAr: 'أوروبي (EU)', labelEn: 'European (EU)' },
        { value: 'US', labelAr: 'أمريكي (US)', labelEn: 'US' },
        { value: 'UK', labelAr: 'بريطاني (UK)', labelEn: 'UK' },
      ] },
      {
        key: 'size',
        groupKey: 'fashion',
        labelAr: 'المقاس',
        labelEn: 'Clothing Size',
        controlType: 'size_selector',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'in',
        isMultiSelect: true,
        options: [
          { value: 'XS', labelAr: 'XS', labelEn: 'XS' },
          { value: 'S', labelAr: 'S', labelEn: 'S' },
          { value: 'M', labelAr: 'M', labelEn: 'M' },
          { value: 'L', labelAr: 'L', labelEn: 'L' },
          { value: 'XL', labelAr: 'XL', labelEn: 'XL' },
          { value: 'XXL', labelAr: 'XXL', labelEn: 'XXL' },
          { value: '3XL', labelAr: '3XL', labelEn: '3XL' },
        ],
        conditions: [{ dependsOnKey: 'fashion_type', operator: 'neq', expectedValue: 'shoes', action: 'show' }],
      },
      {
        key: 'shoe_size',
        groupKey: 'fashion',
        labelAr: 'مقاس الحذاء',
        labelEn: 'Shoe Size',
        controlType: 'size_selector',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'in',
        isMultiSelect: true,
        options: ['36', '37', '38', '39', '40', '41', '42', '43', '44', '45', '46'].map((s) => ({ value: s, labelAr: s, labelEn: s })),
        conditions: [{ dependsOnKey: 'fashion_type', operator: 'eq', expectedValue: 'shoes', action: 'show' }],
      },
      { key: 'color', groupKey: 'fashion', labelAr: 'اللون', labelEn: 'Color', controlType: 'color_selector', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: COLOR_OPTIONS },
    ],
  },
  {
    slug: 'mens-clothing',
    groups: [{ key: 'clothing', labelAr: 'مواصفات الملابس الرجالية', labelEn: "Men's Clothing Specs", icon: 'shirt', sortOrder: 1 }],
    definitions: [
      { key: 'clothing_type', groupKey: 'clothing', labelAr: 'النوع', labelEn: 'Clothing Type', controlType: 'multi_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: [
        { value: 'tshirt', labelAr: 'تيشيرت', labelEn: 'T-Shirt' },
        { value: 'shirt', labelAr: 'قميص', labelEn: 'Shirt' },
        { value: 'pants', labelAr: 'بنطلون', labelEn: 'Pants / Jeans' },
        { value: 'jacket', labelAr: 'جاكيت / هودي', labelEn: 'Jacket / Hoodie' },
        { value: 'suit', labelAr: 'بدلة', labelEn: 'Suit' },
        { value: 'sportswear', labelAr: 'ملابس رياضية', labelEn: 'Sportswear' },
      ] },
      { key: 'brand', groupKey: 'clothing', labelAr: 'الماركة', labelEn: 'Brand', controlType: 'text', dataType: 'string', allowedOperators: ['eq', 'contains'], defaultOperator: 'contains' },
      { key: 'size_system', groupKey: 'clothing', labelAr: 'نظام المقاس', labelEn: 'Size System', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq'], defaultOperator: 'eq', options: [
        { value: 'INTL', labelAr: 'دولي (S-3XL)', labelEn: 'INTL' },
        { value: 'EU', labelAr: 'أوروبي (EU)', labelEn: 'EU' },
        { value: 'US', labelAr: 'أمريكي (US)', labelEn: 'US' },
      ] },
      { key: 'size', groupKey: 'clothing', labelAr: 'المقاس', labelEn: 'Size', controlType: 'size_selector', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: ['S', 'M', 'L', 'XL', 'XXL', '3XL'].map((s) => ({ value: s, labelAr: s, labelEn: s })) },
      { key: 'color', groupKey: 'clothing', labelAr: 'اللون', labelEn: 'Color', controlType: 'color_selector', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: COLOR_OPTIONS },
      { key: 'material', groupKey: 'clothing', labelAr: 'الخامة', labelEn: 'Material', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'cotton', labelAr: 'قطن', labelEn: 'Cotton' },
        { value: 'linen', labelAr: 'كتان', labelEn: 'Linen' },
        { value: 'denim', labelAr: 'جينز', labelEn: 'Denim' },
        { value: 'wool', labelAr: 'صوف', labelEn: 'Wool' },
        { value: 'polyester', labelAr: 'بوليستر', labelEn: 'Polyester' },
      ] },
      { key: 'season', groupKey: 'clothing', labelAr: 'الموسم', labelEn: 'Season', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'summer', labelAr: 'صيفي', labelEn: 'Summer' },
        { value: 'winter', labelAr: 'شتوي', labelEn: 'Winter' },
        { value: 'all_season', labelAr: 'طوال العام', labelEn: 'All Season' },
      ] },
      { key: 'fit', groupKey: 'clothing', labelAr: 'القصة / المقاس', labelEn: 'Fit', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'slim', labelAr: 'سليم فيت', labelEn: 'Slim Fit' },
        { value: 'regular', labelAr: 'عادي', labelEn: 'Regular' },
        { value: 'oversized', labelAr: 'أوفر سايز', labelEn: 'Oversized' },
      ] },
    ],
  },
  {
    slug: 'womens-clothing',
    groups: [{ key: 'clothing', labelAr: 'مواصفات الملابس الحريمية', labelEn: "Women's Clothing Specs", icon: 'shirt', sortOrder: 1 }],
    definitions: [
      { key: 'clothing_type', groupKey: 'clothing', labelAr: 'النوع', labelEn: 'Clothing Type', controlType: 'multi_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: [
        { value: 'dress', labelAr: 'فستان', labelEn: 'Dress' },
        { value: 'abaya', labelAr: 'عباية / دريس', labelEn: 'Abaya' },
        { value: 'blouse', labelAr: 'بلوزة / توب', labelEn: 'Blouse / Top' },
        { value: 'pants', labelAr: 'بنطلون', labelEn: 'Pants' },
        { value: 'jacket', labelAr: 'جاكيت / معطف', labelEn: 'Jacket / Coat' },
      ] },
      { key: 'brand', groupKey: 'clothing', labelAr: 'الماركة', labelEn: 'Brand', controlType: 'text', dataType: 'string', allowedOperators: ['eq', 'contains'], defaultOperator: 'contains' },
      { key: 'size', groupKey: 'clothing', labelAr: 'المقاس', labelEn: 'Size', controlType: 'size_selector', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: ['XS', 'S', 'M', 'L', 'XL', 'XXL'].map((s) => ({ value: s, labelAr: s, labelEn: s })) },
      { key: 'color', groupKey: 'clothing', labelAr: 'اللون', labelEn: 'Color', controlType: 'color_selector', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: COLOR_OPTIONS },
      { key: 'season', groupKey: 'clothing', labelAr: 'الموسم', labelEn: 'Season', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'summer', labelAr: 'صيفي', labelEn: 'Summer' },
        { value: 'winter', labelAr: 'شتوي', labelEn: 'Winter' },
        { value: 'all_season', labelAr: 'طوال العام', labelEn: 'All Season' },
      ] },
    ],
  },
  {
    slug: 'kids-clothing',
    groups: [{ key: 'kids', labelAr: 'مواصفات ملابس الأطفال', labelEn: 'Kids Clothing Specs', icon: 'shirt', sortOrder: 1 }],
    definitions: [
      { key: 'age_group', groupKey: 'kids', labelAr: 'الفئة العمرية', labelEn: 'Age Group', controlType: 'multi_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: [
        { value: '0-2', labelAr: 'حديثي الولادة (0-2 سنة)', labelEn: '0–2 Years' },
        { value: '3-5', labelAr: '3–5 سنوات', labelEn: '3–5 Years' },
        { value: '6-9', labelAr: '6–9 سنوات', labelEn: '6–9 Years' },
        { value: '10-14', labelAr: '10–14 سنة', labelEn: '10–14 Years' },
      ] },
      { key: 'gender', groupKey: 'kids', labelAr: 'النوع', labelEn: 'Gender', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'boys', labelAr: 'أولادي', labelEn: 'Boys' },
        { value: 'girls', labelAr: 'بناتي', labelEn: 'Girls' },
        { value: 'unisex', labelAr: 'للجنسين', labelEn: 'Unisex' },
      ] },
      { key: 'color', groupKey: 'kids', labelAr: 'اللون', labelEn: 'Color', controlType: 'color_selector', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: COLOR_OPTIONS },
    ],
  },
  {
    slug: 'shoes-footwear',
    groups: [{ key: 'shoes', labelAr: 'مواصفات الأحذية والحقائب', labelEn: 'Shoes & Footwear Specs', icon: 'footprints', sortOrder: 1 }],
    definitions: [
      { key: 'shoe_type', groupKey: 'shoes', labelAr: 'النوع', labelEn: 'Shoe Type', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'sneakers', labelAr: 'كوتشي / رياضي', labelEn: 'Sneakers' },
        { value: 'formal', labelAr: 'كلاسيك / رسمي', labelEn: 'Formal' },
        { value: 'boots', labelAr: 'بوت', labelEn: 'Boots' },
        { value: 'sandals', labelAr: 'صندل', labelEn: 'Sandals' },
        { value: 'bags', labelAr: 'حقائب', labelEn: 'Bags' },
      ] },
      { key: 'size_system', groupKey: 'shoes', labelAr: 'نظام المقاس', labelEn: 'Size System', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq'], defaultOperator: 'eq', options: [
        { value: 'EU', labelAr: 'أوروبي (EU)', labelEn: 'EU' },
        { value: 'US', labelAr: 'أمريكي (US)', labelEn: 'US' },
        { value: 'UK', labelAr: 'بريطاني (UK)', labelEn: 'UK' },
      ] },
      {
        key: 'shoe_size',
        groupKey: 'shoes',
        labelAr: 'مقاس الحذاء',
        labelEn: 'Shoe Size',
        controlType: 'size_selector',
        dataType: 'string',
        allowedOperators: ['eq', 'in'],
        defaultOperator: 'in',
        isMultiSelect: true,
        options: ['36', '37', '38', '39', '40', '41', '42', '43', '44', '45', '46'].map((s) => ({ value: s, labelAr: s, labelEn: s })),
        conditions: [{ dependsOnKey: 'shoe_type', operator: 'neq', expectedValue: 'bags', action: 'show' }],
      },
      { key: 'color', groupKey: 'shoes', labelAr: 'اللون', labelEn: 'Color', controlType: 'color_selector', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: COLOR_OPTIONS },
      { key: 'material', groupKey: 'shoes', labelAr: 'الخامة', labelEn: 'Material', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'leather', labelAr: 'جلد طبيعي', labelEn: 'Genuine Leather' },
        { value: 'synthetic', labelAr: 'جلد صناعي', labelEn: 'Synthetic' },
        { value: 'mesh', labelAr: 'قماش / ميش', labelEn: 'Mesh / Fabric' },
      ] },
    ],
  },
  {
    slug: 'watches-accessories',
    groups: [{ key: 'acc', labelAr: 'مواصفات الساعات والإكسسوارات', labelEn: 'Watches & Accessories Specs', icon: 'watch', sortOrder: 1 }],
    definitions: [
      { key: 'item_type', groupKey: 'acc', labelAr: 'نوع الإكسسوار', labelEn: 'Accessory Type', controlType: 'multi_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: [
        { value: 'watch', labelAr: 'ساعة', labelEn: 'Watch' },
        { value: 'sunglasses', labelAr: 'نظارة شمس', labelEn: 'Sunglasses' },
        { value: 'jewelry', labelAr: 'مجوهرات / فضة', labelEn: 'Jewelry' },
        { value: 'belt', labelAr: 'حزام', labelEn: 'Belt' },
        { value: 'wallet', labelAr: 'محفظة', labelEn: 'Wallet' },
      ] },
      { key: 'brand', groupKey: 'acc', labelAr: 'الماركة', labelEn: 'Brand', controlType: 'text', dataType: 'string', allowedOperators: ['eq', 'contains'], defaultOperator: 'contains' },
      { key: 'color', groupKey: 'acc', labelAr: 'اللون', labelEn: 'Color', controlType: 'color_selector', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: COLOR_OPTIONS },
    ],
  },

  // =========================================================================
  // 6. SERVICES & ENGINEERING
  // =========================================================================
  {
    slug: 'services',
    groups: [
      { key: 'service', labelAr: 'تفاصيل الخدمة', labelEn: 'Service Details', icon: 'wrench', sortOrder: 1 },
      { key: 'pricing', labelAr: 'نظام التسعير', labelEn: 'Pricing Model', icon: 'credit_card', sortOrder: 2 },
      { key: 'provider', labelAr: 'مقدم الخدمة', labelEn: 'Provider Profile', icon: 'award', sortOrder: 3 },
    ],
    definitions: [
      { key: 'service_type', groupKey: 'service', labelAr: 'نوع الخدمة', labelEn: 'Service Type', controlType: 'multi_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: [
        { value: 'engineering', labelAr: 'استشارات وتصميم هندسي', labelEn: 'Engineering & Design' },
        { value: 'maintenance', labelAr: 'صيانة وإصلاح', labelEn: 'Maintenance & Repair' },
        { value: 'installation', labelAr: 'تركيب وتأسيس', labelEn: 'Installation' },
        { value: 'finishing', labelAr: 'تشطيبات ومقاولات', labelEn: 'Finishing & Contracting' },
        { value: 'moving', labelAr: 'نقل وشحن', labelEn: 'Moving & Logistics' },
      ] },
      { key: 'service_mode', groupKey: 'service', labelAr: 'طريقة تقديم الخدمة', labelEn: 'Service Mode', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'on_site', labelAr: 'في الموقع / منزلي', labelEn: 'On-Site' },
        { value: 'remote', labelAr: 'عن بُعد / أونلاين', labelEn: 'Remote' },
        { value: 'both', labelAr: 'في الموقع أو عن بُعد', labelEn: 'On-Site & Remote' },
      ] },
      { key: 'emergency_service', groupKey: 'service', labelAr: 'خدمة طوارئ 24 ساعة', labelEn: '24/7 Emergency Service', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'appointment_available', groupKey: 'service', labelAr: 'حجز موعد مسبق', labelEn: 'Appointment Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'warranty_available', groupKey: 'service', labelAr: 'ضمان على الخدمة', labelEn: 'Service Warranty', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'pricing_model', groupKey: 'pricing', labelAr: 'نوع التسعير', labelEn: 'Pricing Type', controlType: 'multi_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: [
        { value: 'fixed', labelAr: 'سعر ثابت', labelEn: 'Fixed Price' },
        { value: 'starting_from', labelAr: 'يبدأ من', labelEn: 'Starting Price' },
        { value: 'hourly', labelAr: 'بالساعة', labelEn: 'Hourly Rate' },
        { value: 'daily', labelAr: 'باليوم', labelEn: 'Daily Rate' },
        { value: 'per_project', labelAr: 'بالمشروع / المتر', labelEn: 'Per Project / m²' },
        { value: 'negotiable', labelAr: 'بعد المعاينة', labelEn: 'Negotiable' },
      ] },
      { key: 'provider_type', groupKey: 'provider', labelAr: 'نوع مقدم الخدمة', labelEn: 'Provider Type', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'individual', labelAr: 'فني / مستقل', labelEn: 'Individual Technician' },
        { value: 'company', labelAr: 'شركة صيانة / مقاولات', labelEn: 'Company' },
        { value: 'engineering_office', labelAr: 'مكتب هندسي', labelEn: 'Engineering Office' },
      ] },
      { key: 'experience_years', groupKey: 'provider', labelAr: 'سنوات الخبرة', labelEn: 'Experience Years', unitAr: 'سنة', unitEn: 'yrs', controlType: 'number_range', dataType: 'number', allowedOperators: ['gte', 'between'], defaultOperator: 'gte', minValue: 0, maxValue: 40, stepValue: 1, isSortable: true },
      { key: 'portfolio_available', groupKey: 'provider', labelAr: 'سابقة أعمال متاحة', labelEn: 'Portfolio Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
  {
    slug: 'ac-maintenance',
    groups: [{ key: 'ac', labelAr: 'خدمات التكييف', labelEn: 'AC Service Specs', icon: 'wind', sortOrder: 1 }],
    definitions: [
      { key: 'service_type', groupKey: 'ac', labelAr: 'الخدمة المطلوبة', labelEn: 'Service Type', controlType: 'multi_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: [
        { value: 'installation', labelAr: 'فك وتركيب', labelEn: 'Installation' },
        { value: 'repair', labelAr: 'صيانة أعطال', labelEn: 'Repair' },
        { value: 'cleaning', labelAr: 'غسيل وتنظيف', labelEn: 'Cleaning' },
        { value: 'freon_refill', labelAr: 'شحن فريون', labelEn: 'Freon Refill' },
      ] },
      { key: 'pricing_model', groupKey: 'ac', labelAr: 'نظام التسعير', labelEn: 'Pricing Model', controlType: 'single_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'eq', options: [
        { value: 'fixed', labelAr: 'سعر ثابت', labelEn: 'Fixed' },
        { value: 'starting_from', labelAr: 'يبدأ من', labelEn: 'Starting From' },
        { value: 'negotiable', labelAr: 'بعد المعاينة', labelEn: 'After Inspection' },
      ] },
      { key: 'experience_years', groupKey: 'ac', labelAr: 'سنوات الخبرة', labelEn: 'Experience Years', controlType: 'number_range', dataType: 'number', allowedOperators: ['gte', 'between'], defaultOperator: 'gte', minValue: 1, maxValue: 35, stepValue: 1, isSortable: true },
      { key: 'emergency_service', groupKey: 'ac', labelAr: 'طوارئ فورية', labelEn: 'Emergency Service', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'warranty_available', groupKey: 'ac', labelAr: 'ضمان على الصيانة', labelEn: 'Warranty', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
  {
    slug: 'interior-design-finishing',
    groups: [{ key: 'finishing', labelAr: 'التشطيبات والتصميم الهندسي', labelEn: 'Interior & Finishing Specs', icon: 'compass', sortOrder: 1 }],
    definitions: [
      { key: 'package_type', groupKey: 'finishing', labelAr: 'نوع الباقة', labelEn: 'Package Type', controlType: 'multi_select', dataType: 'string', allowedOperators: ['eq', 'in'], defaultOperator: 'in', isMultiSelect: true, options: [
        { value: 'turnkey', labelAr: 'تسليم مفتاح', labelEn: 'Turnkey' },
        { value: 'design_only', labelAr: 'تصميم 3D فقط', labelEn: '3D Design Only' },
        { value: 'supervision', labelAr: 'إشراف هندسي', labelEn: 'Engineering Supervision' },
        { value: 'partial', labelAr: 'تشطيب جزئي', labelEn: 'Partial Finishing' },
      ] },
      { key: 'meter_price_start', groupKey: 'finishing', labelAr: 'سعر المتر يبدأ من', labelEn: 'Starting Price / m²', unitAr: 'ج.م/م²', unitEn: 'EGP/m²', controlType: 'number_range', dataType: 'number', allowedOperators: ['lte', 'gte', 'between'], defaultOperator: 'between', minValue: 500, maxValue: 25000, stepValue: 250 },
      { key: 'experience_years', groupKey: 'finishing', labelAr: 'سنوات الخبرة', labelEn: 'Experience Years', controlType: 'number_range', dataType: 'number', allowedOperators: ['gte', 'between'], defaultOperator: 'gte', minValue: 1, maxValue: 40, stepValue: 1, isSortable: true },
      { key: 'portfolio_available', groupKey: 'finishing', labelAr: 'سابقة أعمال', labelEn: 'Portfolio Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'warranty_available', groupKey: 'finishing', labelAr: 'ضمان هندسي', labelEn: 'Warranty', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
  {
    slug: 'moving-transport',
    groups: [{ key: 'moving', labelAr: 'خدمات النقل والعفش', labelEn: 'Moving & Transport Specs', icon: 'truck', sortOrder: 1 }],
    definitions: [
      { key: 'has_winch', groupKey: 'moving', labelAr: 'متوفر ونش رفع', labelEn: 'Winch Available', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'packing_included', groupKey: 'moving', labelAr: 'شامل التغليف', labelEn: 'Packing Included', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
      { key: 'emergency_service', groupKey: 'moving', labelAr: 'نقل فوري نفس اليوم', labelEn: 'Same-Day Service', controlType: 'boolean', dataType: 'boolean', allowedOperators: ['bool', 'eq'], defaultOperator: 'bool' },
    ],
  },
];

async function seedCategoryFilters() {
  console.log('Seeding advanced category filter definitions...');
  let categoriesSeeded = 0;
  let definitionsSeeded = 0;

  for (const seed of SEEDS) {
    const category = await prisma.category.findUnique({
      where: { slug: seed.slug },
      include: { fields: true },
    });

    if (!category) {
      console.warn(`Skipping unknown category slug: ${seed.slug}`);
      continue;
    }

    const fieldByKey = new Map(category.fields.map((f) => [f.fieldKey, f]));
    const groupIdByKey = new Map<string, string>();

    for (const grp of seed.groups) {
      const upsertedGroup = await prisma.filterGroup.upsert({
        where: {
          uq_filter_group_cat_key: {
            categoryId: category.id,
            key: grp.key,
          },
        },
        update: {
          labelAr: grp.labelAr,
          labelEn: grp.labelEn,
          icon: grp.icon,
          sortOrder: grp.sortOrder,
          isExpandedByDefault: grp.isExpandedByDefault ?? true,
          isActive: true,
        },
        create: {
          categoryId: category.id,
          key: grp.key,
          labelAr: grp.labelAr,
          labelEn: grp.labelEn,
          icon: grp.icon,
          sortOrder: grp.sortOrder,
          isExpandedByDefault: grp.isExpandedByDefault ?? true,
          isActive: true,
        },
      });
      groupIdByKey.set(grp.key, upsertedGroup.id);
    }

    let sortOrder = 1;
    for (const def of seed.definitions) {
      const existingField = fieldByKey.get(def.key);
      const defRow = await prisma.categoryFilterDefinition.upsert({
        where: {
          uq_cat_filter_def_key: {
            categoryId: category.id,
            key: def.key,
          },
        },
        update: {
          groupId: groupIdByKey.get(def.groupKey) ?? null,
          categoryFieldId: existingField?.id ?? null,
          labelAr: def.labelAr,
          labelEn: def.labelEn,
          descriptionAr: def.descriptionAr ?? null,
          descriptionEn: def.descriptionEn ?? null,
          unitAr: def.unitAr ?? null,
          unitEn: def.unitEn ?? null,
          controlType: def.controlType,
          dataType: def.dataType,
          allowedOperators: def.allowedOperators,
          defaultOperator: def.defaultOperator,
          minValue: def.minValue !== undefined ? new Prisma.Decimal(def.minValue) : null,
          maxValue: def.maxValue !== undefined ? new Prisma.Decimal(def.maxValue) : null,
          stepValue: def.stepValue !== undefined ? new Prisma.Decimal(def.stepValue) : null,
          uiConfig: (def.uiConfig ?? {}) as Prisma.InputJsonValue,
          isRequired: def.isRequired ?? false,
          isMultiSelect: def.isMultiSelect ?? false,
          isSearchable: def.isSearchable ?? false,
          isSortable: def.isSortable ?? false,
          isVisible: true,
          isFilterable: true,
          isActive: true,
          sortOrder: sortOrder++,
        },
        create: {
          categoryId: category.id,
          groupId: groupIdByKey.get(def.groupKey) ?? null,
          categoryFieldId: existingField?.id ?? null,
          key: def.key,
          labelAr: def.labelAr,
          labelEn: def.labelEn,
          descriptionAr: def.descriptionAr ?? null,
          descriptionEn: def.descriptionEn ?? null,
          unitAr: def.unitAr ?? null,
          unitEn: def.unitEn ?? null,
          controlType: def.controlType,
          dataType: def.dataType,
          allowedOperators: def.allowedOperators,
          defaultOperator: def.defaultOperator,
          minValue: def.minValue !== undefined ? new Prisma.Decimal(def.minValue) : null,
          maxValue: def.maxValue !== undefined ? new Prisma.Decimal(def.maxValue) : null,
          stepValue: def.stepValue !== undefined ? new Prisma.Decimal(def.stepValue) : null,
          uiConfig: (def.uiConfig ?? {}) as Prisma.InputJsonValue,
          isRequired: def.isRequired ?? false,
          isMultiSelect: def.isMultiSelect ?? false,
          isSearchable: def.isSearchable ?? false,
          isSortable: def.isSortable ?? false,
          isVisible: true,
          isFilterable: true,
          isActive: true,
          sortOrder: sortOrder - 1,
        },
      });
      definitionsSeeded++;

      if (def.options && def.options.length > 0) {
        let optOrder = 1;
        for (const opt of def.options) {
          await prisma.filterOption.upsert({
            where: {
              uq_filter_option_def_val: {
                filterDefinitionId: defRow.id,
                value: opt.value,
              },
            },
            update: {
              labelAr: opt.labelAr,
              labelEn: opt.labelEn,
              parentOptionValue: opt.parentOptionValue ?? null,
              colorHex: opt.colorHex ?? null,
              sortOrder: optOrder++,
              isActive: true,
            },
            create: {
              filterDefinitionId: defRow.id,
              value: opt.value,
              labelAr: opt.labelAr,
              labelEn: opt.labelEn,
              parentOptionValue: opt.parentOptionValue ?? null,
              colorHex: opt.colorHex ?? null,
              sortOrder: optOrder - 1,
              isActive: true,
            },
          });
        }
      }

      if (def.conditions) {
        await prisma.filterCondition.deleteMany({
          where: { targetFilterId: defRow.id },
        });
        for (const cond of def.conditions) {
          await prisma.filterCondition.create({
            data: {
              targetFilterId: defRow.id,
              dependsOnKey: cond.dependsOnKey,
              operator: cond.operator,
              expectedValue: cond.expectedValue as Prisma.InputJsonValue,
              logicGroup: cond.logicGroup ?? 'AND',
              action: cond.action ?? 'show',
              isActive: true,
            },
          });
        }
      }
    }

    // Publish initial v1 snapshot if none exists
    const existingPublished = await prisma.filterConfigurationVersion.findFirst({
      where: { categoryId: category.id, status: 'published' },
    });
    if (!existingPublished) {
      const fullGroups = await prisma.filterGroup.findMany({
        where: { categoryId: category.id, isActive: true },
        orderBy: { sortOrder: 'asc' },
      });
      const fullDefs = await prisma.categoryFilterDefinition.findMany({
        where: { categoryId: category.id, isActive: true },
        orderBy: { sortOrder: 'asc' },
        include: {
          options: { where: { isActive: true }, orderBy: { sortOrder: 'asc' } },
          conditions: { where: { isActive: true } },
        },
      });
      await prisma.filterConfigurationVersion.create({
        data: {
          categoryId: category.id,
          versionNumber: 1,
          status: 'published',
          changeSummary: 'Initial seeded category filter configuration',
          publishedAt: new Date(),
          snapshot: {
            categoryId: category.id,
            categorySlug: category.slug,
            groups: fullGroups,
            definitions: fullDefs,
          } as unknown as Prisma.InputJsonValue,
        },
      });
    }

    categoriesSeeded++;
  }

  console.log(`Seeded ${categoriesSeeded} categories and ${definitionsSeeded} filter definitions.`);
}

async function backfillListingAttributes() {
  console.log('Backfilling normalized listing_attributes from existing listings.attributes...');
  const listings = await prisma.listing.findMany({
    where: { deletedAt: null },
    select: { id: true, attributes: true },
  });

  let rowsUpserted = 0;
  for (const listing of listings) {
    const attrs = listing.attributes;
    if (!attrs || typeof attrs !== 'object' || Array.isArray(attrs)) continue;

    for (const [rawKey, rawVal] of Object.entries(attrs as Record<string, unknown>)) {
      if (rawVal === null || rawVal === undefined || rawVal === '') continue;
      const key = rawKey.trim().slice(0, 64);
      if (!/^[a-zA-Z0-9_]+$/.test(key)) continue;

      let valueText: string | null = null;
      let valueNumber: Prisma.Decimal | null = null;
      let valueBoolean: boolean | null = null;
      let valueArray: string[] = [];

      if (typeof rawVal === 'boolean') {
        valueBoolean = rawVal;
        valueText = String(rawVal);
      } else if (typeof rawVal === 'number' && Number.isFinite(rawVal)) {
        valueNumber = new Prisma.Decimal(rawVal);
        valueText = String(rawVal);
      } else if (Array.isArray(rawVal)) {
        valueArray = rawVal.map((v) => String(v).trim()).filter(Boolean);
        valueText = valueArray.join(',').slice(0, 255);
      } else if (typeof rawVal === 'string') {
        const trimmed = rawVal.trim();
        valueText = trimmed.slice(0, 255);
        if (trimmed !== '' && !Number.isNaN(Number(trimmed)) && /^-?\d+(\.\d+)?$/.test(trimmed)) {
          valueNumber = new Prisma.Decimal(trimmed);
        }
      } else {
        continue;
      }

      await prisma.listingAttribute.upsert({
        where: {
          uq_listing_attr_key: {
            listingId: listing.id,
            attributeKey: key,
          },
        },
        update: {
          valueText,
          valueNumber,
          valueBoolean,
          valueArray,
        },
        create: {
          listingId: listing.id,
          attributeKey: key,
          valueText,
          valueNumber,
          valueBoolean,
          valueArray,
        },
      });
      rowsUpserted++;
    }
  }
  console.log(`Backfilled ${rowsUpserted} normalized listing_attributes across ${listings.length} listings.`);
}

async function main() {
  await seedCategoryFilters();
  await backfillListingAttributes();
}

main()
  .catch((err) => {
    console.error('Seed failed:', err);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
