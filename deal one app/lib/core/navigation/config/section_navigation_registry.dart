import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/navigation/config/floating_action_config.dart';
import 'package:market_space/core/navigation/config/navigation_item_config.dart';
import 'package:market_space/core/navigation/config/section_navigation_config.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';

/// Authoritative dynamic navigation configuration registry for Deal One.
///
/// Builds independent, category-isolated navigation configurations for all 6
/// marketplace sections based on verified backend [AccountCapabilities]:
/// - Buyer / non-activated accounts see `Favorites` in slot 5.
/// - Activated sellers/providers see their category-specific seller action
///   (`My Listings`, `My Services`, or `My Products`) in slot 5.
/// - Real Estate removes `Reels` from Bottom Navigation and places `Chat` in slot 4.
class SectionNavigationRegistry {
  static const String homeTabId = 'home';
  static const String exploreTabId = 'explore';
  static const String categoriesTabId = 'categories';
  static const String mapTabId = 'map';
  static const String ordersTabId = 'orders';
  static const String chatTabId = 'chat';
  static const String myBookingsTabId = 'my_bookings';
  static const String priceRequestsTabId = 'price_requests';
  static const String cartTabId = 'cart';
  static const String maintenanceTabId = 'maintenance';
  static const String favoritesTabId = 'favorites';
  static const String myListingsTabId = 'my_listings';
  static const String addListingTabId = 'add_listing';
  static const String myServicesTabId = 'my_services';
  static const String myProductsTabId = 'my_products';
  static const String searchTabId = 'search';
  static const String myRequestsTabId = 'my_requests';
  static const String myConsultationsTabId = 'my_consultations';
  static const String requestsTabId = 'requests';
  static const String myProjectsTabId = 'my_projects';
  static const String dashboardTabId = 'dashboard';

  static const SectionNavigationConfig defaultConfig = SectionNavigationConfig(
    sectionId: 'deal_one',
    sectionName: 'DealOne',
    items: [
      NavigationItemConfig(
        id: homeTabId,
        label: 'الرئيسية',
        labelEn: 'Home',
        activeIcon: Icons.home_rounded,
        inactiveIcon: Icons.home_outlined,
        destination: RouteNames.root,
      ),
      NavigationItemConfig(
        id: categoriesTabId,
        label: 'الأقسام',
        labelEn: 'Categories',
        activeIcon: Icons.grid_view_rounded,
        inactiveIcon: Icons.grid_view_outlined,
        destination: RouteNames.search,
      ),
      NavigationItemConfig(
        id: favoritesTabId,
        label: 'المفضلة',
        labelEn: 'Favorites',
        activeIcon: Icons.favorite_rounded,
        inactiveIcon: Icons.favorite_border_rounded,
        destination: RouteNames.favorites,
      ),
      NavigationItemConfig(
        id: 'profile',
        label: 'حسابي',
        labelEn: 'Profile',
        activeIcon: Icons.person_rounded,
        inactiveIcon: Icons.person_outline_rounded,
        destination: RouteNames.profile,
      ),
    ],
    floatingAction: FloatingActionConfig(
      id: 'add_listing',
      label: 'أضف إعلانك',
      icon: Icons.add,
      onPressedRoute: RouteNames.createListing,
    ),
  );

  static NavigationItemConfig _favoritesItem(String sectionId) {
    return NavigationItemConfig(
      id: favoritesTabId,
      label: 'المفضلة',
      labelEn: 'Favorites',
      activeIcon: Icons.favorite_rounded,
      inactiveIcon: Icons.favorite_border_rounded,
      destination: RouteNames.scopedFavoritesFor(sectionId),
      requiredCapability: NavigationCapability.none,
      visibilityRule: NavigationVisibilityRule.buyerOnly,
      categoryContext: sectionId,
    );
  }

