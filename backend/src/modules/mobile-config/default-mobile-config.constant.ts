export type ConfigAudience =
  | 'all'
  | 'guest'
  | 'buyer'
  | 'seller'
  | 'verified_seller';

export interface NavTabConfig {
  id: string;
  labelAr: string;
  labelEn: string;
  icon: string;
  route: string;
  order: number;
  visible: boolean;
  enabled: boolean;
  audience: ConfigAudience;
  badgeKey?: string | null;
}

export interface NavigationConfigPayload {
  buyerTabs: NavTabConfig[];
  sellerTabs: NavTabConfig[];
  sectionNavs: Record<string, NavTabConfig[]>;
}

export interface LayoutElementConfig {
  key: string;
  labelAr: string;
  labelEn: string;
  icon: string;
  order: number;
  visible: boolean;
  enabled: boolean;
  audience: ConfigAudience;
  requiresVerifiedSeller?: boolean;
}

export interface ScreenLayoutsPayload {
  headerIcons: LayoutElementConfig[];
  searchAndFilters: LayoutElementConfig[];
  listingActions: LayoutElementConfig[];
  sellerCenterActions: LayoutElementConfig[];
  serviceActions: LayoutElementConfig[];
  contactActions: LayoutElementConfig[];
}

export interface AppPageConfigItem {
  id: string;
  route: string;
  titleAr: string;
  titleEn: string;
  enabled: boolean;
  isDefault: boolean;
  audience: ConfigAudience;
  accessMode: 'public' | 'authenticated' | 'buyer_only' | 'seller_only';
}

export interface HomeSectionConfigItem {
  key: string;
  titleAr: string;
  titleEn: string;
  order: number;
  visible: boolean;
  maxItems: number;
  audience: ConfigAudience;
  newUsersOnly?: boolean;
}

export interface HomeConfigPayload {
  sections: HomeSectionConfigItem[];
  bannerAutoPlaySeconds: number;
  showNewUserWelcomeCard: boolean;
  personalizeByInterests: boolean;
}

export interface ThemeTokensPayload {
  primaryColor: string;
  secondaryColor: string;
  accentColor: string;
  promoBannerBg: string;
  promoBannerText: string;
}

export interface TextsConfigPayload {
  homeGreetingAr: string;
  homeGreetingEn: string;
  searchPlaceholderAr: string;
  searchPlaceholderEn: string;
  addListingCtaAr: string;
  addListingCtaEn: string;
  maintenanceBannerAr: string;
  maintenanceBannerEn: string;
}

export interface MediaLimitsPayload {
  maxImagesPerListing: number;
  maxImageSizeMb: number;
  maxVideosPerListing: number;
  maxVideoSizeMb: number;
  maxVideoDurationSec: number;
  allowedImageTypes: string[];
  allowedVideoTypes: string[];
  maxListingsPerSeller: number;
}

export interface EmergencySwitchesPayload {
  maintenanceMode: boolean;
  maintenanceMessageAr: string;
  maintenanceMessageEn: string;
  disableListingCreation: boolean;
  disableChat: boolean;
  disableVideoUpload: boolean;
  disabledSections: string[];
}

export interface MobileAppConfigPayload {
  navigationConfig: NavigationConfigPayload;
  screenLayouts: ScreenLayoutsPayload;
  pagesConfig: AppPageConfigItem[];
  homeConfig: HomeConfigPayload;
  themeTokens: ThemeTokensPayload;
  textsConfig: TextsConfigPayload;
  mediaLimits: MediaLimitsPayload;
  emergencySwitches: EmergencySwitchesPayload;
}

