export type NavRole = 'buyer' | 'seller';

export type MarketplaceSectionSlug =
  | 'real-estate'
  | 'home-appliances'
  | 'cars'
  | 'home-services'
  | 'building-materials'
  | 'fashion';

export const MARKETPLACE_SECTIONS: MarketplaceSectionSlug[] = [
  'real-estate',
  'home-appliances',
  'cars',
  'home-services',
  'building-materials',
  'fashion',
];

export interface NavigationDestinationItem {
  id: string;
  labelAr: string;
  labelEn: string;
  descriptionAr?: string;
  descriptionEn?: string;
  iconKey: string;
  route: string;
  order: number;
  visible: boolean;
  enabled: boolean;
  badgeKey?: string | null;
  requiresAuth?: boolean;
  requiresSellerCapability?: boolean;
  featureFlagKey?: string | null;
  group?: string | null;
}

export type MaintenanceScope =
  | 'global'
  | 'section'
  | 'feature'
  | 'screen'
  | 'navigation';

export interface MaintenanceRulePayload {
  id: string;
  scope: MaintenanceScope;
  targetKey?: string | null;
  active: boolean;
  messageAr: string;
  messageEn: string;
  startsAt?: string | null;
  endsAt?: string | null;
  affectedRoles?: string[];
}

export interface NavigationExperiencePayload {
  globalDrawerItems: NavigationDestinationItem[];
  sectionDrawers: Record<string, Record<NavRole, NavigationDestinationItem[]>>;
  sectionBottomNavs: Record<string, Record<NavRole, NavigationDestinationItem[]>>;
  maintenanceRules: MaintenanceRulePayload[];
}

export interface NavigationDiagnosticRecord {
  id: string;
  code: string;
  message: string;
  sectionSlug?: string | null;
  route?: string | null;
  appVersion?: string | null;
  timestamp: string;
  ip?: string | null;
  metadata?: Record<string, unknown>;
}
