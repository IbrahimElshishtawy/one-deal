import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/navigation/context/context_navigation_models.dart';
import 'package:market_space/core/routing/route_names.dart';

/// Centralized Context-Aware Navigation Resolver.
/// Computes exact navigation visibility & items from:
/// (location, pageType, sectionSlug, userRole, isAuthenticated).
class ContextNavigationResolver {
  const ContextNavigationResolver._();

  /// Focused task pages that MUST NOT display a global Bottom Navigation Bar.
  static const Set<NavigationPageType> _focusedPagesWithoutBottomNav = {
    NavigationPageType.productDetails,
    NavigationPageType.checkout,
    NavigationPageType.chat,
    NavigationPageType.transactionDetails,
    NavigationPageType.settings,
  };

  /// Independent Section Navigation Configurations (zero cross-section mixing).
  static final Map<String, List<ContextNavItem>> _sectionConfigs = {
    'home-appliances': const [
      ContextNavItem(
        id: 'products',
        labelAr: 'منتجات',
        labelEn: 'Products',
        icon: Icons.kitchen_outlined,
        activeIcon: Icons.kitchen_rounded,
        route: '/home-appliances',
      ),
      ContextNavItem(
        id: 'stores',
        labelAr: 'متاجر',
        labelEn: 'Stores',
        icon: Icons.storefront_outlined,
        activeIcon: Icons.storefront_rounded,
        route: '/stores?section=home-appliances',
      ),
      ContextNavItem(
        id: 'offers',
        labelAr: 'عروض',
        labelEn: 'Offers',
        icon: Icons.local_offer_outlined,
        activeIcon: Icons.local_offer_rounded,
        route: '/search?category=home-appliances&offers=true',
      ),
      ContextNavItem(
        id: 'compare',
        labelAr: 'مقارنة',
        labelEn: 'Compare',
        icon: Icons.compare_arrows_outlined,
        activeIcon: Icons.compare_arrows_rounded,
        route: '/compare',
      ),
    ],
    'real-estate': const [
      ContextNavItem(
        id: 'properties',
        labelAr: 'عقارات',
        labelEn: 'Properties',
        icon: Icons.apartment_outlined,
        activeIcon: Icons.apartment_rounded,
        route: '/real-estate',
      ),
      ContextNavItem(
        id: 'search',
        labelAr: 'بحث',
        labelEn: 'Search',
        icon: Icons.search_outlined,
        activeIcon: Icons.search_rounded,
        route: '/search?category=real-estate',
      ),
      ContextNavItem(
        id: 'map',
        labelAr: 'خريطة',
        labelEn: 'Map',
        icon: Icons.map_outlined,
        activeIcon: Icons.map_rounded,
        route: '/real-estate/map',
      ),
      ContextNavItem(
        id: 'requests',
        labelAr: 'طلبات',
        labelEn: 'Requests',
        icon: Icons.assignment_outlined,
        activeIcon: Icons.assignment_rounded,
        route: '/transactions/buyer?section=real-estate',
        requiresAuth: true,
      ),
    ],
    'services': const [
      ContextNavItem(
        id: 'services',
        labelAr: 'خدمات',
        labelEn: 'Services',
        icon: Icons.engineering_outlined,
        activeIcon: Icons.engineering_rounded,
        route: '/services',
      ),
      ContextNavItem(
        id: 'providers',
        labelAr: 'مقدمو خدمات',
        labelEn: 'Providers',
        icon: Icons.groups_outlined,
        activeIcon: Icons.groups_rounded,
        route: '/stores?section=services',
      ),
      ContextNavItem(
        id: 'bookings',
        labelAr: 'حجوزات',
        labelEn: 'Bookings',
        icon: Icons.calendar_month_outlined,
        activeIcon: Icons.calendar_month_rounded,
        route: '/activity-hub?tab=bookings',
        requiresAuth: true,
      ),
    ],
    'cars': const [
      ContextNavItem(
        id: 'cars',
        labelAr: 'سيارات',
        labelEn: 'Cars',
        icon: Icons.directions_car_outlined,
        activeIcon: Icons.directions_car_rounded,
        route: '/cars',
      ),
      ContextNavItem(
        id: 'search',
        labelAr: 'بحث',
        labelEn: 'Search',
        icon: Icons.search_outlined,
        activeIcon: Icons.search_rounded,
        route: '/search?category=cars',
      ),
      ContextNavItem(
        id: 'compare',
        labelAr: 'مقارنة',
        labelEn: 'Compare',
        icon: Icons.compare_arrows_outlined,
        activeIcon: Icons.compare_arrows_rounded,
        route: '/compare',
      ),
    ],
    'fashion': const [
      ContextNavItem(
        id: 'products',
        labelAr: 'منتجات',
        labelEn: 'Products',
        icon: Icons.checkroom_outlined,
        activeIcon: Icons.checkroom_rounded,
        route: '/fashion',
      ),
      ContextNavItem(
        id: 'stores',
        labelAr: 'متاجر',
        labelEn: 'Stores',
        icon: Icons.store_outlined,
        activeIcon: Icons.store_rounded,
        route: '/stores?section=fashion',
      ),
      ContextNavItem(
        id: 'collections',
        labelAr: 'مجموعات',
        labelEn: 'Collections',
        icon: Icons.collections_outlined,
        activeIcon: Icons.collections_rounded,
        route: '/search?category=fashion&collections=true',
      ),
    ],
    'building-materials': const [
      ContextNavItem(
        id: 'materials',
        labelAr: 'مواد',
        labelEn: 'Materials',
        icon: Icons.construction_outlined,
        activeIcon: Icons.construction_rounded,
        route: '/building-materials',
      ),
      ContextNavItem(
        id: 'suppliers',
        labelAr: 'موردون',
        labelEn: 'Suppliers',
        icon: Icons.factory_outlined,
        activeIcon: Icons.factory_rounded,
        route: '/stores?section=building-materials',
      ),
      ContextNavItem(
        id: 'rfqs',
        labelAr: 'طلبات أسعار',
        labelEn: 'RFQs',
        icon: Icons.request_quote_outlined,
        activeIcon: Icons.request_quote_rounded,
        route: '/activity-hub?tab=rfqs',
        requiresAuth: true,
      ),
    ],
  };