export const DEFAULT_MOBILE_APP_CONFIG: MobileAppConfigPayload = {
  navigationConfig: {
    buyerTabs: [
      {
        id: 'home',
        labelAr: 'الرئيسية',
        labelEn: 'Home',
        icon: 'home',
        route: '/',
        order: 0,
        visible: true,
        enabled: true,
        audience: 'all',
      },
      {
        id: 'favorites',
        labelAr: 'المفضلة',
        labelEn: 'Favorites',
        icon: 'favorite',
        route: '/favorites',
        order: 1,
        visible: true,
        enabled: true,
        audience: 'all',
      },
      {
        id: 'orders',
        labelAr: 'طلباتي',
        labelEn: 'Orders',
        icon: 'receipt_long',
        route: '/activity-hub',
        order: 2,
        visible: true,
        enabled: true,
        audience: 'all',
      },
      {
        id: 'profile',
        labelAr: 'حسابي',
        labelEn: 'Profile',
        icon: 'person',
        route: '/profile',
        order: 3,
        visible: true,
        enabled: true,
        audience: 'all',
      },
    ],
    sellerTabs: [
      {
        id: 'home',
        labelAr: 'الرئيسية',
        labelEn: 'Home',
        icon: 'home',
        route: '/',
        order: 0,
        visible: true,
        enabled: true,
        audience: 'verified_seller',
      },
      {
        id: 'seller_listings',
        labelAr: 'إعلاناتي',
        labelEn: 'Listings',
        icon: 'storefront',
        route: '/seller-center',
        order: 1,
        visible: true,
        enabled: true,
        audience: 'verified_seller',
      },
      {
        id: 'add_listing',
        labelAr: 'إضافة',
        labelEn: 'Add',
        icon: 'add_circle',
        route: '/listings/create',
        order: 2,
        visible: true,
        enabled: true,
        audience: 'verified_seller',
      },
      {
        id: 'chat',
        labelAr: 'المحادثات',
        labelEn: 'Chat',
        icon: 'chat_bubble',
        route: '/conversations',
        order: 3,
        visible: true,
        enabled: true,
        audience: 'verified_seller',
        badgeKey: 'chat_unread',
      },
      {
        id: 'profile',
        labelAr: 'حسابي',
        labelEn: 'Profile',
        icon: 'person',
        route: '/profile',
        order: 4,
        visible: true,
        enabled: true,
        audience: 'verified_seller',
      },
    ],
    sectionNavs: {
      'real-estate': [
        { id: 're_home', labelAr: 'العقارات', labelEn: 'Real Estate', icon: 'apartment', route: '/real-estate', order: 0, visible: true, enabled: true, audience: 'all' },
        { id: 're_map', labelAr: 'الخريطة', labelEn: 'Map', icon: 'map', route: '/real-estate/map', order: 1, visible: true, enabled: true, audience: 'all' },
        { id: 're_reels', labelAr: 'فيديو', labelEn: 'Reels', icon: 'play_circle', route: '/real-estate/reels', order: 2, visible: true, enabled: true, audience: 'all' },
        { id: 're_chat', labelAr: 'المحادثات', labelEn: 'Chat', icon: 'chat', route: '/conversations', order: 3, visible: true, enabled: true, audience: 'all', badgeKey: 'chat_unread' },
        { id: 're_fav', labelAr: 'المفضلة', labelEn: 'Favorites', icon: 'favorite', route: '/favorites', order: 4, visible: true, enabled: true, audience: 'all' },
      ],
      'cars': [
        { id: 'cars_home', labelAr: 'السيارات', labelEn: 'Cars', icon: 'directions_car', route: '/cars', order: 0, visible: true, enabled: true, audience: 'all' },
        { id: 'cars_search', labelAr: 'بحث', labelEn: 'Search', icon: 'search', route: '/search?category=cars', order: 1, visible: true, enabled: true, audience: 'all' },
        { id: 'cars_maint', labelAr: 'الصيانة', labelEn: 'Maintenance', icon: 'build', route: '/cars?tab=maintenance', order: 2, visible: true, enabled: true, audience: 'all' },
        { id: 'cars_chat', labelAr: 'المحادثات', labelEn: 'Chat', icon: 'chat', route: '/conversations', order: 3, visible: true, enabled: true, audience: 'all', badgeKey: 'chat_unread' },
        { id: 'cars_fav', labelAr: 'المفضلة', labelEn: 'Favorites', icon: 'favorite', route: '/favorites', order: 4, visible: true, enabled: true, audience: 'all' },
      ],
    },
  },
  screenLayouts: {
    headerIcons: [
      { key: 'notifications_bell', labelAr: 'الإشعارات', labelEn: 'Notifications', icon: 'notifications', order: 0, visible: true, enabled: true, audience: 'all' },
      { key: 'location_picker', labelAr: 'تغيير الموقع', labelEn: 'Location', icon: 'location_on', order: 1, visible: true, enabled: true, audience: 'all' },
      { key: 'drawer_menu', labelAr: 'القائمة الجانبية', labelEn: 'Menu', icon: 'menu', order: 2, visible: true, enabled: true, audience: 'all' },
    ],
    searchAndFilters: [
      { key: 'global_search_bar', labelAr: 'شريط البحث', labelEn: 'Search Bar', icon: 'search', order: 0, visible: true, enabled: true, audience: 'all' },
      { key: 'filter_sheet_btn', labelAr: 'الفلاتر المتقدمة', labelEn: 'Filters', icon: 'tune', order: 1, visible: true, enabled: true, audience: 'all' },
      { key: 'map_view_btn', labelAr: 'عرض الخريطة', labelEn: 'Map View', icon: 'map', order: 2, visible: true, enabled: true, audience: 'all' },
    ],
    listingActions: [
      { key: 'add_listing_fab', labelAr: 'إضافة إعلان', labelEn: 'Add Listing', icon: 'add', order: 0, visible: true, enabled: true, audience: 'verified_seller', requiresVerifiedSeller: true },
      { key: 'favorite_btn', labelAr: 'المفضلة', labelEn: 'Favorite', icon: 'favorite_border', order: 1, visible: true, enabled: true, audience: 'all' },
      { key: 'share_btn', labelAr: 'مشاركة الإعلان', labelEn: 'Share', icon: 'share', order: 2, visible: true, enabled: true, audience: 'all' },
      { key: 'report_btn', labelAr: 'إبلاغ عن إعلان', labelEn: 'Report', icon: 'flag', order: 3, visible: true, enabled: true, audience: 'all' },
    ],
    sellerCenterActions: [
      { key: 'seller_center_entry', labelAr: 'مركز البائع', labelEn: 'Seller Center', icon: 'storefront', order: 0, visible: true, enabled: true, audience: 'verified_seller', requiresVerifiedSeller: true },
      { key: 'seller_verification_cta', labelAr: 'توثيق حساب البائع', labelEn: 'Become a Seller', icon: 'verified', order: 1, visible: true, enabled: true, audience: 'buyer' },
    ],
    serviceActions: [
      { key: 'book_service_btn', labelAr: 'حجز خدمة', labelEn: 'Book Service', icon: 'calendar_today', order: 0, visible: true, enabled: true, audience: 'all' },
      { key: 'request_quote_btn', labelAr: 'طلب عرض سعر', labelEn: 'Request Quote', icon: 'request_quote', order: 1, visible: true, enabled: true, audience: 'all' },
    ],
    contactActions: [
      { key: 'start_chat_btn', labelAr: 'محادثة داخل التطبيق', labelEn: 'In-App Chat', icon: 'chat', order: 0, visible: true, enabled: true, audience: 'all' },
      { key: 'call_seller_btn', labelAr: 'اتصال هاتفي', labelEn: 'Call Seller', icon: 'phone', order: 1, visible: true, enabled: true, audience: 'all' },
      { key: 'whatsapp_btn', labelAr: 'واتساب', labelEn: 'WhatsApp', icon: 'message', order: 2, visible: true, enabled: true, audience: 'all' },
    ],
  },
  pagesConfig: [
    { id: 'main_hub', route: '/', titleAr: 'الرئيسية', titleEn: 'Home', enabled: true, isDefault: true, audience: 'all', accessMode: 'public' },
    { id: 'real_estate', route: '/real-estate', titleAr: 'العقارات', titleEn: 'Real Estate', enabled: true, isDefault: false, audience: 'all', accessMode: 'public' },
    { id: 'cars', route: '/cars', titleAr: 'السيارات والصيانة', titleEn: 'Cars & Maintenance', enabled: true, isDefault: false, audience: 'all', accessMode: 'public' },
    { id: 'home_services', route: '/home-services', titleAr: 'الخدمات والهندسة', titleEn: 'Services & Engineering', enabled: true, isDefault: false, audience: 'all', accessMode: 'public' },
    { id: 'building_materials', route: '/building-materials', titleAr: 'مواد البناء والكهرباء', titleEn: 'Building Materials', enabled: true, isDefault: false, audience: 'all', accessMode: 'public' },
    { id: 'home_appliances', route: '/home-appliances', titleAr: 'الأجهزة والديكور', titleEn: 'Appliances & Decor', enabled: true, isDefault: false, audience: 'all', accessMode: 'public' },
    { id: 'fashion', route: '/fashion', titleAr: 'الملابس والإكسسوارات', titleEn: 'Fashion & Accessories', enabled: true, isDefault: false, audience: 'all', accessMode: 'public' },
    { id: 'create_listing', route: '/listings/create', titleAr: 'إضافة إعلان', titleEn: 'Create Listing', enabled: true, isDefault: false, audience: 'verified_seller', accessMode: 'seller_only' },
    { id: 'seller_center', route: '/seller-center', titleAr: 'مركز البائع', titleEn: 'Seller Center', enabled: true, isDefault: false, audience: 'verified_seller', accessMode: 'seller_only' },
    { id: 'favorites', route: '/favorites', titleAr: 'المفضلة', titleEn: 'Favorites', enabled: true, isDefault: false, audience: 'all', accessMode: 'authenticated' },
    { id: 'conversations', route: '/conversations', titleAr: 'المحادثات', titleEn: 'Conversations', enabled: true, isDefault: false, audience: 'all', accessMode: 'authenticated' },
    { id: 'support', route: '/support', titleAr: 'مركز المساعدة', titleEn: 'Help Center', enabled: true, isDefault: false, audience: 'all', accessMode: 'public' },
  ],
  homeConfig: {
    sections: [
      { key: 'promo_banners', titleAr: 'العروض والبنرات', titleEn: 'Promotional Banners', order: 0, visible: true, maxItems: 6, audience: 'all' },
      { key: 'categories_grid', titleAr: 'الأقسام الرئيسية', titleEn: 'Main Categories', order: 1, visible: true, maxItems: 6, audience: 'all' },
      { key: 'recommended', titleAr: 'الأكثر طلباً ومقترح لك', titleEn: 'Recommended For You', order: 2, visible: true, maxItems: 6, audience: 'all' },
      { key: 'featured', titleAr: 'إعلانات مميزة', titleEn: 'Featured Listings', order: 3, visible: true, maxItems: 10, audience: 'all' },
      { key: 'latest', titleAr: 'أحدث الإعلانات', titleEn: 'Latest Listings', order: 4, visible: true, maxItems: 20, audience: 'all' },
    ],
    bannerAutoPlaySeconds: 5,
    showNewUserWelcomeCard: true,
    personalizeByInterests: true,
  },
  themeTokens: {
    primaryColor: '#1E40AF',
    secondaryColor: '#0F172A',
    accentColor: '#F59E0B',
    promoBannerBg: '#1E3A8A',
    promoBannerText: '#FFFFFF',
  },
  textsConfig: {
    homeGreetingAr: 'أهلاً بك في صفقة ون',
    homeGreetingEn: 'Welcome to Deal One',
    searchPlaceholderAr: 'ابحث عن عقار، سيارة، خدمة، أو منتج...',
    searchPlaceholderEn: 'Search real estate, cars, services, or products...',
    addListingCtaAr: 'أضف إعلانك الآن',
    addListingCtaEn: 'Post Your Ad Now',
    maintenanceBannerAr: 'النظام تحت الصيانة المجدولة، سنعود قريباً.',
    maintenanceBannerEn: 'The platform is undergoing scheduled maintenance.',
  },
  mediaLimits: {
    maxImagesPerListing: 10,
    maxImageSizeMb: 15,
    maxVideosPerListing: 1,
    maxVideoSizeMb: 60,
    maxVideoDurationSec: 90,
    allowedImageTypes: ['image/jpeg', 'image/png', 'image/webp'],
    allowedVideoTypes: ['video/mp4', 'video/quicktime'],
    maxListingsPerSeller: 50,
  },
  emergencySwitches: {
    maintenanceMode: false,
    maintenanceMessageAr: 'النظام تحت الصيانة مؤقتاً، يرجى المحاولة لاحقاً.',
    maintenanceMessageEn: 'System is temporarily under maintenance. Please try again later.',
    disableListingCreation: false,
    disableChat: false,
    disableVideoUpload: false,
    disabledSections: [],
  },
};
