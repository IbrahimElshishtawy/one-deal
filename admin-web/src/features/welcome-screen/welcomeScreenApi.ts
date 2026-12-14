import { apiClient } from '../../core/api/client';

export type WelcomeComponentType =
  | 'HEADER'
  | 'HERO_BANNER'
  | 'ANNOUNCEMENT'
  | 'PROMO_CARDS'
  | 'CATEGORIES_PREVIEW'
  | 'FEATURED_ITEMS'
  | 'CTA_BUTTONS'
  | 'FOOTER'
  | 'CUSTOM_SECTION';

export const WELCOME_COMPONENT_TYPES: Array<{
  type: WelcomeComponentType;
  labelEn: string;
  labelAr: string;
  descriptionEn: string;
}> = [
  {
    type: 'HEADER',
    labelEn: 'Welcome Header',
    labelAr: 'ترويسة الترحيب',
    descriptionEn: 'Brand title, logo, and optional skip button',
  },
  {
    type: 'HERO_BANNER',
    labelEn: 'Hero Banner',
    labelAr: 'البانر الرئيسي',
    descriptionEn: 'Primary hero image, headline, subtitle, and CTA',
  },
  {
    type: 'ANNOUNCEMENT',
    labelEn: 'App Announcement',
    labelAr: 'إعلان التطبيق',
    descriptionEn: 'Promotional or informational highlight strip',
  },
  {
    type: 'PROMO_CARDS',
    labelEn: 'Promotional Cards',
    labelAr: 'بطاقات ترويجية',
    descriptionEn: 'Carousel or grid of promotional highlight cards',
  },
  {
    type: 'CATEGORIES_PREVIEW',
    labelEn: 'Categories Preview',
    labelAr: 'معاينة الأقسام',
    descriptionEn: 'Quick chips/tiles linking to key marketplace categories',
  },
  {
    type: 'FEATURED_ITEMS',
    labelEn: 'Featured Products / Services',
    labelAr: 'عروض ومنتجات مميزة',
    descriptionEn: 'Curated teaser cards for featured deals',
  },
  {
    type: 'CTA_BUTTONS',
    labelEn: 'Call-to-Action Buttons',
    labelAr: 'أزرار الدخول والتسجيل',
    descriptionEn: 'Login, Register, and Guest Access buttons',
  },
  {
    type: 'FOOTER',
    labelEn: 'Footer & Legal',
    labelAr: 'التذييل والروابط القانونية',
    descriptionEn: 'Contact details, legal links, and copyright notice',
  },
  {
    type: 'CUSTOM_SECTION',
    labelEn: 'Custom Section',
    labelAr: 'قسم مخصص',
    descriptionEn: 'Flexible rich content block with bullets and media',
  },
];

export interface WelcomeComponentMedia {
  id: string;
  slot: string;
  url: string;
  storageKey?: string | null;
  altAr?: string | null;
  altEn?: string | null;
  contentType?: string | null;
  sizeBytes?: number | null;
  sortOrder: number;
}

export interface WelcomeComponent {
  id: string;
  stableKey: string;
  type: WelcomeComponentType;
  sortOrder: number;
  isEnabled: boolean;
  isVisible: boolean;
  titleAr: string | null;
  titleEn: string | null;
  subtitleAr: string | null;
  subtitleEn: string | null;
  bodyAr: string | null;
  bodyEn: string | null;
  ctaLabelAr: string | null;
  ctaLabelEn: string | null;
  navigationTarget: string | null;
  navigationType: 'route' | 'url' | 'action' | 'none';
  styleConfig: Record<string, unknown>;
  contentConfig: Record<string, unknown>;
  startsAt: string | null;
  endsAt: string | null;
  revision: number;
  media: WelcomeComponentMedia[];
  updatedAt: string;
}

export interface WelcomeAdminScreenResponse {
  screen: {
    id: string;
    slug: string;
    tenantId: string | null;
    nameAr: string;
    nameEn: string;
    activeVersionId: string | null;
  };
  draft: {
    id: string;
    version: number;
    status: string;
    etag: string;
    changeNote: string | null;
    updatedAt: string;
  };
  published: {
    id: string;
    version: number;
    etag: string;
    publishedAt: string | null;
    changeNote: string | null;
    componentCount: number;
  } | null;
  hasUnpublishedChanges: boolean;
  components: WelcomeComponent[];
}

