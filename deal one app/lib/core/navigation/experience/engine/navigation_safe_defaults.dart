import 'package:market_space/core/navigation/experience/domain/navigation_experience_models.dart';
import 'package:market_space/core/routing/route_names.dart';

/// Authoritative local safe defaults for the Navigation & App Experience System.
///
/// Covers:
/// - Global Drawer (global hub functions only)
/// - 12 Section Bottom Navigations (6 sections x Buyer/Seller, 5 destinations each)
/// - 12 Section Drawers (complementary section-specific items per section & role)
class NavigationSafeDefaults {
  NavigationSafeDefaults._();

  static NavigationExperienceConfig build() {
    return NavigationExperienceConfig(
      version: 1,
      etag: 'local-safe-defaults-v1',
      environment: 'production',
      globalDrawerItems: _globalDrawerItems(),
      sectionBottomNavs: _sectionBottomNavs(),
      sectionDrawers: _sectionDrawers(),
      maintenanceRules: const [],
      featureFlags: const {},
    );
  }

  static List<NavigationDestinationConfig> _globalDrawerItems() => const [
        NavigationDestinationConfig(
          id: 'global_profile',
          labelAr: 'الملف الشخصي',
          labelEn: 'Profile & Account',
          iconKey: 'person',
          route: RouteNames.profile,
          order: 0,
          group: 'account',
        ),
        NavigationDestinationConfig(
          id: 'global_buyer_hub',
          labelAr: 'بوابة الشراء والنشاط',
          labelEn: 'Buyer Hub & Activity',
          iconKey: 'orders',
          route: RouteNames.activityHub,
          order: 1,
          group: 'gateways',
        ),
        NavigationDestinationConfig(
          id: 'global_seller_hub',
          labelAr: 'بوابة البيع',
          labelEn: 'Seller Center',
          iconKey: 'storefront',
          route: RouteNames.sellerCenter,
          order: 2,
          requiresAuth: true,
          group: 'gateways',
        ),
        NavigationDestinationConfig(
          id: 'global_favorites',
          labelAr: 'المفضلة العامة',
          labelEn: 'Global Favorites',
          iconKey: 'favorite',
          route: RouteNames.favorites,
          order: 3,
          group: 'discovery',
        ),
        NavigationDestinationConfig(
          id: 'global_nearby_map',
          labelAr: 'الخريطة القريبة',
          labelEn: 'Global Nearby Map',
          iconKey: 'map',
          route: '/maps',
          order: 4,
          group: 'discovery',
        ),
        NavigationDestinationConfig(
          id: 'global_reels',
          labelAr: 'ريلز ديل وان',
          labelEn: 'Global Reels',
          iconKey: 'reels',
          route: '/reels',
          order: 5,
          group: 'discovery',
        ),
        NavigationDestinationConfig(
          id: 'global_chat',
          labelAr: 'المحادثات',
          labelEn: 'Conversations',
          iconKey: 'chat_bubble',
          route: '/conversations',
          order: 6,
          badgeKey: 'chat_unread',
          requiresAuth: true,
          group: 'communication',
        ),
        NavigationDestinationConfig(
          id: 'global_transactions',
          labelAr: 'مركز المعاملات',
          labelEn: 'Transaction Center',
          iconKey: 'transactions',
          route: '/transactions',
          order: 7,
          requiresAuth: true,
          group: 'finance',
        ),
        NavigationDestinationConfig(
          id: 'global_support',
          labelAr: 'مركز الدعم',
          labelEn: 'Help & Support',
          iconKey: 'support_agent',
          route: RouteNames.helpCenter,
          order: 8,
          group: 'system',
        ),
        NavigationDestinationConfig(
          id: 'global_settings',
          labelAr: 'الإعدادات',
          labelEn: 'Settings',
          iconKey: 'settings',
          route: RouteNames.settings,
          order: 9,
          group: 'system',
        ),
      ];

