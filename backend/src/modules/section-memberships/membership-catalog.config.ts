export interface OnboardingFieldConfig {
  key: string;
  labelAr: string;
  labelEn: string;
  type: 'text' | 'textarea' | 'phone' | 'email' | 'number' | 'select' | 'checkbox';
  required: boolean;
  placeholderAr?: string;
  placeholderEn?: string;
  minLength?: number;
  maxLength?: number;
  options?: Array<{ value: string; labelAr: string; labelEn: string }>;
}

export interface DocumentRequirementConfig {
  documentType: string;
  labelAr: string;
  labelEn: string;
  descriptionAr?: string;
  descriptionEn?: string;
  required: boolean;
  acceptedMimeTypes: string[];
  maxFileSizeBytes: number;
}

export interface ActivityConfiguration {
  requiresCommercialRegister: boolean;
  requiresTaxId: boolean;
  requiresNationalId: boolean;
  requiresProfessionalLicense: boolean;
  allowedListingKinds: string[];
  dashboardTools: string[];
  fields: OnboardingFieldConfig[];
  documents: DocumentRequirementConfig[];
}

export interface SeedActivityDefinition {
  slug: string;
  nameAr: string;
  nameEn: string;
  descriptionAr: string;
  descriptionEn: string;
  permissions: string[];
  configuration: ActivityConfiguration;
}

export interface SeedSectionDefinition {
  slug: string;
  nameAr: string;
  nameEn: string;
  descriptionAr: string;
  descriptionEn: string;
  joinCtaAr: string;
  joinCtaEn: string;
  sortOrder: number;
  activities: SeedActivityDefinition[];
}

export const SECTION_PERMISSIONS_CATALOG = [
  {
    code: 'listing.create',
    nameEn: 'Create Listings',
    nameAr: 'إنشاء إعلانات',
    description: 'Create new advertisements in the approved section',
  },
  {
    code: 'listing.update_own',
    nameEn: 'Update Own Listings',
    nameAr: 'تعديل إعلاناته',
    description: 'Edit own advertisements in the approved section',
  },
  {
    code: 'listing.delete_own',
    nameEn: 'Delete Own Listings',
    nameAr: 'حذف إعلاناته',
    description: 'Delete or archive own advertisements in the approved section',
  },
  {
    code: 'listing.publish',
    nameEn: 'Publish Listings',
    nameAr: 'نشر إعلانات',
    description: 'Submit advertisements for review and publication',
  },
  {
    code: 'product.create',
    nameEn: 'Create Products',
    nameAr: 'إضافة منتجات',
    description: 'Create product listings in commerce sections',
  },
  {
    code: 'product.manage_own',
    nameEn: 'Manage Own Products',
    nameAr: 'إدارة منتجاته',
    description: 'Edit, archive, and update availability of own products',
  },
  {
    code: 'service.create',
    nameEn: 'Create Services',
    nameAr: 'إضافة خدمات',
    description: 'Publish service offerings and service profiles',
  },
  {
    code: 'service.manage_own',
    nameEn: 'Manage Own Services',
    nameAr: 'إدارة خدماته',
    description: 'Edit and manage own service offerings and requests',
  },
  {
    code: 'inquiry.manage_own',
    nameEn: 'Manage Inquiries',
    nameAr: 'إدارة الاستفسارات',
    description: 'View and respond to customer inquiries, RFQs, and bookings',
  },
  {
    code: 'chat.access',
    nameEn: 'Access Section Chats',
    nameAr: 'الوصول للمحادثات',
    description: 'Communicate with buyers inside the section',
  },
  {
    code: 'analytics.view',
    nameEn: 'View Analytics',
    nameAr: 'عرض الإحصائيات',
    description: 'Access advertisement and section performance analytics',
  },
  {
    code: 'inventory.manage',
    nameEn: 'Manage Inventory',
    nameAr: 'إدارة المخزون',
    description: 'Manage stock quantities and wholesale product availability',
  },
] as const;

const STANDARD_MIME_TYPES = [
  'image/jpeg',
  'image/png',
  'image/webp',
  'application/pdf',
];
const MAX_DOC_BYTES = 10 * 1024 * 1024; // 10 MB

