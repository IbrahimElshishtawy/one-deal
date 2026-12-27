import { NavigationExperiencePayload } from './navigation-experience.types';

export const ALLOWED_ROUTE_PREFIXES = [
  '/',
  '/real-estate',
  '/home-services',
  '/home-appliances',
  '/building-materials',
  '/cars',
  '/fashion',
  '/sections/',
  '/stores',
  '/seller-center',
  '/create-listing',
  '/maps',
  '/map',
  '/search',
  '/conversations',
  '/chat',
  '/favorites',
  '/activity-hub',
  '/transactions',
  '/profile',
  '/settings',
  '/support',
  '/reels',
  '/notifications',
  '/payments',
  '/addresses',
  '/orders',
  '/compare',
];

export function isAllowedNavigationRoute(route: string): boolean {
  const trimmed = (route || '').trim();
  if (!trimmed.startsWith('/')) return false;
  const pathOnly = trimmed.split('?')[0];
  if (pathOnly === '/') return true;
  return ALLOWED_ROUTE_PREFIXES.some(
    (prefix) => prefix !== '/' && pathOnly.startsWith(prefix),
  );
}

export const DEFAULT_NAVIGATION_EXPERIENCE: NavigationExperiencePayload = {
  globalDrawerItems: [
    { id: 'global_profile', labelAr: 'الملف الشخصي', labelEn: 'Profile & Account', iconKey: 'person', route: '/profile', order: 0, visible: true, enabled: true, group: 'account' },
    { id: 'global_buyer_hub', labelAr: 'بوابة الشراء والنشاط', labelEn: 'Buyer Hub & Activity', iconKey: 'orders', route: '/activity-hub', order: 1, visible: true, enabled: true, group: 'gateways' },
    { id: 'global_seller_hub', labelAr: 'بوابة البيع', labelEn: 'Seller Center', iconKey: 'storefront', route: '/seller-center', order: 2, visible: true, enabled: true, requiresAuth: true, group: 'gateways' },
    { id: 'global_favorites', labelAr: 'المفضلة العامة', labelEn: 'Global Favorites', iconKey: 'favorite', route: '/favorites', order: 3, visible: true, enabled: true, group: 'discovery' },
    { id: 'global_nearby_map', labelAr: 'الخريطة القريبة', labelEn: 'Global Nearby Map', iconKey: 'map', route: '/maps', order: 4, visible: true, enabled: true, group: 'discovery' },
    { id: 'global_reels', labelAr: 'ريلز ديل وان', labelEn: 'Global Reels', iconKey: 'reels', route: '/reels', order: 5, visible: true, enabled: true, group: 'discovery' },
    { id: 'global_chat', labelAr: 'المحادثات', labelEn: 'Conversations', iconKey: 'chat_bubble', route: '/conversations', order: 6, visible: true, enabled: true, badgeKey: 'chat_unread', requiresAuth: true, group: 'communication' },
    { id: 'global_transactions', labelAr: 'مركز المعاملات', labelEn: 'Transaction Center', iconKey: 'transactions', route: '/transactions', order: 7, visible: true, enabled: true, requiresAuth: true, group: 'finance' },
    { id: 'global_support', labelAr: 'مركز الدعم', labelEn: 'Help & Support', iconKey: 'support_agent', route: '/support', order: 8, visible: true, enabled: true, group: 'system' },
    { id: 'global_settings', labelAr: 'الإعدادات', labelEn: 'Settings', iconKey: 'settings', route: '/settings', order: 9, visible: true, enabled: true, group: 'system' },
  ],
  sectionBottomNavs: {
    'real-estate': {
      buyer: [
        { id: 're_b_discover', labelAr: 'اكتشف', labelEn: 'Discover', iconKey: 'explore', route: '/real-estate', order: 0, visible: true, enabled: true },
        { id: 're_b_map', labelAr: 'الخريطة', labelEn: 'Map', iconKey: 'map', route: '/real-estate/map', order: 1, visible: true, enabled: true },
        { id: 're_b_tours', labelAr: 'جولات', labelEn: 'Tours', iconKey: 'tours', route: '/real-estate/reels', order: 2, visible: true, enabled: true },
        { id: 're_b_viewings', labelAr: 'معايناتي', labelEn: 'My Viewings', iconKey: 'viewings', route: '/profile/inspections', order: 3, visible: true, enabled: true, requiresAuth: true },
        { id: 're_b_requests', labelAr: 'طلباتي', labelEn: 'My Requests', iconKey: 'orders', route: '/real-estate/orders', order: 4, visible: true, enabled: true, requiresAuth: true },
      ],
      seller: [
        { id: 're_s_dash', labelAr: 'لوحتي', labelEn: 'Dashboard', iconKey: 'dashboard', route: '/seller-center?section=real-estate&tab=0', order: 0, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 're_s_list', labelAr: 'عقاراتي', labelEn: 'Properties', iconKey: 'apartment', route: '/seller-center?section=real-estate&tab=1', order: 1, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 're_s_add', labelAr: 'إضافة', labelEn: 'Add', iconKey: 'add_circle', route: '/create-listing?category=real-estate', order: 2, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 're_s_orders', labelAr: 'المعاينات', labelEn: 'Viewings', iconKey: 'event_note', route: '/seller-center?section=real-estate&tab=6', order: 3, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 're_s_chat', labelAr: 'المحادثات', labelEn: 'Chat', iconKey: 'chat_bubble', route: '/seller-center?section=real-estate&tab=4', order: 4, visible: true, enabled: true, badgeKey: 'chat_unread', requiresSellerCapability: true },
      ],
    },
    'home-appliances': {
      buyer: [
        { id: 'ha_b_stores', labelAr: 'المتاجر', labelEn: 'Stores', iconKey: 'storefront', route: '/home-appliances/stores', order: 0, visible: true, enabled: true },
        { id: 'ha_b_orders', labelAr: 'طلباتي', labelEn: 'Orders', iconKey: 'orders', route: '/sections/home-appliances/orders', order: 1, visible: true, enabled: true },
        { id: 'ha_b_home', labelAr: 'الأجهزة', labelEn: 'Home & Living', iconKey: 'chair', route: '/home-appliances', order: 2, visible: true, enabled: true },
        { id: 'ha_b_chat', labelAr: 'المحادثات', labelEn: 'Chat', iconKey: 'chat_bubble', route: '/conversations?category=home-appliances', order: 3, visible: true, enabled: true, badgeKey: 'chat_unread' },
        { id: 'ha_b_fav', labelAr: 'المفضلة', labelEn: 'Favorites', iconKey: 'favorite', route: '/sections/home-appliances/favorites', order: 4, visible: true, enabled: true },
      ],
      seller: [
        { id: 'ha_s_studio', labelAr: 'الاستوديو', labelEn: 'Studio', iconKey: 'dashboard', route: '/home-appliances/seller-studio', order: 0, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'ha_s_inv', labelAr: 'المخزون', labelEn: 'Inventory', iconKey: 'inventory', route: '/home-appliances/seller-studio/price-inventory', order: 1, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'ha_s_add', labelAr: 'إضافة', labelEn: 'Add', iconKey: 'add_circle', route: '/create-listing?category=home-appliances', order: 2, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'ha_s_orders', labelAr: 'الطلبات', labelEn: 'Orders', iconKey: 'orders', route: '/home-appliances/seller-studio?tab=3', order: 3, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'ha_s_chat', labelAr: 'المحادثات', labelEn: 'Chat', iconKey: 'chat_bubble', route: '/conversations?category=home-appliances', order: 4, visible: true, enabled: true, badgeKey: 'chat_unread', requiresSellerCapability: true },
      ],
    },
    cars: {
      buyer: [
        { id: 'car_b_browse', labelAr: 'تصفح', labelEn: 'Browse', iconKey: 'search', route: '/cars/browse', order: 0, visible: true, enabled: true },
        { id: 'car_b_map', labelAr: 'المعارض', labelEn: 'Showrooms', iconKey: 'map', route: '/maps?category=cars', order: 1, visible: true, enabled: true },
        { id: 'car_b_home', labelAr: 'السيارات', labelEn: 'Cars', iconKey: 'directions_car', route: '/cars', order: 2, visible: true, enabled: true },
        { id: 'car_b_chat', labelAr: 'المحادثات', labelEn: 'Chat', iconKey: 'chat_bubble', route: '/conversations?category=cars', order: 3, visible: true, enabled: true, badgeKey: 'chat_unread' },
        { id: 'car_b_fav', labelAr: 'المفضلة', labelEn: 'Favorites', iconKey: 'favorite', route: '/sections/cars/favorites', order: 4, visible: true, enabled: true },
      ],
      seller: [
        { id: 'car_s_dash', labelAr: 'لوحتي', labelEn: 'Dashboard', iconKey: 'dashboard', route: '/seller-center?section=cars&tab=0', order: 0, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'car_s_fleet', labelAr: 'سياراتي', labelEn: 'My Cars', iconKey: 'directions_car', route: '/seller-center?section=cars&tab=1', order: 1, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'car_s_add', labelAr: 'إضافة', labelEn: 'Add', iconKey: 'add_circle', route: '/create-listing?category=cars', order: 2, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'car_s_orders', labelAr: 'الطلبات', labelEn: 'Requests', iconKey: 'orders', route: '/seller-center?section=cars&tab=6', order: 3, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'car_s_chat', labelAr: 'المحادثات', labelEn: 'Chat', iconKey: 'chat_bubble', route: '/seller-center?section=cars&tab=4', order: 4, visible: true, enabled: true, badgeKey: 'chat_unread', requiresSellerCapability: true },
      ],
    },
    'home-services': {
      buyer: [
        { id: 'srv_b_cat', labelAr: 'الكتالوج', labelEn: 'Catalog', iconKey: 'grid_view', route: '/home-services/catalog', order: 0, visible: true, enabled: true },
        { id: 'srv_b_book', labelAr: 'حجوزاتي', labelEn: 'Bookings', iconKey: 'event_note', route: '/home-services/bookings', order: 1, visible: true, enabled: true },
        { id: 'srv_b_home', labelAr: 'الخدمات', labelEn: 'Services', iconKey: 'engineering', route: '/home-services', order: 2, visible: true, enabled: true },
        { id: 'srv_b_chat', labelAr: 'المحادثات', labelEn: 'Chat', iconKey: 'chat_bubble', route: '/conversations?category=home-services', order: 3, visible: true, enabled: true, badgeKey: 'chat_unread' },
        { id: 'srv_b_fav', labelAr: 'المفضلة', labelEn: 'Favorites', iconKey: 'favorite', route: '/home-services/favorites', order: 4, visible: true, enabled: true },
      ],
      seller: [
        { id: 'srv_s_dash', labelAr: 'لوحتي', labelEn: 'Dashboard', iconKey: 'dashboard', route: '/seller-center?section=home-services&tab=0', order: 0, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'srv_s_list', labelAr: 'خدماتي', labelEn: 'My Services', iconKey: 'engineering', route: '/seller-center?section=home-services&tab=1', order: 1, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'srv_s_add', labelAr: 'إضافة', labelEn: 'Add', iconKey: 'add_circle', route: '/create-listing?category=home-services', order: 2, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'srv_s_book', labelAr: 'الحجوزات', labelEn: 'Bookings', iconKey: 'event_note', route: '/seller-center?section=home-services&tab=6', order: 3, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'srv_s_chat', labelAr: 'المحادثات', labelEn: 'Chat', iconKey: 'chat_bubble', route: '/seller-center?section=home-services&tab=4', order: 4, visible: true, enabled: true, badgeKey: 'chat_unread', requiresSellerCapability: true },
      ],
    },
    'building-materials': {
      buyer: [
        { id: 'bm_b_cat', labelAr: 'التصنيفات', labelEn: 'Categories', iconKey: 'grid_view', route: '/building-materials/categories', order: 0, visible: true, enabled: true },
        { id: 'bm_b_rfq', labelAr: 'عروض أسعار', labelEn: 'RFQ', iconKey: 'rfq', route: '/building-materials/rfq', order: 1, visible: true, enabled: true },
        { id: 'bm_b_home', labelAr: 'مواد البناء', labelEn: 'Materials', iconKey: 'construction', route: '/building-materials', order: 2, visible: true, enabled: true },
        { id: 'bm_b_cart', labelAr: 'السلة', labelEn: 'Cart', iconKey: 'shopping_cart', route: '/building-materials/cart', order: 3, visible: true, enabled: true, badgeKey: 'cart_count' },
        { id: 'bm_b_orders', labelAr: 'طلباتي', labelEn: 'Orders', iconKey: 'orders', route: '/building-materials/orders', order: 4, visible: true, enabled: true },
      ],
      seller: [
        { id: 'bm_s_dash', labelAr: 'لوحتي', labelEn: 'Dashboard', iconKey: 'dashboard', route: '/seller-center?section=building-materials&tab=0', order: 0, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'bm_s_inv', labelAr: 'منتجاتي', labelEn: 'Products', iconKey: 'inventory', route: '/seller-center?section=building-materials&tab=1', order: 1, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'bm_s_add', labelAr: 'إضافة', labelEn: 'Add', iconKey: 'add_circle', route: '/create-listing?category=building-materials', order: 2, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'bm_s_rfq', labelAr: 'طلبات الأسعار', labelEn: 'RFQs', iconKey: 'rfq', route: '/building-materials/rfq', order: 3, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'bm_s_chat', labelAr: 'المحادثات', labelEn: 'Chat', iconKey: 'chat_bubble', route: '/seller-center?section=building-materials&tab=4', order: 4, visible: true, enabled: true, badgeKey: 'chat_unread', requiresSellerCapability: true },
      ],
    },
    fashion: {
      buyer: [
        { id: 'fsh_b_cat', labelAr: 'التصنيفات', labelEn: 'Categories', iconKey: 'grid_view', route: '/fashion/categories', order: 0, visible: true, enabled: true },
        { id: 'fsh_b_cart', labelAr: 'السلة', labelEn: 'Bag', iconKey: 'shopping_cart', route: '/fashion/cart', order: 1, visible: true, enabled: true, badgeKey: 'cart_count' },
        { id: 'fsh_b_home', labelAr: 'الأزياء', labelEn: 'Fashion', iconKey: 'checkroom', route: '/fashion', order: 2, visible: true, enabled: true },
        { id: 'fsh_b_orders', labelAr: 'طلباتي', labelEn: 'Orders', iconKey: 'orders', route: '/sections/fashion/orders', order: 3, visible: true, enabled: true },
        { id: 'fsh_b_fav', labelAr: 'المفضلة', labelEn: 'Wishlist', iconKey: 'favorite', route: '/sections/fashion/favorites', order: 4, visible: true, enabled: true },
      ],
      seller: [
        { id: 'fsh_s_dash', labelAr: 'لوحتي', labelEn: 'Dashboard', iconKey: 'dashboard', route: '/seller-center?section=fashion&tab=0', order: 0, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'fsh_s_items', labelAr: 'منتجاتي', labelEn: 'Catalog', iconKey: 'checkroom', route: '/seller-center?section=fashion&tab=1', order: 1, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'fsh_s_add', labelAr: 'إضافة', labelEn: 'Add', iconKey: 'add_circle', route: '/create-listing?category=fashion', order: 2, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'fsh_s_orders', labelAr: 'الطلبات', labelEn: 'Orders', iconKey: 'orders', route: '/seller-center?section=fashion&tab=6', order: 3, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'fsh_s_chat', labelAr: 'المحادثات', labelEn: 'Chat', iconKey: 'chat_bubble', route: '/seller-center?section=fashion&tab=4', order: 4, visible: true, enabled: true, badgeKey: 'chat_unread', requiresSellerCapability: true },
      ],
    },
  },
  sectionDrawers: {
    'real-estate': {
      buyer: [
        { id: 're_d_b_fav', labelAr: 'المفضلة العقارية', labelEn: 'Real Estate Favorites', iconKey: 'favorite', route: '/real-estate/favorites', order: 0, visible: true, enabled: true },
        { id: 're_d_b_cmp', labelAr: 'العقارات المحفوظة للمقارنة', labelEn: 'Compare Properties', iconKey: 'compare', route: '/compare', order: 1, visible: true, enabled: true },
        { id: 're_d_b_hist', labelAr: 'سجل المشاهدة', labelEn: 'Recently Viewed', iconKey: 'history', route: '/profile/activity', order: 2, visible: true, enabled: true },
        { id: 're_d_b_req', labelAr: 'طلب البحث عن عقار', labelEn: 'Property Search Request', iconKey: 'search', route: '/profile/requests', order: 3, visible: true, enabled: true, requiresAuth: true },
        { id: 're_d_b_offers', labelAr: 'عروض الأسعار والتفاوض', labelEn: 'Offers & Negotiations', iconKey: 'rfq', route: '/transactions/buyer', order: 4, visible: true, enabled: true, requiresAuth: true },
        { id: 're_d_b_docs', labelAr: 'العقود والمستندات', labelEn: 'Contracts & Documents', iconKey: 'contracts', route: '/transactions/buyer?tab=contracts', order: 5, visible: true, enabled: true, requiresAuth: true },
        { id: 're_d_b_tx', labelAr: 'سجل المعاملات', labelEn: 'Transactions History', iconKey: 'transactions', route: '/transactions/buyer', order: 6, visible: true, enabled: true, requiresAuth: true },
        { id: 're_d_b_sup', labelAr: 'الدعم العقاري', labelEn: 'Real Estate Support', iconKey: 'support_agent', route: '/support?category=real-estate', order: 7, visible: true, enabled: true },
      ],
      seller: [
        { id: 're_d_s_list', labelAr: 'إدارة العقارات', labelEn: 'Manage Properties', iconKey: 'apartment', route: '/seller-center?section=real-estate&tab=1', order: 0, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 're_d_s_add', labelAr: 'إضافة عقار جديد', labelEn: 'Add Property', iconKey: 'add_circle', route: '/create-listing?category=real-estate', order: 1, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 're_d_s_view', labelAr: 'جدول المعاينات', labelEn: 'Viewings Schedule', iconKey: 'event_note', route: '/seller-center?section=real-estate&tab=6', order: 2, visible: true, enabled: true, requiresSellerCapability: true },
      ],
    },
    'home-appliances': {
      buyer: [
        { id: 'ha_d_b_stores', labelAr: 'متاجر الأجهزة والديكور', labelEn: 'Appliances Stores', iconKey: 'storefront', route: '/home-appliances/stores', order: 0, visible: true, enabled: true },
        { id: 'ha_d_b_cmp', labelAr: 'مقارنة المنتجات', labelEn: 'Compare Products', iconKey: 'grid_view', route: '/compare', order: 1, visible: true, enabled: true },
      ],
      seller: [
        { id: 'ha_d_s_studio', labelAr: 'استوديو البائع', labelEn: 'Seller Studio', iconKey: 'dashboard', route: '/home-appliances/seller-studio', order: 0, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'ha_d_s_inv', labelAr: 'الأسعار والمخزون', labelEn: 'Price & Inventory', iconKey: 'inventory', route: '/home-appliances/seller-studio/price-inventory', order: 1, visible: true, enabled: true, requiresSellerCapability: true },
      ],
    },
    cars: {
      buyer: [
        { id: 'car_d_b_browse', labelAr: 'تصفح السيارات', labelEn: 'Browse Cars', iconKey: 'directions_car', route: '/cars/browse', order: 0, visible: true, enabled: true },
        { id: 'car_d_b_cmp', labelAr: 'مقارنة السيارات', labelEn: 'Compare Cars', iconKey: 'grid_view', route: '/compare', order: 1, visible: true, enabled: true },
      ],
      seller: [
        { id: 'car_d_s_fleet', labelAr: 'إدارة أسطول السيارات', labelEn: 'Manage Cars', iconKey: 'directions_car', route: '/seller-center?section=cars&tab=1', order: 0, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'car_d_s_add', labelAr: 'إضافة سيارة', labelEn: 'Add Car', iconKey: 'add_circle', route: '/create-listing?category=cars', order: 1, visible: true, enabled: true, requiresSellerCapability: true },
      ],
    },
    'home-services': {
      buyer: [
        { id: 'srv_d_b_book', labelAr: 'حجز خدمة جديدة', labelEn: 'Book a Service', iconKey: 'event_note', route: '/home-services/book', order: 0, visible: true, enabled: true },
        { id: 'srv_d_b_my', labelAr: 'حجوزاتي الحالية', labelEn: 'My Bookings', iconKey: 'orders', route: '/home-services/bookings', order: 1, visible: true, enabled: true },
      ],
      seller: [
        { id: 'srv_d_s_list', labelAr: 'إدارة خدماتي', labelEn: 'Manage Services', iconKey: 'engineering', route: '/seller-center?section=home-services&tab=1', order: 0, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'srv_d_s_book', labelAr: 'طلبات الحجز الواردة', labelEn: 'Incoming Bookings', iconKey: 'event_note', route: '/seller-center?section=home-services&tab=6', order: 1, visible: true, enabled: true, requiresSellerCapability: true },
      ],
    },
    'building-materials': {
      buyer: [
        { id: 'bm_d_b_rfq', labelAr: 'طلب عرض سعر (RFQ)', labelEn: 'Request for Quote', iconKey: 'rfq', route: '/building-materials/rfq', order: 0, visible: true, enabled: true },
        { id: 'bm_d_b_cart', labelAr: 'سلة مواد البناء', labelEn: 'Materials Cart', iconKey: 'shopping_cart', route: '/building-materials/cart', order: 1, visible: true, enabled: true },
      ],
      seller: [
        { id: 'bm_d_s_inv', labelAr: 'مخزون مواد البناء', labelEn: 'Materials Inventory', iconKey: 'inventory', route: '/seller-center?section=building-materials&tab=1', order: 0, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'bm_d_s_rfq', labelAr: 'عروض الأسعار الواردة', labelEn: 'Incoming RFQs', iconKey: 'rfq', route: '/building-materials/rfq', order: 1, visible: true, enabled: true, requiresSellerCapability: true },
      ],
    },
    fashion: {
      buyer: [
        { id: 'fsh_d_b_cat', labelAr: 'تصفح التصنيفات', labelEn: 'Browse Categories', iconKey: 'grid_view', route: '/fashion/categories', order: 0, visible: true, enabled: true },
        { id: 'fsh_d_b_cart', labelAr: 'حقيبة التسوق', labelEn: 'Shopping Bag', iconKey: 'shopping_cart', route: '/fashion/cart', order: 1, visible: true, enabled: true },
      ],
      seller: [
        { id: 'fsh_d_s_cat', labelAr: 'إدارة منتجات الأزياء', labelEn: 'Manage Fashion Catalog', iconKey: 'checkroom', route: '/seller-center?section=fashion&tab=1', order: 0, visible: true, enabled: true, requiresSellerCapability: true },
        { id: 'fsh_d_s_add', labelAr: 'إضافة منتج أزياء', labelEn: 'Add Fashion Item', iconKey: 'add_circle', route: '/create-listing?category=fashion', order: 1, visible: true, enabled: true, requiresSellerCapability: true },
      ],
    },
  },
  maintenanceRules: [],
};