  /// Resolves the dynamic navigation configuration for [sectionId] using
  /// verified backend [capabilities].
  static SectionNavigationConfig resolveConfig(
    String sectionId,
    AccountCapabilities capabilities, {
    bool forceBuyerMode = false,
  }) {
    final normalized = MapCategoryRegistry.normalizeSlug(sectionId);
    if (sectionId == 'deal_one') return defaultConfig;

    switch (normalized) {
      case MapCategoryRegistry.realEstateSlug:
        return _buildRealEstateConfig(
          capabilities,
          forceBuyerMode: forceBuyerMode,
        );
      case MapCategoryRegistry.servicesSlug:
        return _buildServicesConfig(
          capabilities,
          forceBuyerMode: forceBuyerMode,
        );
      case MapCategoryRegistry.buildingMaterialsSlug:
        return _buildBuildingMaterialsConfig(capabilities);
      case MapCategoryRegistry.homeAppliancesSlug:
        return _buildHomeAppliancesConfig(
          capabilities,
          forceBuyerMode: forceBuyerMode,
        );
      case MapCategoryRegistry.carsSlug:
        return _buildCarsConfig(capabilities);
      case MapCategoryRegistry.fashionSlug:
        return _buildFashionConfig(capabilities);
      default:
        return defaultConfig;
    }
  }

  /// A. Real Estate & Lands (RTL 5-slot order):
  /// - Buyer mode: 1. Map | 2. Orders | 3. Home (center) | 4. Chat | 5. Favorites
  /// - Seller mode: 1. الرئيسية (Dashboard) | 2. عقاراتي (My Listings) | 3. إضافة (+) (center) | 4. الطلبات (Orders) | 5. المحادثات (Chat)
  static SectionNavigationConfig _buildRealEstateConfig(
    AccountCapabilities capabilities, {
    bool forceBuyerMode = false,
  }) {
    const slug = MapCategoryRegistry.realEstateSlug;
    final isActivated = capabilities.canManageRealEstateListings;
    final showSellerSlot = isActivated && !forceBuyerMode;

    if (showSellerSlot) {
      return SectionNavigationConfig(
        sectionId: slug,
        sectionName: 'العقارات والأراضي',
        items: [
          NavigationItemConfig(
            id: homeTabId,
            label: 'الرئيسية',
            labelEn: 'Dashboard',
            activeIcon: Icons.dashboard_rounded,
            inactiveIcon: Icons.dashboard_outlined,
            destination: RouteNames.sellerCenterTabFor(
              sectionSlug: slug,
              tab: 0,
            ),
            requiredCapability: NavigationCapability.manageRealEstateListings,
            visibilityRule: NavigationVisibilityRule.sellerOnly,
            categoryContext: slug,
            requiresPermission: true,
          ),
          NavigationItemConfig(
            id: myListingsTabId,
            label: 'عقاراتي',
            labelEn: 'My Properties',
            activeIcon: Icons.apartment_rounded,
            inactiveIcon: Icons.apartment_outlined,
            destination: RouteNames.sellerCenterTabFor(
              sectionSlug: slug,
              tab: 1,
            ),
            requiredCapability: NavigationCapability.manageRealEstateListings,
            visibilityRule: NavigationVisibilityRule.sellerOnly,
            categoryContext: slug,
            requiresPermission: true,
          ),
          NavigationItemConfig(
            id: addListingTabId,
            label: 'إضافة',
            labelEn: 'Add',
            activeIcon: Icons.add_circle_rounded,
            inactiveIcon: Icons.add_circle_outline_rounded,
            destination: RouteNames.createListingFor(slug),
            requiredCapability: NavigationCapability.manageRealEstateListings,
            visibilityRule: NavigationVisibilityRule.sellerOnly,
            categoryContext: slug,
            requiresPermission: true,
          ),
          NavigationItemConfig(
            id: ordersTabId,
            label: 'الطلبات',
            labelEn: 'Orders',
            activeIcon: Icons.event_note_rounded,
            inactiveIcon: Icons.event_note_outlined,
            destination: RouteNames.sellerCenterTabFor(
              sectionSlug: slug,
              tab: 6,
            ),
            categoryContext: slug,
          ),
          NavigationItemConfig(
            id: chatTabId,
            label: 'المحادثات',
            labelEn: 'Chat',
            activeIcon: Icons.chat_bubble_rounded,
            inactiveIcon: Icons.chat_bubble_outline_rounded,
            destination: RouteNames.sellerCenterTabFor(
              sectionSlug: slug,
              tab: 4,
            ),
            badgeKey: 'chat_unread',
            categoryContext: slug,
          ),
        ],
        floatingAction: FloatingActionConfig(
          id: 'create_real_estate_listing',
          label: 'أضف عقارك',
          icon: Icons.add,
          onPressedRoute: RouteNames.createListingFor(slug),
        ),
      );
    }

    return SectionNavigationConfig(
      sectionId: slug,
      sectionName: 'العقارات والأراضي',
      items: const [
        NavigationItemConfig(
          id: homeTabId,
          label: 'اكتشف',
          labelEn: 'Discover',
          activeIcon: Icons.explore_rounded,
          inactiveIcon: Icons.explore_outlined,
          destination: RouteNames.realEstate,
          categoryContext: slug,
        ),
        NavigationItemConfig(
          id: mapTabId,
          label: 'الخريطة',
          labelEn: 'Map',
          activeIcon: Icons.map_rounded,
          inactiveIcon: Icons.map_outlined,
          destination: RouteNames.realEstateMap,
          categoryContext: slug,
        ),
        NavigationItemConfig(
          id: exploreTabId,
          label: 'جولات',
          labelEn: 'Tours',
          activeIcon: Icons.play_circle_rounded,
          inactiveIcon: Icons.play_circle_outline_rounded,
          destination: RouteNames.realEstateReels,
          categoryContext: slug,
        ),
        NavigationItemConfig(
          id: myBookingsTabId,
          label: 'معايناتي',
          labelEn: 'My Viewings',
          activeIcon: Icons.event_note_rounded,
          inactiveIcon: Icons.event_note_outlined,
          destination: RouteNames.inspectionAppointments,
          categoryContext: slug,
        ),
        NavigationItemConfig(
          id: ordersTabId,
          label: 'طلباتي',
          labelEn: 'My Requests',
          activeIcon: Icons.receipt_long_rounded,
          inactiveIcon: Icons.receipt_long_outlined,
          destination: RouteNames.realEstateOrders,
          categoryContext: slug,
        ),
      ],
      floatingAction: null,
    );
  }