  /// 12 distinct 5-destination Bottom Navigation configurations (6 sections x 2 roles).
  static Map<String, Map<String, List<NavigationDestinationConfig>>> _sectionBottomNavs() => {
        MarketplaceSection.realEstate.slug: {
          'buyer': const [
            NavigationDestinationConfig(id: 're_b_discover', labelAr: 'اكتشف', labelEn: 'Discover', iconKey: 'explore', route: RouteNames.realEstate, order: 0),
            NavigationDestinationConfig(id: 're_b_map', labelAr: 'الخريطة', labelEn: 'Map', iconKey: 'map', route: RouteNames.realEstateMap, order: 1),
            NavigationDestinationConfig(id: 're_b_tours', labelAr: 'جولات', labelEn: 'Tours', iconKey: 'tours', route: RouteNames.realEstateReels, order: 2),
            NavigationDestinationConfig(id: 're_b_viewings', labelAr: 'معايناتي', labelEn: 'My Viewings', iconKey: 'viewings', route: RouteNames.inspectionAppointments, order: 3, requiresAuth: true),
            NavigationDestinationConfig(id: 're_b_requests', labelAr: 'طلباتي', labelEn: 'My Requests', iconKey: 'orders', route: RouteNames.realEstateOrders, order: 4, requiresAuth: true),
          ],
          'seller': const [
            NavigationDestinationConfig(id: 're_s_dash', labelAr: 'لوحتي', labelEn: 'Dashboard', iconKey: 'dashboard', route: '/seller-center?section=real-estate&tab=0', order: 0, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 're_s_list', labelAr: 'عقاراتي', labelEn: 'Properties', iconKey: 'apartment', route: '/seller-center?section=real-estate&tab=1', order: 1, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 're_s_add', labelAr: 'إضافة', labelEn: 'Add', iconKey: 'add_circle', route: '/create-listing?category=real-estate', order: 2, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 're_s_orders', labelAr: 'المعاينات', labelEn: 'Viewings', iconKey: 'event_note', route: '/seller-center?section=real-estate&tab=6', order: 3, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 're_s_chat', labelAr: 'المحادثات', labelEn: 'Chat', iconKey: 'chat_bubble', route: '/seller-center?section=real-estate&tab=4', order: 4, badgeKey: 'chat_unread', requiresSellerCapability: true),
          ],
        },
        MarketplaceSection.homeAppliances.slug: {
          'buyer': const [
            NavigationDestinationConfig(id: 'ha_b_stores', labelAr: 'المتاجر', labelEn: 'Stores', iconKey: 'storefront', route: RouteNames.appliancesAllStores, order: 0),
            NavigationDestinationConfig(id: 'ha_b_orders', labelAr: 'طلباتي', labelEn: 'Orders', iconKey: 'orders', route: '/sections/home-appliances/orders', order: 1),
            NavigationDestinationConfig(id: 'ha_b_home', labelAr: 'الأجهزة', labelEn: 'Home & Living', iconKey: 'chair', route: RouteNames.homeAppliances, order: 2),
            NavigationDestinationConfig(id: 'ha_b_chat', labelAr: 'المحادثات', labelEn: 'Chat', iconKey: 'chat_bubble', route: '/conversations?category=home-appliances', order: 3, badgeKey: 'chat_unread'),
            NavigationDestinationConfig(id: 'ha_b_fav', labelAr: 'المفضلة', labelEn: 'Favorites', iconKey: 'favorite', route: '/sections/home-appliances/favorites', order: 4),
          ],
          'seller': const [
            NavigationDestinationConfig(id: 'ha_s_studio', labelAr: 'الاستوديو', labelEn: 'Studio', iconKey: 'dashboard', route: RouteNames.appliancesSellerStudio, order: 0, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'ha_s_inv', labelAr: 'المخزون', labelEn: 'Inventory', iconKey: 'inventory', route: RouteNames.appliancesPriceInventory, order: 1, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'ha_s_add', labelAr: 'إضافة', labelEn: 'Add', iconKey: 'add_circle', route: '/create-listing?category=home-appliances', order: 2, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'ha_s_orders', labelAr: 'الطلبات', labelEn: 'Orders', iconKey: 'orders', route: '/home-appliances/seller-studio?tab=3', order: 3, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'ha_s_chat', labelAr: 'المحادثات', labelEn: 'Chat', iconKey: 'chat_bubble', route: '/conversations?category=home-appliances', order: 4, badgeKey: 'chat_unread', requiresSellerCapability: true),
          ],
        },
        MarketplaceSection.cars.slug: {
          'buyer': const [
            NavigationDestinationConfig(id: 'car_b_browse', labelAr: 'تصفح', labelEn: 'Browse', iconKey: 'search', route: RouteNames.carsBrowse, order: 0),
            NavigationDestinationConfig(id: 'car_b_map', labelAr: 'المعارض', labelEn: 'Showrooms', iconKey: 'map', route: '/maps?category=cars', order: 1),
            NavigationDestinationConfig(id: 'car_b_home', labelAr: 'السيارات', labelEn: 'Cars', iconKey: 'directions_car', route: RouteNames.cars, order: 2),
            NavigationDestinationConfig(id: 'car_b_chat', labelAr: 'المحادثات', labelEn: 'Chat', iconKey: 'chat_bubble', route: '/conversations?category=cars', order: 3, badgeKey: 'chat_unread'),
            NavigationDestinationConfig(id: 'car_b_fav', labelAr: 'المفضلة', labelEn: 'Favorites', iconKey: 'favorite', route: '/sections/cars/favorites', order: 4),
          ],
          'seller': const [
            NavigationDestinationConfig(id: 'car_s_dash', labelAr: 'لوحتي', labelEn: 'Dashboard', iconKey: 'dashboard', route: '/seller-center?section=cars&tab=0', order: 0, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'car_s_fleet', labelAr: 'سياراتي', labelEn: 'My Cars', iconKey: 'directions_car', route: '/seller-center?section=cars&tab=1', order: 1, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'car_s_add', labelAr: 'إضافة', labelEn: 'Add', iconKey: 'add_circle', route: '/create-listing?category=cars', order: 2, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'car_s_orders', labelAr: 'الطلبات', labelEn: 'Requests', iconKey: 'orders', route: '/seller-center?section=cars&tab=6', order: 3, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'car_s_chat', labelAr: 'المحادثات', labelEn: 'Chat', iconKey: 'chat_bubble', route: '/seller-center?section=cars&tab=4', order: 4, badgeKey: 'chat_unread', requiresSellerCapability: true),
          ],
        },
        MarketplaceSection.services.slug: {
          'buyer': const [
            NavigationDestinationConfig(id: 'srv_b_cat', labelAr: 'الكتالوج', labelEn: 'Catalog', iconKey: 'grid_view', route: RouteNames.homeServicesCatalog, order: 0),
            NavigationDestinationConfig(id: 'srv_b_book', labelAr: 'حجوزاتي', labelEn: 'Bookings', iconKey: 'event_note', route: RouteNames.homeServicesBookings, order: 1),
            NavigationDestinationConfig(id: 'srv_b_home', labelAr: 'الخدمات', labelEn: 'Services', iconKey: 'engineering', route: RouteNames.homeServices, order: 2),
            NavigationDestinationConfig(id: 'srv_b_chat', labelAr: 'المحادثات', labelEn: 'Chat', iconKey: 'chat_bubble', route: '/conversations?category=home-services', order: 3, badgeKey: 'chat_unread'),
            NavigationDestinationConfig(id: 'srv_b_fav', labelAr: 'المفضلة', labelEn: 'Favorites', iconKey: 'favorite', route: RouteNames.homeServicesFavorites, order: 4),
          ],
          'seller': const [
            NavigationDestinationConfig(id: 'srv_s_dash', labelAr: 'لوحتي', labelEn: 'Dashboard', iconKey: 'dashboard', route: '/seller-center?section=home-services&tab=0', order: 0, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'srv_s_list', labelAr: 'خدماتي', labelEn: 'My Services', iconKey: 'engineering', route: '/seller-center?section=home-services&tab=1', order: 1, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'srv_s_add', labelAr: 'إضافة', labelEn: 'Add', iconKey: 'add_circle', route: '/create-listing?category=home-services', order: 2, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'srv_s_book', labelAr: 'الحجوزات', labelEn: 'Bookings', iconKey: 'event_note', route: '/seller-center?section=home-services&tab=6', order: 3, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'srv_s_chat', labelAr: 'المحادثات', labelEn: 'Chat', iconKey: 'chat_bubble', route: '/seller-center?section=home-services&tab=4', order: 4, badgeKey: 'chat_unread', requiresSellerCapability: true),
          ],
        },
        MarketplaceSection.buildingMaterials.slug: {
          'buyer': const [
            NavigationDestinationConfig(id: 'bm_b_cat', labelAr: 'التصنيفات', labelEn: 'Categories', iconKey: 'grid_view', route: RouteNames.buildingMaterialsCategories, order: 0),
            NavigationDestinationConfig(id: 'bm_b_rfq', labelAr: 'عروض أسعار', labelEn: 'RFQ', iconKey: 'rfq', route: RouteNames.buildingMaterialsRfq, order: 1),
            NavigationDestinationConfig(id: 'bm_b_home', labelAr: 'مواد البناء', labelEn: 'Materials', iconKey: 'construction', route: RouteNames.buildingMaterials, order: 2),
            NavigationDestinationConfig(id: 'bm_b_cart', labelAr: 'السلة', labelEn: 'Cart', iconKey: 'shopping_cart', route: RouteNames.buildingMaterialsCart, order: 3, badgeKey: 'cart_count'),
            NavigationDestinationConfig(id: 'bm_b_orders', labelAr: 'طلباتي', labelEn: 'Orders', iconKey: 'orders', route: RouteNames.buildingMaterialsOrders, order: 4),
          ],
          'seller': const [
            NavigationDestinationConfig(id: 'bm_s_dash', labelAr: 'لوحتي', labelEn: 'Dashboard', iconKey: 'dashboard', route: '/seller-center?section=building-materials&tab=0', order: 0, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'bm_s_inv', labelAr: 'منتجاتي', labelEn: 'Products', iconKey: 'inventory', route: '/seller-center?section=building-materials&tab=1', order: 1, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'bm_s_add', labelAr: 'إضافة', labelEn: 'Add', iconKey: 'add_circle', route: '/create-listing?category=building-materials', order: 2, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'bm_s_rfq', labelAr: 'طلبات الأسعار', labelEn: 'RFQs', iconKey: 'rfq', route: RouteNames.buildingMaterialsRfq, order: 3, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'bm_s_chat', labelAr: 'المحادثات', labelEn: 'Chat', iconKey: 'chat_bubble', route: '/seller-center?section=building-materials&tab=4', order: 4, badgeKey: 'chat_unread', requiresSellerCapability: true),
          ],
        },
        MarketplaceSection.fashion.slug: {
          'buyer': const [
            NavigationDestinationConfig(id: 'fsh_b_cat', labelAr: 'التصنيفات', labelEn: 'Categories', iconKey: 'grid_view', route: RouteNames.fashionCategories, order: 0),
            NavigationDestinationConfig(id: 'fsh_b_cart', labelAr: 'السلة', labelEn: 'Bag', iconKey: 'shopping_cart', route: RouteNames.fashionCart, order: 1, badgeKey: 'cart_count'),
            NavigationDestinationConfig(id: 'fsh_b_home', labelAr: 'الأزياء', labelEn: 'Fashion', iconKey: 'checkroom', route: RouteNames.fashion, order: 2),
            NavigationDestinationConfig(id: 'fsh_b_orders', labelAr: 'طلباتي', labelEn: 'Orders', iconKey: 'orders', route: '/sections/fashion/orders', order: 3),
            NavigationDestinationConfig(id: 'fsh_b_fav', labelAr: 'المفضلة', labelEn: 'Wishlist', iconKey: 'favorite', route: '/sections/fashion/favorites', order: 4),
          ],
          'seller': const [
            NavigationDestinationConfig(id: 'fsh_s_dash', labelAr: 'لوحتي', labelEn: 'Dashboard', iconKey: 'dashboard', route: '/seller-center?section=fashion&tab=0', order: 0, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'fsh_s_items', labelAr: 'منتجاتي', labelEn: 'Catalog', iconKey: 'checkroom', route: '/seller-center?section=fashion&tab=1', order: 1, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'fsh_s_add', labelAr: 'إضافة', labelEn: 'Add', iconKey: 'add_circle', route: '/create-listing?category=fashion', order: 2, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'fsh_s_orders', labelAr: 'الطلبات', labelEn: 'Orders', iconKey: 'orders', route: '/seller-center?section=fashion&tab=6', order: 3, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'fsh_s_chat', labelAr: 'المحادثات', labelEn: 'Chat', iconKey: 'chat_bubble', route: '/seller-center?section=fashion&tab=4', order: 4, badgeKey: 'chat_unread', requiresSellerCapability: true),
          ],
        },
      };