  static const List<ContextNavItem> _sellerDashboardItems = [
    ContextNavItem(
      id: 'seller_dashboard',
      labelAr: 'لوحة البائع',
      labelEn: 'Dashboard',
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard_rounded,
      route: RouteNames.sellerCenter,
      requiresAuth: true,
      allowedRoles: {NavigationUserRole.seller, NavigationUserRole.admin},
    ),
    ContextNavItem(
      id: 'seller_listings',
      labelAr: 'إعلاناتي',
      labelEn: 'My Listings',
      icon: Icons.inventory_2_outlined,
      activeIcon: Icons.inventory_2_rounded,
      route: '/seller-center/all-products',
      requiresAuth: true,
      allowedRoles: {NavigationUserRole.seller, NavigationUserRole.admin},
    ),
    ContextNavItem(
      id: 'seller_orders',
      labelAr: 'الطلبات',
      labelEn: 'Orders',
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
      route: '/seller/orders',
      requiresAuth: true,
      allowedRoles: {NavigationUserRole.seller, NavigationUserRole.admin},
    ),
    ContextNavItem(
      id: 'seller_transactions',
      labelAr: 'المبيعات',
      labelEn: 'Sales',
      icon: Icons.payments_outlined,
      activeIcon: Icons.payments_rounded,
      route: '/transactions/seller',
      requiresAuth: true,
      allowedRoles: {NavigationUserRole.seller, NavigationUserRole.admin},
    ),
  ];

  static const List<ContextNavItem> _guestRootItems = [
    ContextNavItem(
      id: 'home',
      labelAr: 'الرئيسية',
      labelEn: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      route: RouteNames.root,
    ),
    ContextNavItem(
      id: 'search',
      labelAr: 'بحث',
      labelEn: 'Search',
      icon: Icons.search_outlined,
      activeIcon: Icons.search_rounded,
      route: '/search',
    ),
    ContextNavItem(
      id: 'login',
      labelAr: 'تسجيل الدخول',
      labelEn: 'Sign In',
      icon: Icons.login_outlined,
      activeIcon: Icons.login_rounded,
      route: RouteNames.login,
    ),
  ];