  /// B. Engineering Services (Strict 5-tab Buyer / Seller Mode Separation):
  /// - Buyer mode: 1. Discover | 2. Search | 3. My Requests | 4. Conversations | 5. Favorites
  /// - Seller mode: 1. Dashboard | 2. My Services | 3. Requests | 4. Conversations | 5. My Projects
  static SectionNavigationConfig _buildServicesConfig(
    AccountCapabilities capabilities, {
    bool forceBuyerMode = false,
  }) {
    const slug = MapCategoryRegistry.servicesSlug;
    final isActivated = capabilities.canManageEngineeringServices;
    final showSellerBar = isActivated && !forceBuyerMode;

    if (showSellerBar) {
      return SectionNavigationConfig(
        sectionId: slug,
        sectionName: 'الخدمات والهندسة',
        items: const [
          NavigationItemConfig(
            id: dashboardTabId,
            label: 'لوحة التحكم',
            labelEn: 'Dashboard',
            activeIcon: Icons.dashboard_rounded,
            inactiveIcon: Icons.dashboard_outlined,
            destination: RouteNames.engineeringSellerDashboard,
            requiredCapability: NavigationCapability.manageEngineeringServices,
            visibilityRule: NavigationVisibilityRule.sellerOnly,
            categoryContext: slug,
            requiresPermission: true,
          ),
          NavigationItemConfig(
            id: myServicesTabId,
            label: 'خدماتي',
            labelEn: 'My Services',
            activeIcon: Icons.engineering_rounded,
            inactiveIcon: Icons.engineering_outlined,
            destination: RouteNames.engineeringSellerServices,
            requiredCapability: NavigationCapability.manageEngineeringServices,
            visibilityRule: NavigationVisibilityRule.sellerOnly,
            categoryContext: slug,
            requiresPermission: true,
          ),
          NavigationItemConfig(
            id: requestsTabId,
            label: 'الطلبات',
            labelEn: 'Requests',
            activeIcon: Icons.assignment_rounded,
            inactiveIcon: Icons.assignment_outlined,
            destination: RouteNames.engineeringSellerRequests,
            requiredCapability: NavigationCapability.manageEngineeringServices,
            visibilityRule: NavigationVisibilityRule.sellerOnly,
            badgeKey: 'incoming_bookings_services',
            categoryContext: slug,
            requiresPermission: true,
          ),
          NavigationItemConfig(
            id: chatTabId,
            label: 'المحادثات',
            labelEn: 'Conversations',
            activeIcon: Icons.chat_bubble_rounded,
            inactiveIcon: Icons.chat_bubble_outline_rounded,
            destination: RouteNames.engineeringSellerConversations,
            requiredCapability: NavigationCapability.manageEngineeringServices,
            visibilityRule: NavigationVisibilityRule.sellerOnly,
            badgeKey: 'chat_unread',
            categoryContext: slug,
            requiresPermission: true,
          ),
          NavigationItemConfig(
            id: myProjectsTabId,
            label: 'مشاريعي',
            labelEn: 'My Projects',
            activeIcon: Icons.architecture_rounded,
            inactiveIcon: Icons.architecture_outlined,
            destination: RouteNames.engineeringSellerProjects,
            requiredCapability: NavigationCapability.manageEngineeringServices,
            visibilityRule: NavigationVisibilityRule.sellerOnly,
            categoryContext: slug,
            requiresPermission: true,
          ),
        ],
        floatingAction: FloatingActionConfig(
          id: 'create_service',
          label: 'أضف خدمة',
          icon: Icons.add,
          onPressedRoute: RouteNames.createListingFor(
            slug,
            listingKind: 'service',
          ),
        ),
      );
    }

    return const SectionNavigationConfig(
      sectionId: slug,
      sectionName: 'الخدمات والهندسة',
      items: [
        NavigationItemConfig(
          id: homeTabId,
          label: 'اكتشف',
          labelEn: 'Discover',
          activeIcon: Icons.explore_rounded,
          inactiveIcon: Icons.explore_outlined,
          destination: RouteNames.homeServices,
          categoryContext: slug,
        ),
        NavigationItemConfig(
          id: searchTabId,
          label: 'بحث',
          labelEn: 'Search',
          activeIcon: Icons.search_rounded,
          inactiveIcon: Icons.search_outlined,
          destination: RouteNames.engineeringSearch,
          categoryContext: slug,
        ),
        NavigationItemConfig(
          id: myRequestsTabId,
          label: 'طلباتي',
          labelEn: 'My Requests',
          activeIcon: Icons.receipt_long_rounded,
          inactiveIcon: Icons.receipt_long_outlined,
          destination: RouteNames.engineeringMyRequests,
          categoryContext: slug,
        ),
        NavigationItemConfig(
          id: myConsultationsTabId,
          label: 'استشاراتي',
          labelEn: 'My Consultations',
          activeIcon: Icons.event_available_rounded,
          inactiveIcon: Icons.event_available_outlined,
          destination: RouteNames.engineeringConsultations,
          categoryContext: slug,
        ),
        NavigationItemConfig(
          id: chatTabId,
          label: 'المحادثات',
          labelEn: 'Conversations',
          activeIcon: Icons.chat_bubble_rounded,
          inactiveIcon: Icons.chat_bubble_outline_rounded,
          destination: RouteNames.engineeringConversations,
          badgeKey: 'chat_unread',
          categoryContext: slug,
        ),
      ],
      floatingAction: null,
    );
  }