  /// 12 complementary Section Drawer configurations (6 sections x Buyer/Seller).
  static Map<String, Map<String, List<NavigationDestinationConfig>>> _sectionDrawers() => {
        MarketplaceSection.realEstate.slug: {
          'buyer': const [
            NavigationDestinationConfig(id: 're_d_b_fav', labelAr: 'المفضلة العقارية', labelEn: 'Real Estate Favorites', iconKey: 'favorite', route: RouteNames.realEstateFavorites, order: 0),
            NavigationDestinationConfig(id: 're_d_b_cmp', labelAr: 'العقارات المحفوظة للمقارنة', labelEn: 'Compare Properties', iconKey: 'compare', route: RouteNames.compare, order: 1),
            NavigationDestinationConfig(id: 're_d_b_hist', labelAr: 'سجل المشاهدة', labelEn: 'Recently Viewed', iconKey: 'history', route: RouteNames.myActivity, order: 2),
            NavigationDestinationConfig(id: 're_d_b_req', labelAr: 'طلب البحث عن عقار', labelEn: 'Property Search Request', iconKey: 'search', route: RouteNames.myRequests, order: 3, requiresAuth: true),
            NavigationDestinationConfig(id: 're_d_b_offers', labelAr: 'عروض الأسعار والتفاوض', labelEn: 'Offers & Negotiations', iconKey: 'rfq', route: RouteNames.buyerTransactionCenter, order: 4, requiresAuth: true),
            NavigationDestinationConfig(id: 're_d_b_docs', labelAr: 'العقود والمستندات', labelEn: 'Contracts & Documents', iconKey: 'contracts', route: '/transactions/buyer?tab=contracts', order: 5, requiresAuth: true),
            NavigationDestinationConfig(id: 're_d_b_tx', labelAr: 'سجل المعاملات', labelEn: 'Transactions History', iconKey: 'transactions', route: RouteNames.buyerTransactionCenter, order: 6, requiresAuth: true),
            NavigationDestinationConfig(id: 're_d_b_sup', labelAr: 'الدعم العقاري', labelEn: 'Real Estate Support', iconKey: 'support_agent', route: '/support?category=real-estate', order: 7),
          ],
          'seller': const [
            NavigationDestinationConfig(id: 're_d_s_list', labelAr: 'إدارة العقارات', labelEn: 'Manage Properties', iconKey: 'apartment', route: '/seller-center?section=real-estate&tab=1', order: 0, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 're_d_s_add', labelAr: 'إضافة عقار جديد', labelEn: 'Add Property', iconKey: 'add_circle', route: '/create-listing?category=real-estate', order: 1, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 're_d_s_view', labelAr: 'جدول المعاينات', labelEn: 'Viewings Schedule', iconKey: 'event_note', route: '/seller-center?section=real-estate&tab=6', order: 2, requiresSellerCapability: true),
          ],
        },
        MarketplaceSection.homeAppliances.slug: {
          'buyer': const [
            NavigationDestinationConfig(id: 'ha_d_b_stores', labelAr: 'متاجر الأجهزة والديكور', labelEn: 'Appliances Stores', iconKey: 'storefront', route: RouteNames.appliancesAllStores, order: 0),
            NavigationDestinationConfig(id: 'ha_d_b_cmp', labelAr: 'مقارنة المنتجات', labelEn: 'Compare Products', iconKey: 'grid_view', route: RouteNames.compare, order: 1),
          ],
          'seller': const [
            NavigationDestinationConfig(id: 'ha_d_s_studio', labelAr: 'استوديو البائع', labelEn: 'Seller Studio', iconKey: 'dashboard', route: RouteNames.appliancesSellerStudio, order: 0, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'ha_d_s_inv', labelAr: 'الأسعار والمخزون', labelEn: 'Price & Inventory', iconKey: 'inventory', route: RouteNames.appliancesPriceInventory, order: 1, requiresSellerCapability: true),
          ],
        },
        MarketplaceSection.cars.slug: {
          'buyer': const [
            NavigationDestinationConfig(id: 'car_d_b_browse', labelAr: 'تصفح السيارات', labelEn: 'Browse Cars', iconKey: 'directions_car', route: RouteNames.carsBrowse, order: 0),
            NavigationDestinationConfig(id: 'car_d_b_cmp', labelAr: 'مقارنة السيارات', labelEn: 'Compare Cars', iconKey: 'grid_view', route: RouteNames.compare, order: 1),
          ],
          'seller': const [
            NavigationDestinationConfig(id: 'car_d_s_fleet', labelAr: 'إدارة أسطول السيارات', labelEn: 'Manage Cars', iconKey: 'directions_car', route: '/seller-center?section=cars&tab=1', order: 0, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'car_d_s_add', labelAr: 'إضافة سيارة', labelEn: 'Add Car', iconKey: 'add_circle', route: '/create-listing?category=cars', order: 1, requiresSellerCapability: true),
          ],
        },
        MarketplaceSection.services.slug: {
          'buyer': const [
            NavigationDestinationConfig(id: 'srv_d_b_book', labelAr: 'حجز خدمة جديدة', labelEn: 'Book a Service', iconKey: 'event_note', route: RouteNames.homeServicesBookingWizard, order: 0),
            NavigationDestinationConfig(id: 'srv_d_b_my', labelAr: 'حجوزاتي الحالية', labelEn: 'My Bookings', iconKey: 'orders', route: RouteNames.homeServicesBookings, order: 1),
          ],
          'seller': const [
            NavigationDestinationConfig(id: 'srv_d_s_list', labelAr: 'إدارة خدماتي', labelEn: 'Manage Services', iconKey: 'engineering', route: '/seller-center?section=home-services&tab=1', order: 0, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'srv_d_s_book', labelAr: 'طلبات الحجز الواردة', labelEn: 'Incoming Bookings', iconKey: 'event_note', route: '/seller-center?section=home-services&tab=6', order: 1, requiresSellerCapability: true),
          ],
        },
        MarketplaceSection.buildingMaterials.slug: {
          'buyer': const [
            NavigationDestinationConfig(id: 'bm_d_b_rfq', labelAr: 'طلب عرض سعر (RFQ)', labelEn: 'Request for Quote', iconKey: 'rfq', route: RouteNames.buildingMaterialsRfq, order: 0),
            NavigationDestinationConfig(id: 'bm_d_b_cart', labelAr: 'سلة مواد البناء', labelEn: 'Materials Cart', iconKey: 'shopping_cart', route: RouteNames.buildingMaterialsCart, order: 1),
          ],
          'seller': const [
            NavigationDestinationConfig(id: 'bm_d_s_inv', labelAr: 'مخزون مواد البناء', labelEn: 'Materials Inventory', iconKey: 'inventory', route: '/seller-center?section=building-materials&tab=1', order: 0, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'bm_d_s_rfq', labelAr: 'عروض الأسعار الواردة', labelEn: 'Incoming RFQs', iconKey: 'rfq', route: RouteNames.buildingMaterialsRfq, order: 1, requiresSellerCapability: true),
          ],
        },
        MarketplaceSection.fashion.slug: {
          'buyer': const [
            NavigationDestinationConfig(id: 'fsh_d_b_cat', labelAr: 'تصفح التصنيفات', labelEn: 'Browse Categories', iconKey: 'grid_view', route: RouteNames.fashionCategories, order: 0),
            NavigationDestinationConfig(id: 'fsh_d_b_cart', labelAr: 'حقيبة التسوق', labelEn: 'Shopping Bag', iconKey: 'shopping_cart', route: RouteNames.fashionCart, order: 1),
          ],
          'seller': const [
            NavigationDestinationConfig(id: 'fsh_d_s_cat', labelAr: 'إدارة منتجات الأزياء', labelEn: 'Manage Fashion Catalog', iconKey: 'checkroom', route: '/seller-center?section=fashion&tab=1', order: 0, requiresSellerCapability: true),
            NavigationDestinationConfig(id: 'fsh_d_s_add', labelAr: 'إضافة منتج أزياء', labelEn: 'Add Fashion Item', iconKey: 'add_circle', route: '/create-listing?category=fashion', order: 1, requiresSellerCapability: true),
          ],
        },
      };
}
