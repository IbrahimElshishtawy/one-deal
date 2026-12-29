export const ULE_SECTIONS = [
  { slug: 'real-estate', labelAr: 'العقارات', labelEn: 'Real Estate' },
  { slug: 'home-appliances', labelAr: 'الأجهزة المنزلية والديكور', labelEn: 'Home Appliances & Decor' },
  { slug: 'services', labelAr: 'الخدمات', labelEn: 'Services' },
  { slug: 'building-materials', labelAr: 'مواد البناء', labelEn: 'Building Materials' },
  { slug: 'cars', labelAr: 'السيارات', labelEn: 'Cars' },
  { slug: 'fashion', labelAr: 'الأزياء', labelEn: 'Fashion' },
] as const;

export const ULE_ALLOWED_COMPONENTS = [
  'listing_header',
  'media_gallery',
  'basic_info',
  'pricing_block',
  'availability_block',
  'dynamic_attributes',
  'seller_card',
  'reviews_summary',
  'delivery_fulfillment',
  'related_listings',
  'sticky_action_bar',
  'real_estate_specs',
  'real_estate_map_amenities',
  'real_estate_viewings',
  'appliances_tech_specs',
  'appliances_warranty_installment',
  'services_packages_scope',
  'services_booking_calendar',
  'building_materials_bulk_pricing',
  'cars_vehicle_specs',
  'cars_inspection_financing',
  'fashion_size_variants',
  'fashion_return_policy',
] as const;

export type UleAllowedComponent = (typeof ULE_ALLOWED_COMPONENTS)[number];

export const ALLOWED_WORKFLOWS_BY_ACTION: Record<string, readonly string[]> = {
  DIRECT_PURCHASE: ['ORDER', 'PURCHASE_REQUEST'],
  REQUEST_QUOTE: ['RFQ', 'PURCHASE_REQUEST'],
  RESERVATION: ['BOOKING', 'REAL_ESTATE_WORKFLOW'],
  INSTALLMENT_PURCHASE: ['ORDER', 'PURCHASE_REQUEST'],
  NEGOTIATION: ['REAL_ESTATE_WORKFLOW', 'PURCHASE_REQUEST', 'RFQ'],
  COUNTER_OFFER: ['REAL_ESTATE_WORKFLOW', 'PURCHASE_REQUEST'],
  RENTAL_REQUEST: ['REAL_ESTATE_WORKFLOW', 'BOOKING'],
  SERVICE_BOOKING: ['BOOKING', 'RFQ'],
  INSPECTION_BOOKING: ['LIVE_VIEWING', 'BOOKING'],
  CUSTOM_PURCHASE_REQUEST: ['PURCHASE_REQUEST', 'RFQ'],
};

export interface UleTemplateSlot {
  componentKey: UleAllowedComponent;
  sortOrder: number;
  visible: boolean;
  titleAr?: string;
  titleEn?: string;
}

export interface UleTemplateVersion {
  id: string;
  versionNumber: number;
  status: 'DRAFT' | 'PUBLISHED' | 'ARCHIVED';
  layoutSchemaJson: { sections?: UleTemplateSlot[] };
  changeSummary?: string | null;
  publishedAt?: string | null;
  createdAt: string;
}

export interface UlePageTemplate {
  id: string;
  sectionSlug: string;
  code: string;
  nameAr: string;
  nameEn: string;
  status: 'DRAFT' | 'PUBLISHED' | 'ARCHIVED';
  activeVersionId?: string | null;
  draftVersionId?: string | null;
  isDefault: boolean;
  versions: UleTemplateVersion[];
}

export interface UleOverviewStats {
  sectionsCount: number;
  sections: string[];
  allowedComponents: string[];
  templates: { total: number; draft: number; published: number; archived: number };
  attributeGroupsCount: number;
  attributeDefinitionsCount: number;
  actionPoliciesCount: number;
  recentAuditLogs: Array<{
    id: string;
    actorId: string;
    action: string;
    targetEntity: string;
    targetId: string;
    createdAt: string;
  }>;
}

export interface UleAttributeDefinition {
  id: string;
  sectionSlug: string;
  key: string;
  labelAr: string;
  labelEn: string;
  dataType: string;
  unit?: string | null;
  isRequired: boolean;
  isActive: boolean;
  version: number;
}

export interface UleActionPolicy {
  id: string;
  sectionSlug: string;
  actionType: string;
  isEnabled: boolean;
  workflowCode?: string | null;
  requiresAuth: boolean;
  requiresStock: boolean;
  priority: number;
  updatedByAdminId?: string | null;
  updatedAt: string;
}