  /// C. Building Materials & Infrastructure ("مواد البناء والتأسيس"):
  /// Buyer RTL 5-slot order:
  /// 1. الرئيسية (Home) | 2. الأقسام (Categories) | 3. + طلب مقايسة (Center RFQ) | 4. طلباتي (Orders/RFQ) | 5. المحادثات (Chat)
  static SectionNavigationConfig _buildBuildingMaterialsConfig(
    AccountCapabilities capabilities,
  ) {
    const slug = MapCategoryRegistry.buildingMaterialsSlug;
    final isActivated = capabilities.canManageBuildingMaterialsProducts;

    return SectionNavigationConfig(
      sectionId: slug,
      sectionName: 'مواد البناء والتأسيس',
      items: [
        const NavigationItemConfig(
          id: homeTabId,
          label: 'الرئيسية',
          labelEn: 'Home',
          activeIcon: Icons.home_rounded,
          inactiveIcon: Icons.home_outlined,
          destination: RouteNames.buildingMaterials,
          categoryContext: slug,
        ),
        NavigationItemConfig(
          id: categoriesTabId,
          label: 'الأقسام',
          labelEn: 'Categories',
          activeIcon: Icons.grid_view_rounded,
          inactiveIcon: Icons.grid_view_outlined,
          destination: RouteNames.sectionCategoriesFor(slug),
          categoryContext: slug,
        ),
        NavigationItemConfig(
          id: priceRequestsTabId,
          label: 'طلب مقايسة',
          labelEn: 'Request Quote',
          activeIcon: Icons.add_rounded,
          inactiveIcon: Icons.add_rounded,
          destination: RouteNames.activityHubFor(
            tab: 'rfq',
            categorySlug: slug,
          ),
          categoryContext: slug,
        ),
        NavigationItemConfig(
          id: ordersTabId,
          label: 'طلباتي',
          labelEn: 'My Orders',
          activeIcon: Icons.request_quote_rounded,
          inactiveIcon: Icons.request_quote_outlined,
          destination: RouteNames.activityHubFor(
            tab: 'orders',
            categorySlug: slug,
          ),
          badgeKey: 'orders_pending',
          categoryContext: slug,
        ),
        NavigationItemConfig(
          id: chatTabId,
          label: 'المحادثات',
          labelEn: 'Chat',
          activeIcon: Icons.chat_bubble_rounded,
          inactiveIcon: Icons.chat_bubble_outline_rounded,
          destination: RouteNames.conversations,
          badgeKey: 'chat_unread',
          categoryContext: slug,
        ),
      ],
      floatingAction: isActivated
          ? FloatingActionConfig(
              id: 'create_material_product',
              label: 'أضف منتج',
              icon: Icons.add,
              onPressedRoute: RouteNames.createListingFor(
                slug,
                listingKind: 'product',
              ),
            )
          : FloatingActionConfig(
              id: 'create_material_rfq',
              label: 'طلب مقايسة',
              icon: Icons.add,
              onPressedRoute: RouteNames.activityHubFor(
                tab: 'rfq',
                categorySlug: slug,
              ),
            ),
    );
  }