export interface WelcomePreviewResponse {
  screenId: string;
  slug: string;
  tenantId: string | null;
  version: number;
  etag: string;
  isPreview: boolean;
  publishedAt: string | null;
  components: WelcomeComponent[];
}

export interface WelcomeVersionSummary {
  id: string;
  version: number;
  status: string;
  etag: string;
  changeNote: string | null;
  publishedAt: string | null;
  componentCount: number;
  createdAt: string;
}

export interface CreateWelcomeComponentPayload {
  slug?: string;
  stableKey?: string;
  type: WelcomeComponentType;
  isEnabled?: boolean;
  isVisible?: boolean;
  titleAr?: string;
  titleEn?: string;
  subtitleAr?: string;
  subtitleEn?: string;
  bodyAr?: string;
  bodyEn?: string;
  ctaLabelAr?: string;
  ctaLabelEn?: string;
  navigationTarget?: string;
  navigationType?: 'route' | 'url' | 'action' | 'none';
  styleConfig?: Record<string, unknown>;
  contentConfig?: Record<string, unknown>;
  startsAt?: string | null;
  endsAt?: string | null;
  media?: Array<{
    slot?: string;
    url: string;
    storageKey?: string;
    altAr?: string;
    altEn?: string;
  }>;
}

export interface UpdateWelcomeComponentPayload
  extends Partial<Omit<CreateWelcomeComponentPayload, 'media' | 'slug' | 'stableKey'>> {
  expectedRevision?: number;
}

export const welcomeScreenApi = {
  getAdminScreen(signal?: AbortSignal) {
    return apiClient.get<WelcomeAdminScreenResponse>(
      '/admin/welcome-screen',
      undefined,
      { signal },
    );
  },
  getPreview(signal?: AbortSignal) {
    return apiClient.get<WelcomePreviewResponse>(
      '/admin/welcome-screen/preview',
      undefined,
      { signal },
    );
  },
  listVersions(signal?: AbortSignal) {
    return apiClient.get<WelcomeVersionSummary[]>(
      '/admin/welcome-screen/versions',
      undefined,
      { signal },
    );
  },
  createComponent(payload: CreateWelcomeComponentPayload) {
    return apiClient.post<WelcomeComponent>(
      '/admin/welcome-screen/components',
      payload,
    );
  },
  updateComponent(id: string, payload: UpdateWelcomeComponentPayload) {
    return apiClient.patch<WelcomeComponent>(
      `/admin/welcome-screen/components/${id}`,
      payload,
    );
  },
  deleteComponent(id: string) {
    return apiClient.delete<{ deleted: boolean; id: string }>(
      `/admin/welcome-screen/components/${id}`,
    );
  },
  reorderComponents(componentIds: string[]) {
    return apiClient.patch<WelcomeComponent[]>(
      '/admin/welcome-screen/components/reorder',
      { componentIds },
    );
  },
  attachMedia(
    componentId: string,
    payload: {
      slot?: string;
      url: string;
      storageKey?: string | null;
      altAr?: string;
      altEn?: string;
      replaceSlot?: boolean;
    },
  ) {
    return apiClient.post<WelcomeComponentMedia>(
      `/admin/welcome-screen/components/${componentId}/media`,
      {
        ...payload,
        storageKey: payload.storageKey ?? undefined,
      },
    );
  },
  removeMedia(componentId: string, mediaId: string) {
    return apiClient.delete<{ deleted: boolean; id: string }>(
      `/admin/welcome-screen/components/${componentId}/media/${mediaId}`,
    );
  },
  publish(changeNote?: string) {
    return apiClient.post<{
      screenId: string;
      versionId: string;
      version: number;
      status: string;
      etag: string;
      publishedAt: string;
    }>('/admin/welcome-screen/publish', { changeNote });
  },
  rollback(versionId: string) {
    return apiClient.post<{
      screenId: string;
      versionId: string;
      version: number;
      status: string;
    }>(`/admin/welcome-screen/versions/${versionId}/rollback`);
  },
};