function buildBaseFields(opts: {
  businessLabelAr: string;
  businessLabelEn: string;
  requiresCommercialRegister: boolean;
  requiresTaxId: boolean;
  requiresNationalId: boolean;
  requiresProfessionalLicense?: boolean;
  extraFields?: OnboardingFieldConfig[];
}): OnboardingFieldConfig[] {
  const fields: OnboardingFieldConfig[] = [
    {
      key: 'businessName',
      labelAr: opts.businessLabelAr,
      labelEn: opts.businessLabelEn,
      type: 'text',
      required: true,
      minLength: 2,
      maxLength: 150,
    },
    {
      key: 'contactPhone',
      labelAr: 'رقم هاتف التواصل',
      labelEn: 'Contact Phone',
      type: 'phone',
      required: true,
      minLength: 8,
      maxLength: 20,
    },
    {
      key: 'contactEmail',
      labelAr: 'البريد الإلكتروني',
      labelEn: 'Contact Email',
      type: 'email',
      required: false,
      maxLength: 180,
    },
    {
      key: 'city',
      labelAr: 'المدينة / المحافظة',
      labelEn: 'City / Governorate',
      type: 'text',
      required: true,
      minLength: 2,
      maxLength: 100,
    },
    {
      key: 'address',
      labelAr: 'العنوان التفصيلي',
      labelEn: 'Detailed Address',
      type: 'text',
      required: opts.requiresCommercialRegister,
      maxLength: 250,
    },
    {
      key: 'businessDescription',
      labelAr: 'وصف النشاط التجاري',
      labelEn: 'Business Description',
      type: 'textarea',
      required: true,
      minLength: 10,
      maxLength: 1000,
    },
  ];

  if (opts.requiresNationalId) {
    fields.push({
      key: 'nationalIdNumber',
      labelAr: 'رقم البطاقة الشخصية / الهوية',
      labelEn: 'National ID Number',
      type: 'text',
      required: true,
      minLength: 10,
      maxLength: 25,
    });
  }

  if (opts.requiresCommercialRegister) {
    fields.push({
      key: 'commercialRegisterNumber',
      labelAr: 'رقم السجل التجاري',
      labelEn: 'Commercial Registration Number',
      type: 'text',
      required: true,
      minLength: 4,
      maxLength: 50,
    });
  }

  if (opts.requiresTaxId) {
    fields.push({
      key: 'taxIdNumber',
      labelAr: 'رقم البطاقة الضريبية',
      labelEn: 'Tax Identification Number',
      type: 'text',
      required: true,
      minLength: 4,
      maxLength: 50,
    });
  }

  if (opts.requiresProfessionalLicense) {
    fields.push({
      key: 'professionalLicenseNumber',
      labelAr: 'رقم الترخيص المهني / النقابي',
      labelEn: 'Professional License Number',
      type: 'text',
      required: false,
      maxLength: 80,
    });
  }

  if (opts.extraFields?.length) {
    fields.push(...opts.extraFields);
  }

  fields.push({
    key: 'termsAccepted',
    labelAr: 'أوافق على شروط وأحكام الانضمام وسياسة النشر في ديل وان',
    labelEn: 'I accept Deal One onboarding terms and publishing policy',
    type: 'checkbox',
    required: true,
  });

  return fields;
}