  /// D. Appliances & Decor (RTL 5-slot order):
  /// - Buyer mode: 1. الأقسام | 2. الخريطة | 3. الرئيسية (center) | 4. السلة | 5. المفضلة
  /// - Seller mode: 1. الرئيسية | 2. منتجاتي | 3. إضافة (+) (center) | 4. السلة | 5. المحادثات
  /// D. Appliances & Decor (Strict Buyer / Seller Mode Separation):
  /// - Buyer mode: 1. الرئيسية | 2. الأقسام | 3. السلة | 4. طلباتي | 5. المحادثات
  /// - Seller mode: 1. الرئيسية | 2. منتجاتي | 3. إضافة | 4. الطلبات | 5. المحادثات
  static SectionNavigationConfig _buildHomeAppliancesConfig(
    AccountCapabilities capabilities, {
    bool forceBuyerMode = false,
  }) {
    const slug = MapCategoryRegistry.homeAppliancesSlug;
    final isActivated = capabilities.canManageAppliancesListings;
    final showSellerBar = isActivated && !forceBuyerMode;

    if (showSellerBar) {
      return SectionNavigationConfig(
        sectionId: slug,
        sectionName: 'الأجهزة والديكور',
        items: [
          NavigationItemConfig(
            id: homeTabId,
            label: 'الرئيسية',
            labelEn: 'Home',
            activeIcon: Icons.dashboard_rounded,
            inactiveIcon: Icons.dashboard_outlined,
            destination: RouteNames.homeAppliances,
            requiredCapability: NavigationCapability.manageAppliancesListings,
            visibilityRule: NavigationVisibilityRule.sellerOnly,
            categoryContext: slug,
            requiresPermission: true,
          ),
          NavigationItemConfig(
            id: myListingsTabId,
            label: 'منتجاتي',
            labelEn: 'My Products',
            activeIcon: Icons.inventory_2_rounded,
            inactiveIcon: Icons.inventory_2_outlined,
            destination: RouteNames.appliancesSellerStudioTab(1),
            requiredCapability: NavigationCapability.manageAppliancesListings,
            visibilityRule: NavigationVisibilityRule.sellerOnly,
            categoryContext: slug,
            requiresPermission: true,
          ),
          NavigationItemConfig(
            id: addListingTabId,
            label: 'إضافة',
            labelEn: 'Add',
            activeIcon: Icons.add_circle_rounded,
            inactiveIcon: Icons.add_circle_outline_rounded,
            destination: RouteNames.createListingFor(slug),
            requiredCapability: NavigationCapability.manageAppliancesListings,
            visibilityRule: NavigationVisibilityRule.sellerOnly,
            categoryContext: slug,
            requiresPermission: true,
          ),
          NavigationItemConfig(
            id: ordersTabId,
            label: 'الطلبات',
            labelEn: 'Orders',
            activeIcon: Icons.receipt_long_rounded,
            inactiveIcon: Icons.receipt_long_outlined,
            destination: RouteNames.appliancesSellerStudioTab(3),
            requiredCapability: NavigationCapability.manageAppliancesListings,
            visibilityRule: NavigationVisibilityRule.sellerOnly,
            categoryContext: slug,
            requiresPermission: true,
          ),
          NavigationItemConfig(
            id: chatTabId,
            label: 'المحادثات',
            labelEn: 'Chat',
            activeIcon: Icons.chat_bubble_rounded,
            inactiveIcon: Icons.chat_bubble_outline,
            destination: RouteNames.appliancesSellerStudioTab(4),
            badgeKey: 'unread_messages',
            categoryContext: slug,
          ),
        ],
      );
    }

    return SectionNavigationConfig(
      sectionId: slug,
      sectionName: 'الأجهزة والديكور',
      items: [
        const NavigationItemConfig(
          id: homeTabId,
          label: 'اكتشف',
          labelEn: 'Discover',
          activeIcon: Icons.explore_rounded,
          inactiveIcon: Icons.explore_outlined,
          destination: RouteNames.homeAppliances,
          categoryContext: slug,
        ),
        const NavigationItemConfig(
          id: 'stores',
          label: 'المتاجر',
          labelEn: 'Stores',
          activeIcon: Icons.storefront_rounded,
          inactiveIcon: Icons.storefront_outlined,
          destination: RouteNames.appliancesAllStores,
          categoryContext: slug,
        ),
        const NavigationItemConfig(
          id: 'shop_the_look',
          label: 'نسّق مساحتك',
          labelEn: 'Shop the Look',
          activeIcon: Icons.auto_awesome_rounded,
          inactiveIcon: Icons.auto_awesome_outlined,
          destination: RouteNames.appliancesShopTheLook,
          categoryContext: slug,
        ),
        const NavigationItemConfig(
          id: cartTabId,
          label: 'السلة',
          labelEn: 'Cart',
          activeIcon: Icons.shopping_cart_rounded,
          inactiveIcon: Icons.shopping_cart_outlined,
          destination: RouteNames.appliancesCart,
          badgeKey: 'cart_count',
          categoryContext: slug,
        ),
        NavigationItemConfig(
          id: ordersTabId,
          label: 'طلباتي',
          labelEn: 'My Orders',
          activeIcon: Icons.receipt_long_rounded,
          inactiveIcon: Icons.receipt_long_outlined,
          destination: '${RouteNames.myOrders}?categorySlug=$slug',
          categoryContext: slug,
        ),
      ],
    );
  }