  static const List<ContextNavItem> _customerRootItems = [
    ContextNavItem(
      id: 'home',
      labelAr: 'الرئيسية',
      labelEn: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      route: RouteNames.root,
    ),
    ContextNavItem(
      id: 'favorites',
      labelAr: 'المفضلة',
      labelEn: 'Favorites',
      icon: Icons.favorite_outline_rounded,
      activeIcon: Icons.favorite_rounded,
      route: RouteNames.favorites,
      requiresAuth: true,
    ),
    ContextNavItem(
      id: 'orders',
      labelAr: 'الطلبات',
      labelEn: 'Orders',
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
      route: RouteNames.activityHub,
      requiresAuth: true,
    ),
    ContextNavItem(
      id: 'profile',
      labelAr: 'حسابي',
      labelEn: 'Profile',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      route: RouteNames.profile,
      requiresAuth: true,
    ),
  ];

  static NavigationPageType classifyPageType(String location) {
    final path = Uri.tryParse(location)?.path.toLowerCase() ?? location.toLowerCase();
    if (path == '/' || path.isEmpty) return NavigationPageType.homepage;
    if (path.contains('/checkout')) return NavigationPageType.checkout;
    if (path.contains('/listings/') ||
        path.contains('/universal-listings/') ||
        path.contains('/real-estate/detail')) {
      return NavigationPageType.productDetails;
    }
    if (path.startsWith('/conversations/')) return NavigationPageType.chat;
    if (path.startsWith('/transactions/') &&
        !path.endsWith('/buyer') &&
        !path.endsWith('/seller')) {
      return NavigationPageType.transactionDetails;
    }
    if (path.startsWith('/settings')) return NavigationPageType.settings;
    if (path.startsWith('/seller-center') || path.startsWith('/seller/')) {
      return NavigationPageType.sellerDashboard;
    }
    if (path.startsWith('/orders') || path.startsWith('/activity-hub')) {
      return NavigationPageType.orders;
    }
    if (path.startsWith('/search')) return NavigationPageType.searchResults;
    if (path.startsWith('/stores')) return NavigationPageType.storeProfile;
    if (path.startsWith('/profile')) return NavigationPageType.userProfile;
    return NavigationPageType.categoryListing;
  }

  static String? detectSectionSlug(String location) {
    final uri = Uri.tryParse(location);
    final path = (uri?.path ?? location).toLowerCase();
    final qp = uri?.queryParameters['section'] ?? uri?.queryParameters['category'];
    final candidate = (qp != null && qp.isNotEmpty) ? qp.toLowerCase() : path;

    if (candidate.contains('real-estate')) return 'real-estate';
    if (candidate.contains('home-appliances') || candidate.contains('appliances')) {
      return 'home-appliances';
    }
    if (candidate.contains('services') || candidate.contains('engineering')) {
      return 'services';
    }
    if (candidate.contains('building-materials') || candidate.contains('materials')) {
      return 'building-materials';
    }
    if (candidate.contains('cars') || candidate.contains('auto')) return 'cars';
    if (candidate.contains('fashion')) return 'fashion';
    return null;
  }

  static ResolvedNavigationConfig resolve(NavigationContext ctx) {
    final showBottomNav = !_focusedPagesWithoutBottomNav.contains(ctx.pageType);
    final showBackToSection =
        ctx.sectionSlug != null &&
        _focusedPagesWithoutBottomNav.contains(ctx.pageType);

    if (!showBottomNav) {
      return ResolvedNavigationConfig(
        showBottomNav: false,
        showBackToSection: showBackToSection,
        sectionSlug: ctx.sectionSlug,
        pageType: ctx.pageType,
        items: const [],
      );
    }

    List<ContextNavItem> rawItems;
    if (ctx.pageType == NavigationPageType.sellerDashboard &&
        (ctx.role == NavigationUserRole.seller ||
            ctx.role == NavigationUserRole.admin)) {
      rawItems = _sellerDashboardItems;
    } else if (ctx.sectionSlug != null &&
        _sectionConfigs.containsKey(ctx.sectionSlug)) {
      rawItems = _sectionConfigs[ctx.sectionSlug]!;
    } else if (!ctx.isAuthenticated || ctx.role == NavigationUserRole.guest) {
      rawItems = _guestRootItems;
    } else {
      rawItems = _customerRootItems;
    }

    // Filter out auth-only or role-restricted items for Guests / unauthorized roles
    final filtered = rawItems.where((item) {
      if (item.requiresAuth && !ctx.isAuthenticated) return false;
      return item.allowedRoles.contains(ctx.role);
    }).toList();

    return ResolvedNavigationConfig(
      showBottomNav: filtered.isNotEmpty,
      showBackToSection: showBackToSection,
      sectionSlug: ctx.sectionSlug,
      pageType: ctx.pageType,
      items: filtered,
    );
  }
}