function buildDocuments(opts: {
  requiresNationalId: boolean;
  requiresCommercialRegister: boolean;
  requiresTaxId: boolean;
  requiresProfessionalLicense?: boolean;
}): DocumentRequirementConfig[] {
  const docs: DocumentRequirementConfig[] = [];

  if (opts.requiresNationalId) {
    docs.push({
      documentType: 'NATIONAL_ID',
      labelAr: 'صورة بطاقة الرقم القومي / الهوية',
      labelEn: 'National ID / Identity Card',
      descriptionAr: 'صورة واضحة للوجه الأمامي والخلفي للبطاقة',
      descriptionEn: 'Clear copy of valid national identity document',
      required: true,
      acceptedMimeTypes: STANDARD_MIME_TYPES,
      maxFileSizeBytes: MAX_DOC_BYTES,
    });
  }

  if (opts.requiresCommercialRegister) {
    docs.push({
      documentType: 'COMMERCIAL_REGISTER',
      labelAr: 'السجل التجاري',
      labelEn: 'Commercial Registration',
      descriptionAr: 'نسخة حديثة من السجل التجاري الساري',
      descriptionEn: 'Recent copy of valid commercial register',
      required: true,
      acceptedMimeTypes: STANDARD_MIME_TYPES,
      maxFileSizeBytes: MAX_DOC_BYTES,
    });
  }

  if (opts.requiresTaxId) {
    docs.push({
      documentType: 'TAX_CARD',
      labelAr: 'البطاقة الضريبية',
      labelEn: 'Tax Card',
      required: true,
      acceptedMimeTypes: STANDARD_MIME_TYPES,
      maxFileSizeBytes: MAX_DOC_BYTES,
    });
  }

  if (opts.requiresProfessionalLicense) {
    docs.push({
      documentType: 'PROFESSIONAL_LICENSE',
      labelAr: 'الترخيص المهني أو شهادة الخبرة',
      labelEn: 'Professional License / Certificate',
      required: false,
      acceptedMimeTypes: STANDARD_MIME_TYPES,
      maxFileSizeBytes: MAX_DOC_BYTES,
    });
  }

  docs.push({
    documentType: 'BUSINESS_PORTFOLIO',
    labelAr: 'مستندات إضافية أو سابقة أعمال (اختياري)',
    labelEn: 'Supporting Documents / Portfolio (Optional)',
    required: false,
    acceptedMimeTypes: STANDARD_MIME_TYPES,
    maxFileSizeBytes: MAX_DOC_BYTES,
  });

  return docs;
}

function makeActivityConfig(opts: {
  businessLabelAr?: string;
  businessLabelEn?: string;
  isBusinessEntity: boolean;
  requiresProfessionalLicense?: boolean;
  allowedListingKinds: string[];
  dashboardTools: string[];
  extraFields?: OnboardingFieldConfig[];
}): ActivityConfiguration {
  const requiresCommercialRegister = opts.isBusinessEntity;
  const requiresTaxId = opts.isBusinessEntity;
  const requiresNationalId = true;

  return {
    requiresCommercialRegister,
    requiresTaxId,
    requiresNationalId,
    requiresProfessionalLicense: Boolean(opts.requiresProfessionalLicense),
    allowedListingKinds: opts.allowedListingKinds,
    dashboardTools: opts.dashboardTools,
    fields: buildBaseFields({
      businessLabelAr:
        opts.businessLabelAr ??
        (opts.isBusinessEntity ? 'اسم الشركة / النشاط' : 'الاسم التجاري أو الشخصي'),
      businessLabelEn:
        opts.businessLabelEn ??
        (opts.isBusinessEntity ? 'Company / Business Name' : 'Display / Seller Name'),
      requiresCommercialRegister,
      requiresTaxId,
      requiresNationalId,
      requiresProfessionalLicense: opts.requiresProfessionalLicense,
      extraFields: opts.extraFields,
    }),
    documents: buildDocuments({
      requiresNationalId,
      requiresCommercialRegister,
      requiresTaxId,
      requiresProfessionalLicense: opts.requiresProfessionalLicense,
    }),
  };
}

const REAL_ESTATE_PERMS = [
  'listing.create',
  'listing.update_own',
  'listing.delete_own',
  'listing.publish',
  'inquiry.manage_own',
  'chat.access',
  'analytics.view',
];

const SERVICES_PERMS = [
  'service.create',
  'service.manage_own',
  'listing.create',
  'listing.update_own',
  'listing.delete_own',
  'listing.publish',
  'inquiry.manage_own',
  'chat.access',
  'analytics.view',
];

const BUILDING_MATERIALS_PERMS = [
  'product.create',
  'product.manage_own',
  'listing.create',
  'listing.update_own',
  'listing.delete_own',
  'listing.publish',
  'inquiry.manage_own',
  'chat.access',
  'analytics.view',
  'inventory.manage',
];

const APPLIANCES_PERMS = [
  'product.create',
  'product.manage_own',
  'listing.create',
  'listing.update_own',
  'listing.delete_own',
  'listing.publish',
  'inquiry.manage_own',
  'chat.access',
  'analytics.view',
];

const CARS_SALES_PERMS = [
  'listing.create',
  'listing.update_own',
  'listing.delete_own',
  'listing.publish',
  'inquiry.manage_own',
  'chat.access',
  'analytics.view',
];

const CARS_SERVICE_PERMS = [
  'service.create',
  'service.manage_own',
  'listing.create',
  'listing.update_own',
  'listing.delete_own',
  'listing.publish',
  'inquiry.manage_own',
  'chat.access',
  'analytics.view',
];