  /// E. Cars & Maintenance:
  /// 1. Home | 2. Explore | 3. Map | 4. Maintenance | 5. My Services / My Listings (activated) / Favorites (buyer)
  static SectionNavigationConfig _buildCarsConfig(
    AccountCapabilities capabilities,
  ) {
    const slug = MapCategoryRegistry.carsSlug;
    final isMaintenanceProvider =
        capabilities.canManageAutomotiveMaintenanceServices;
    final isCarSeller = capabilities.canManageAutomotiveListings;

    return SectionNavigationConfig(
      sectionId: slug,
      sectionName: 'السيارات والصيانة',
      items: [
        const NavigationItemConfig(
          id: exploreTabId,
          label: 'استكشف',
          labelEn: 'Explore',
          activeIcon: Icons.explore_rounded,
          inactiveIcon: Icons.explore_outlined,
          destination: RouteNames.search,
          categoryContext: slug,
        ),
        NavigationItemConfig(
          id: mapTabId,
          label: 'الخريطة',
          labelEn: 'Map',
          activeIcon: Icons.map_rounded,
          inactiveIcon: Icons.map_outlined,
          destination: RouteNames.categoryMapFor(slug),
          categoryContext: slug,
        ),
        const NavigationItemConfig(
          id: homeTabId,
          label: 'الرئيسية',
          labelEn: 'Home',
          activeIcon: Icons.home_rounded,
          inactiveIcon: Icons.home_outlined,
          destination: RouteNames.cars,
          categoryContext: slug,
        ),
        NavigationItemConfig(
          id: maintenanceTabId,
          label: 'الصيانة',
          labelEn: 'Maintenance',
          activeIcon: Icons.car_repair_rounded,
          inactiveIcon: Icons.car_repair_outlined,
          destination: '/cars/maintenance',
          categoryContext: slug,
        ),
        if (isMaintenanceProvider)
          NavigationItemConfig(
            id: myServicesTabId,
            label: 'خدماتي',
            labelEn: 'My Services',
            activeIcon: Icons.build_circle_rounded,
            inactiveIcon: Icons.build_circle_outlined,
            destination: RouteNames.sellerManagementFor(slug, 'services'),
            requiredCapability:
                NavigationCapability.manageAutomotiveMaintenanceServices,
            visibilityRule: NavigationVisibilityRule.sellerOnly,
            categoryContext: slug,
            requiresPermission: true,
          )
        else if (isCarSeller)
          NavigationItemConfig(
            id: myListingsTabId,
            label: 'إعلاناتي',
            labelEn: 'My Listings',
            activeIcon: Icons.directions_car_rounded,
            inactiveIcon: Icons.directions_car_outlined,
            destination: RouteNames.sellerManagementFor(slug, 'listings'),
            requiredCapability: NavigationCapability.manageAutomotiveListings,
            visibilityRule: NavigationVisibilityRule.sellerOnly,
            categoryContext: slug,
            requiresPermission: true,
          )
        else
          _favoritesItem(slug),
      ],
      floatingAction: isMaintenanceProvider
          ? FloatingActionConfig(
              id: 'create_maintenance_service',
              label: 'أضف خدمة صيانة',
              icon: Icons.add,
              onPressedRoute: RouteNames.createListingFor(
                slug,
                listingKind: 'service',
              ),
            )
          : (isCarSeller
                ? FloatingActionConfig(
                    id: 'create_car_listing',
                    label: 'أضف سيارتك',
                    icon: Icons.add,
                    onPressedRoute: RouteNames.createListingFor(slug),
                  )
                : null),
    );
  }

  /// F. Fashion & Accessories:
  /// 1. Home | 2. Categories | 3. Map | 4. Cart (only if supported) | 5. My Listings (activated) / Favorites (buyer)
  static SectionNavigationConfig _buildFashionConfig(
    AccountCapabilities capabilities,
  ) {
    const slug = MapCategoryRegistry.fashionSlug;
    final isActivated = capabilities.canManageFashionListings;
    final showCart = capabilities.hasCapability(
      NavigationCapability.useSavedCart,
    );

    return SectionNavigationConfig(
      sectionId: slug,
      sectionName: 'الأزياء والإكسسوارات',
      items: [
        NavigationItemConfig(
          id: categoriesTabId,
          label: 'الأقسام',
          labelEn: 'Categories',
          activeIcon: Icons.grid_view_rounded,
          inactiveIcon: Icons.grid_view_outlined,
          destination: RouteNames.sectionCategoriesFor(slug),
          categoryContext: slug,
        ),
        NavigationItemConfig(
          id: mapTabId,
          label: 'الخريطة',
          labelEn: 'Map',
          activeIcon: Icons.map_rounded,
          inactiveIcon: Icons.map_outlined,
          destination: RouteNames.categoryMapFor(slug),
          categoryContext: slug,
        ),
        const NavigationItemConfig(
          id: homeTabId,
          label: 'الرئيسية',
          labelEn: 'Home',
          activeIcon: Icons.home_rounded,
          inactiveIcon: Icons.home_outlined,
          destination: RouteNames.fashion,
          categoryContext: slug,
        ),
        if (showCart)
          NavigationItemConfig(
            id: cartTabId,
            label: 'السلة',
            labelEn: 'Cart',
            activeIcon: Icons.shopping_bag_rounded,
            inactiveIcon: Icons.shopping_bag_outlined,
            destination: RouteNames.activityHubFor(
              tab: 'cart',
              categorySlug: slug,
            ),
            requiredCapability: NavigationCapability.useSavedCart,
            visibilityRule: NavigationVisibilityRule.whenSupported,
            badgeKey: 'cart_count',
            categoryContext: slug,
          ),
        if (isActivated)
          NavigationItemConfig(
            id: myListingsTabId,
            label: 'إعلاناتي',
            labelEn: 'My Listings',
            activeIcon: Icons.checkroom_rounded,
            inactiveIcon: Icons.checkroom_outlined,
            destination: RouteNames.sellerManagementFor(slug, 'listings'),
            requiredCapability: NavigationCapability.manageFashionListings,
            visibilityRule: NavigationVisibilityRule.sellerOnly,
            categoryContext: slug,
            requiresPermission: true,
          )
        else
          _favoritesItem(slug),
      ],
      floatingAction: isActivated
          ? FloatingActionConfig(
              id: 'create_fashion_listing',
              label: 'أضف إعلانك',
              icon: Icons.add,
              onPressedRoute: RouteNames.createListingFor(slug),
            )
          : null,
    );
  }