const FASHION_PERMS = [
  'product.create',
  'product.manage_own',
  'listing.create',
  'listing.update_own',
  'listing.delete_own',
  'listing.publish',
  'inquiry.manage_own',
  'chat.access',
  'analytics.view',
];

export const SEED_SECTIONS: readonly SeedSectionDefinition[] = [
  {
    slug: 'real-estate',
    nameAr: 'العقارات والأراضي',
    nameEn: 'Real Estate & Land',
    descriptionAr: 'بيع وإيجار الشقق، الفلل، الأراضي، والمحلات التجارية.',
    descriptionEn: 'Buy, sell, and rent apartments, villas, land, and commercial properties.',
    joinCtaAr: 'انضم كتاجر عقارات',
    joinCtaEn: 'Join as a Real Estate Seller',
    sortOrder: 1,
    activities: [
      {
        slug: 'real_estate_agent',
        nameAr: 'وسيط عقاري',
        nameEn: 'Real Estate Agent',
        descriptionAr: 'وسيط أو مستشار عقاري مستقل',
        descriptionEn: 'Independent real estate broker or agent',
        permissions: REAL_ESTATE_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: false,
          allowedListingKinds: ['sale', 'rent'],
          dashboardTools: ['my_listings', 'add_property', 'inquiries', 'chats', 'statistics'],
        }),
      },
      {
        slug: 'real_estate_office',
        nameAr: 'مكتب عقاري',
        nameEn: 'Real Estate Office',
        descriptionAr: 'مكتب وساطة وتسويق عقاري مسجل',
        descriptionEn: 'Registered real estate brokerage office',
        permissions: REAL_ESTATE_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          businessLabelAr: 'اسم المكتب العقاري',
          businessLabelEn: 'Real Estate Office Name',
          allowedListingKinds: ['sale', 'rent'],
          dashboardTools: ['my_listings', 'add_property', 'inquiries', 'chats', 'statistics'],
        }),
      },
      {
        slug: 'property_owner',
        nameAr: 'مالك عقار',
        nameEn: 'Property Owner',
        descriptionAr: 'مالك يعلن عن عقاره للبيع أو الإيجار مباشرة',
        descriptionEn: 'Direct owner selling or renting own property',
        permissions: REAL_ESTATE_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: false,
          allowedListingKinds: ['sale', 'rent'],
          dashboardTools: ['my_listings', 'add_property', 'inquiries', 'chats', 'statistics'],
        }),
      },
      {
        slug: 'real_estate_developer',
        nameAr: 'مطور عقاري',
        nameEn: 'Real Estate Developer',
        descriptionAr: 'شركة تطوير ومشروعات عقارية',
        descriptionEn: 'Real estate development company',
        permissions: REAL_ESTATE_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          businessLabelAr: 'اسم شركة التطوير العقاري',
          businessLabelEn: 'Development Company Name',
          allowedListingKinds: ['sale', 'rent'],
          dashboardTools: ['my_listings', 'add_property', 'inquiries', 'chats', 'statistics'],
        }),
      },
      {
        slug: 'land_seller',
        nameAr: 'بائع أراضي',
        nameEn: 'Land Seller',
        descriptionAr: 'بيع الأراضي السكنية والتجارية والزراعية',
        descriptionEn: 'Residential, commercial, and agricultural land seller',
        permissions: REAL_ESTATE_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: false,
          allowedListingKinds: ['sale'],
          dashboardTools: ['my_listings', 'add_property', 'inquiries', 'chats', 'statistics'],
        }),
      },
    ],
  },
  {
    slug: 'services',
    nameAr: 'الخدمات والهندسة',
    nameEn: 'Services & Engineering',
    descriptionAr: 'المكاتب الهندسية، شركات المقاولات، الصيانة، والخدمات الفنية.',
    descriptionEn: 'Engineering offices, contracting companies, maintenance, and technical services.',
    joinCtaAr: 'قدّم طلب للانضمام كمقدم خدمة',
    joinCtaEn: 'Apply to Join as a Service Provider',
    sortOrder: 2,
    activities: [
      {
        slug: 'individual_professional',
        nameAr: 'فني / متخصص فردي',
        nameEn: 'Individual Professional',
        descriptionAr: 'فني أو مهندس مستقل يقدم خدمات ميدانية',
        descriptionEn: 'Independent technician or specialist',
        permissions: SERVICES_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: false,
          requiresProfessionalLicense: true,
          allowedListingKinds: ['service'],
          dashboardTools: ['my_services', 'add_service', 'customer_requests', 'chats', 'statistics'],
          extraFields: [
            {
              key: 'serviceAreas',
              labelAr: 'مناطق تقديم الخدمة',
              labelEn: 'Service Coverage Areas',
              type: 'text',
              required: true,
            },
            {
              key: 'yearsOfExperience',
              labelAr: 'سنوات الخبرة',
              labelEn: 'Years of Experience',
              type: 'number',
              required: false,
            },
          ],
        }),
      },
      {
        slug: 'engineering_office',
        nameAr: 'مكتب هندسي',
        nameEn: 'Engineering Office',
        descriptionAr: 'استشارات وتصميمات وإشراف هندسي',
        descriptionEn: 'Engineering consulting, design, and supervision office',
        permissions: SERVICES_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          requiresProfessionalLicense: true,
          businessLabelAr: 'اسم المكتب الهندسي',
          businessLabelEn: 'Engineering Office Name',
          allowedListingKinds: ['service'],
          dashboardTools: ['my_services', 'add_service', 'customer_requests', 'chats', 'statistics'],
        }),
      },
      {
        slug: 'contracting_company',
        nameAr: 'شركة مقاولات',
        nameEn: 'Contracting Company',
        descriptionAr: 'أعمال البناء والتشطيبات والمقاولات العامة',
        descriptionEn: 'Construction, finishing, and general contracting company',
        permissions: SERVICES_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          requiresProfessionalLicense: true,
          businessLabelAr: 'اسم شركة المقاولات',
          businessLabelEn: 'Contracting Company Name',
          allowedListingKinds: ['service'],
          dashboardTools: ['my_services', 'add_service', 'customer_requests', 'chats', 'statistics'],
        }),
      },
      {
        slug: 'maintenance_provider',
        nameAr: 'مقدم خدمات صيانة',
        nameEn: 'Maintenance Provider',
        descriptionAr: 'صيانة منزلية وتكييف وسباكة وكهرباء',
        descriptionEn: 'Home, AC, plumbing, and electrical maintenance provider',
        permissions: SERVICES_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: false,
          allowedListingKinds: ['service'],
          dashboardTools: ['my_services', 'add_service', 'customer_requests', 'chats', 'statistics'],
        }),
      },
      {
        slug: 'technical_services_provider',
        nameAr: 'مقدم خدمات تقنية وفنية',
        nameEn: 'Technical Services Provider',
        descriptionAr: 'تركيب كاميرات، شبكات، أنظمة ذكية وخدمات تقنية',
        descriptionEn: 'CCTV, networking, smart home, and technical services',
        permissions: SERVICES_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: false,
          allowedListingKinds: ['service'],
          dashboardTools: ['my_services', 'add_service', 'customer_requests', 'chats', 'statistics'],
        }),
      },
      {
        slug: 'other_service_provider',
        nameAr: 'مقدم خدمات أخرى',
        nameEn: 'Other Service Provider',
        descriptionAr: 'أنشطة خدمات مهنية أخرى قابلة للتخصيص',
        descriptionEn: 'Other configurable professional service providers',
        permissions: SERVICES_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: false,
          allowedListingKinds: ['service'],
          dashboardTools: ['my_services', 'add_service', 'customer_requests', 'chats', 'statistics'],
        }),
      },
    ],
  },
  {
    slug: 'building-materials',
    nameAr: 'مواد البناء والتوريدات الكهربائية',
    nameEn: 'Building & Electrical Materials',
    descriptionAr: 'موردو الأسمنت، الحديد، الطوب، الدهانات، والكابلات الكهربائية.',
    descriptionEn: 'Cement, rebar, bricks, paints, and electrical supplies.',
    joinCtaAr: 'قدّم طلب للانضمام كمورد',
    joinCtaEn: 'Apply to Join as a Supplier',
    sortOrder: 3,
    activities: [
      {
        slug: 'building_materials_supplier',
        nameAr: 'مورد مواد بناء',
        nameEn: 'Building Materials Supplier',
        descriptionAr: 'توريد الحديد، الأسمنت، الرمل، والطوب للمشروعات',
        descriptionEn: 'Supplier of steel, cement, sand, and construction materials',
        permissions: BUILDING_MATERIALS_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          allowedListingKinds: ['product', 'sale'],
          dashboardTools: ['my_products', 'add_product', 'inventory', 'inquiries', 'chats'],
        }),
      },
      {
        slug: 'electrical_materials_supplier',
        nameAr: 'مورد مواد كهربائية',
        nameEn: 'Electrical Materials Supplier',
        descriptionAr: 'توريد الكابلات، اللوحات الكهربائية، ومستلزمات الإنارة',
        descriptionEn: 'Supplier of cables, panels, and electrical equipment',
        permissions: BUILDING_MATERIALS_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          allowedListingKinds: ['product', 'sale'],
          dashboardTools: ['my_products', 'add_product', 'inventory', 'inquiries', 'chats'],
        }),
      },
      {
        slug: 'wholesale_supplier',
        nameAr: 'مورد جملة',
        nameEn: 'Wholesale Supplier',
        descriptionAr: 'توريدات الجملة للتجار وشركات المقاولات',
        descriptionEn: 'Bulk wholesale supplier for contractors and retailers',
        permissions: BUILDING_MATERIALS_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          allowedListingKinds: ['product', 'sale'],
          dashboardTools: ['my_products', 'add_product', 'inventory', 'inquiries', 'chats'],
        }),
      },
      {
        slug: 'retail_store',
        nameAr: 'متجر تجزئة',
        nameEn: 'Retail Store',
        descriptionAr: 'محل بيع مواد البناء والعدد والأدوات بالتجزئة',
        descriptionEn: 'Retail hardware and building materials store',
        permissions: BUILDING_MATERIALS_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          allowedListingKinds: ['product', 'sale'],
          dashboardTools: ['my_products', 'add_product', 'inventory', 'inquiries', 'chats'],
        }),
      },
      {
        slug: 'materials_distributor',
        nameAr: 'موزع معتمد',
        nameEn: 'Distributor',
        descriptionAr: 'موزع معتمد لمصانع مواد البناء والكهرباء',
        descriptionEn: 'Authorized distributor for building & electrical factories',
        permissions: BUILDING_MATERIALS_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          allowedListingKinds: ['product', 'sale'],
          dashboardTools: ['my_products', 'add_product', 'inventory', 'inquiries', 'chats'],
        }),
      },
    ],
  },
  {
    slug: 'home-appliances',
    nameAr: 'الأجهزة المنزلية والديكور',
    nameEn: 'Appliances & Decoration',
    descriptionAr: 'متاجر الإلكترونيات، الأجهزة المنزلية، الأثاث، والديكور الداخلي.',
    descriptionEn: 'Electronics, home appliances, furniture, and interior decor stores.',
    joinCtaAr: 'قدّم طلب للانضمام كتاجر',
    joinCtaEn: 'Apply to Join as a Merchant',
    sortOrder: 4,
    activities: [
      {
        slug: 'electronics_store',
        nameAr: 'متجر إلكترونيات',
        nameEn: 'Electronics Store',
        descriptionAr: 'شاشات، أجهزة ذكية، وإلكترونيات منزلية',
        descriptionEn: 'TVs, smart devices, and consumer electronics store',
        permissions: APPLIANCES_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          allowedListingKinds: ['product', 'sale'],
          dashboardTools: ['my_products', 'add_product', 'product_management', 'inquiries', 'chats'],
        }),
      },
      {
        slug: 'home_appliances_store',
        nameAr: 'متجر أجهزة منزلية',
        nameEn: 'Home Appliances Store',
        descriptionAr: 'ثلاجات، غسالات، بوتاجازات، وتكييفات',
        descriptionEn: 'Refrigerators, washers, cookers, and AC store',
        permissions: APPLIANCES_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          allowedListingKinds: ['product', 'sale'],
          dashboardTools: ['my_products', 'add_product', 'product_management', 'inquiries', 'chats'],
        }),
      },
      {
        slug: 'furniture_store',
        nameAr: 'معرض أثاث',
        nameEn: 'Furniture Store',
        descriptionAr: 'أثاث منزلي ومكتبي مودرن وكلاسيك',
        descriptionEn: 'Modern and classic home & office furniture store',
        permissions: APPLIANCES_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          allowedListingKinds: ['product', 'sale'],
          dashboardTools: ['my_products', 'add_product', 'product_management', 'inquiries', 'chats'],
        }),
      },
      {
        slug: 'decoration_store',
        nameAr: 'متجر ديكور ومفروشات',
        nameEn: 'Decoration Store',
        descriptionAr: 'إضاءة، سجاد، ستائر، وإكسسوارات ديكور',
        descriptionEn: 'Lighting, carpets, curtains, and decor accessories',
        permissions: APPLIANCES_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: false,
          allowedListingKinds: ['product', 'sale'],
          dashboardTools: ['my_products', 'add_product', 'product_management', 'inquiries', 'chats'],
        }),
      },
      {
        slug: 'interior_design_business',
        nameAr: 'نشاط تصميم داخلي وديكور',
        nameEn: 'Interior Design Business',
        descriptionAr: 'تصميم وتنفيذ ديكورات وتشطيبات داخلية',
        descriptionEn: 'Interior design and turnkey decoration studio',
        permissions: APPLIANCES_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          allowedListingKinds: ['product', 'sale'],
          dashboardTools: ['my_products', 'add_product', 'product_management', 'inquiries', 'chats'],
        }),
      },
    ],
  },
  {
    slug: 'cars',
    nameAr: 'السيارات والصيانة',
    nameEn: 'Cars & Maintenance',
    descriptionAr: 'معارض السيارات، البائعين الأفراد، مراكز الصيانة، وقطع الغيار.',
    descriptionEn: 'Car showrooms, dealers, individual sellers, maintenance centers, and spare parts.',
    joinCtaAr: 'قدّم طلب للانضمام كتاجر سيارات أو مركز صيانة',
    joinCtaEn: 'Apply to Join as a Car Seller or Maintenance Center',
    sortOrder: 5,
    activities: [
      {
        slug: 'car_dealer',
        nameAr: 'تاجر سيارات',
        nameEn: 'Car Dealer',
        descriptionAr: 'تجارة السيارات الجديدة والمستعملة',
        descriptionEn: 'New and pre-owned vehicle dealer',
        permissions: CARS_SALES_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          allowedListingKinds: ['sale', 'rent'],
          dashboardTools: ['my_cars', 'add_vehicle', 'inquiries', 'chats', 'statistics'],
        }),
      },
      {
        slug: 'individual_car_seller',
        nameAr: 'بائع سيارة فردي',
        nameEn: 'Individual Car Seller',
        descriptionAr: 'مالك يبيع سيارته الشخصية مباشرة',
        descriptionEn: 'Individual selling personal vehicle',
        permissions: CARS_SALES_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: false,
          allowedListingKinds: ['sale'],
          dashboardTools: ['my_cars', 'add_vehicle', 'inquiries', 'chats'],
        }),
      },
      {
        slug: 'car_showroom',
        nameAr: 'معرض سيارات',
        nameEn: 'Car Showroom',
        descriptionAr: 'معرض سيارات معتمد بأسطول متنوع',
        descriptionEn: 'Licensed automotive showroom',
        permissions: CARS_SALES_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          businessLabelAr: 'اسم معرض السيارات',
          businessLabelEn: 'Car Showroom Name',
          allowedListingKinds: ['sale', 'rent'],
          dashboardTools: ['my_cars', 'add_vehicle', 'inquiries', 'chats', 'statistics'],
        }),
      },
      {
        slug: 'maintenance_center',
        nameAr: 'مركز صيانة سيارات',
        nameEn: 'Maintenance Center',
        descriptionAr: 'مركز خدمة وصيانة ميكانيكا وكهرباء سيارات',
        descriptionEn: 'Automotive repair and service center',
        permissions: CARS_SERVICE_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          businessLabelAr: 'اسم مركز الصيانة',
          businessLabelEn: 'Maintenance Center Name',
          allowedListingKinds: ['service'],
          dashboardTools: ['maintenance_services', 'add_service', 'customer_requests', 'chats'],
        }),
      },
      {
        slug: 'spare_parts_store',
        nameAr: 'متجر قطع غيار',
        nameEn: 'Spare Parts Store',
        descriptionAr: 'بيع قطع الغيار الأصلية والبديلة والزيوت والإطارات',
        descriptionEn: 'Genuine & aftermarket spare parts, oils, and tires',
        permissions: [...CARS_SALES_PERMS, 'product.create', 'product.manage_own'],
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          allowedListingKinds: ['sale'],
          dashboardTools: ['my_cars', 'add_vehicle', 'inquiries', 'chats'],
        }),
      },
      {
        slug: 'automotive_service_provider',
        nameAr: 'مقدم خدمات سيارات',
        nameEn: 'Automotive Service Provider',
        descriptionAr: 'غسيل، حماية، فحص سيارات، وإنقاذ طرق',
        descriptionEn: 'Detailing, inspection, protection, and roadside assistance',
        permissions: CARS_SERVICE_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: false,
          allowedListingKinds: ['service'],
          dashboardTools: ['maintenance_services', 'add_service', 'customer_requests', 'chats'],
        }),
      },
    ],
  },
  {
    slug: 'fashion',
    nameAr: 'الأزياء والإكسسوارات',
    nameEn: 'Fashion & Accessories',
    descriptionAr: 'متاجر الملابس، البراندات، الأحذية، والإكسسوارات.',
    descriptionEn: 'Clothing stores, fashion brands, shoes, and accessories.',
    joinCtaAr: 'قدّم طلب للانضمام كبائع',
    joinCtaEn: 'Apply to Join as a Fashion Seller',
    sortOrder: 6,
    activities: [
      {
        slug: 'clothing_store',
        nameAr: 'متجر ملابس',
        nameEn: 'Clothing Store',
        descriptionAr: 'متجر ملابس رجالي، حريمي، أو أطفال',
        descriptionEn: 'Men, women, or kids apparel retail store',
        permissions: FASHION_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          allowedListingKinds: ['product', 'sale'],
          dashboardTools: ['my_products', 'add_product', 'product_variants', 'inquiries', 'chats'],
        }),
      },
      {
        slug: 'fashion_brand',
        nameAr: 'علامة أزياء (براند)',
        nameEn: 'Fashion Brand',
        descriptionAr: 'براند أزياء محلي أو مصمم ملابس',
        descriptionEn: 'Local fashion label or apparel designer',
        permissions: FASHION_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          allowedListingKinds: ['product', 'sale'],
          dashboardTools: ['my_products', 'add_product', 'product_variants', 'inquiries', 'chats'],
        }),
      },
      {
        slug: 'shoes_store',
        nameAr: 'متجر أحذية وشنط',
        nameEn: 'Shoes Store',
        descriptionAr: 'أحذية رياضية وكلاسيك وحقائب',
        descriptionEn: 'Footwear and bags store',
        permissions: FASHION_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          allowedListingKinds: ['product', 'sale'],
          dashboardTools: ['my_products', 'add_product', 'product_variants', 'inquiries', 'chats'],
        }),
      },
      {
        slug: 'accessories_store',
        nameAr: 'متجر إكسسوارات وساعات',
        nameEn: 'Accessories Store',
        descriptionAr: 'ساعات، نظارات، مجوهرات وإكسسوارات',
        descriptionEn: 'Watches, eyewear, jewelry, and accessories',
        permissions: FASHION_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: false,
          allowedListingKinds: ['product', 'sale'],
          dashboardTools: ['my_products', 'add_product', 'product_variants', 'inquiries', 'chats'],
        }),
      },
      {
        slug: 'individual_fashion_seller',
        nameAr: 'بائع فردي',
        nameEn: 'Individual Seller',
        descriptionAr: 'بائع مستقل للأزياء والمنتجات الشخصية',
        descriptionEn: 'Independent fashion and accessories seller',
        permissions: FASHION_PERMS,
        configuration: makeActivityConfig({
          isBusinessEntity: false,
          allowedListingKinds: ['product', 'sale'],
          dashboardTools: ['my_products', 'add_product', 'inquiries', 'chats'],
        }),
      },
      {
        slug: 'fashion_distributor',
        nameAr: 'موزع أزياء وجملة',
        nameEn: 'Fashion Distributor',
        descriptionAr: 'توزيع وتوريد الملابس بالجملة للمتاجر',
        descriptionEn: 'Wholesale apparel and fashion distributor',
        permissions: [...FASHION_PERMS, 'inventory.manage'],
        configuration: makeActivityConfig({
          isBusinessEntity: true,
          allowedListingKinds: ['product', 'sale'],
          dashboardTools: ['my_products', 'add_product', 'product_variants', 'inquiries', 'chats'],
        }),
      },
    ],
  },
];