  /// Default (buyer-safe) static getters preserved for backward compatibility.
  static SectionNavigationConfig get realEstateConfig => resolveConfig(
    MapCategoryRegistry.realEstateSlug,
    const AccountCapabilities.guest(),
  );

  static SectionNavigationConfig get servicesConfig => resolveConfig(
    MapCategoryRegistry.servicesSlug,
    const AccountCapabilities.guest(),
  );

  static SectionNavigationConfig get buildingMaterialsConfig => resolveConfig(
    MapCategoryRegistry.buildingMaterialsSlug,
    const AccountCapabilities.guest(),
  );

  static SectionNavigationConfig get homeAppliancesConfig => resolveConfig(
    MapCategoryRegistry.homeAppliancesSlug,
    const AccountCapabilities.guest(),
  );

  static SectionNavigationConfig get carsConfig => resolveConfig(
    MapCategoryRegistry.carsSlug,
    const AccountCapabilities.guest(),
  );

  static SectionNavigationConfig get fashionConfig => resolveConfig(
    MapCategoryRegistry.fashionSlug,
    const AccountCapabilities.guest(),
  );

  static SectionNavigationConfig getConfig(
    String sectionId, {
    AccountCapabilities capabilities = const AccountCapabilities.guest(),
  }) {
    return resolveConfig(sectionId, capabilities);
  }

  static List<SectionNavigationConfig> get sixCategoryConfigs => [
    realEstateConfig,
    servicesConfig,
    buildingMaterialsConfig,
    homeAppliancesConfig,
    carsConfig,
    fashionConfig,
  ];

  static List<SectionNavigationConfig> get allConfigs => [
    defaultConfig,
    ...sixCategoryConfigs,
  ];
}
