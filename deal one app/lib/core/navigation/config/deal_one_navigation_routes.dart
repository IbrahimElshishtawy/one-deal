import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/navigation/models/navigation_item.dart';
import 'package:market_space/core/routing/route_names.dart';

/// Single source of truth mapping Deal One's primary bottom navigation items
/// (Buyer and Verified Seller) to their real application routes and actions.
class DealOneNavigationRoutes {
  DealOneNavigationRoutes._();

  static const String menuItemId = 'menu';

  /// 5-slot primary bottom navigation bar for Buyers (RTL right-to-left):
  /// Favorites | Orders | Home (center cradle) | Profile | Menu (opens drawer)
  static const List<DealOneNavigationItem> primaryItems = [
    DealOneNavigationItem(
      tab: DealOneNavTab.favorites,
      labelAr: 'المفضلة',
      labelEn: 'Favorites',
      icon: Icons.favorite_border_rounded,
      activeIcon: Icons.favorite_rounded,
      route: RouteNames.favorites,
    ),
    DealOneNavigationItem(
      tab: DealOneNavTab.orders,
      labelAr: 'طلباتي',
      labelEn: 'Orders',
      icon: Icons.article_outlined,
      activeIcon: Icons.article_rounded,
      route: RouteNames.activityHub,
    ),
    DealOneNavigationItem(
      tab: DealOneNavTab.home,
      labelAr: 'الرئيسية',
      labelEn: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      route: RouteNames.root,
    ),
    DealOneNavigationItem(
      tab: DealOneNavTab.profile,
      labelAr: 'البروفايل',
      labelEn: 'Profile',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      route: RouteNames.profile,
    ),
    DealOneNavigationItem(
      tab: DealOneNavTab.home,
      customId: menuItemId,
      labelAr: 'القائمة',
      labelEn: 'Menu',
      icon: Icons.menu_rounded,
      activeIcon: Icons.menu_rounded,
      route: '',
    ),
  ];

  /// 5-tab primary bottom navigation bar for verified Sellers (RTL right-to-left):
  /// Listings (Seller Center) | Bookings (Incoming Maintenance/Services) | Home (center cradle) | Chat | Profile
  /// (Orders & Favorites remain accessible from the Navigation Drawer.)
  static const List<DealOneNavigationItem> sellerPrimaryItems = [
    DealOneNavigationItem(
      tab: DealOneNavTab.orders,
      customId: 'listings',
      labelAr: 'الإعلانات',
      labelEn: 'Listings',
      icon: Icons.real_estate_agent_outlined,
      activeIcon: Icons.real_estate_agent_rounded,
      route: RouteNames.sellerCenter,
    ),
    DealOneNavigationItem(
      tab: DealOneNavTab.favorites,
      customId: 'bookings',
      labelAr: 'الحجوزات',
      labelEn: 'Bookings',
      icon: Icons.calendar_month_outlined,
      activeIcon: Icons.calendar_month_rounded,
      route: '/seller/services/services?tab=incoming',
    ),
    DealOneNavigationItem(
      tab: DealOneNavTab.home,
      labelAr: 'الرئيسية',
      labelEn: 'Home',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
      route: RouteNames.root,
    ),
    DealOneNavigationItem(
      tab: DealOneNavTab.orders,
      customId: 'chat',
      labelAr: 'الشات',
      labelEn: 'Chat',
      icon: Icons.chat_bubble_outline_rounded,
      activeIcon: Icons.chat_bubble_rounded,
      route: RouteNames.conversations,
    ),
    DealOneNavigationItem(
      tab: DealOneNavTab.profile,
      labelAr: 'البروفايل',
      labelEn: 'Profile',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      route: RouteNames.profile,
    ),
  ];

  /// Maps a GoRouter [StatefulNavigationShell] branch index ([DealOneNavTab.index])
  /// to the corresponding visual slot index in [primaryItems].
  static int buyerActiveIndexForBranch(int branchIndex) {
    final tab = DealOneNavTab.fromIndex(branchIndex);
    final idx = primaryItems.indexWhere(
      (item) => item.customId == null && item.tab == tab,
    );
    return idx >= 0 ? idx : 2;
  }

  /// Authoritative single source of truth mapping a matched GoRouter location
  /// to the selected index in [sellerPrimaryItems] (never hardcoded per screen).
  static int sellerActiveIndexForLocation(String location) {
    final uri = Uri.tryParse(location);
    final path = uri?.path ?? location;

    if (path == RouteNames.profile) return 4;
    if (path.startsWith(RouteNames.conversations)) return 3;
    if (path == RouteNames.root || path.isEmpty) return 2;
    if (path.startsWith('/seller/') &&
        path.endsWith('/services') &&
        uri?.queryParameters['tab'] == 'incoming') {
      return 1;
    }
    if (path.startsWith(RouteNames.sellerCenter) ||
        path.startsWith('/seller/') ||
        path.startsWith(RouteNames.businessCenter)) {
      return 0;
    }
    return 2;
  }

  /// Returns true ONLY for top-level primary shell routes that own the
  /// bottom navigation bar. Nested detail, edit, and sub-pages hide it.
  static bool shouldShowPrimaryBottomBar(String location) {
    final path = (Uri.tryParse(location)?.path ?? location).trim();
    return path.isEmpty ||
        path == RouteNames.root ||
        path == RouteNames.favorites ||
        path == RouteNames.activityHub ||
        path == RouteNames.profile ||
        path == RouteNames.sellerCenter ||
        path == RouteNames.conversations;
  }

  /// Resolves a route path/URI (including deep links with query params)
  /// to the corresponding [DealOneNavTab], or `null` if the route is a
  /// detail/secondary screen outside the primary 4-tab shell.
  static DealOneNavTab? tabForLocation(String location) {
    final uri = Uri.tryParse(location);
    final path = uri?.path ?? location;

    if (path == RouteNames.root || path.isEmpty) {
      return DealOneNavTab.home;
    }
    if (path == RouteNames.favorites) {
      return DealOneNavTab.favorites;
    }
    if (path == RouteNames.activityHub) {
      final tabParam = uri?.queryParameters['tab']?.toLowerCase().trim();
      if (tabParam == 'favorites') {
        return DealOneNavTab.favorites;
      }
      return DealOneNavTab.orders;
    }
    if (path == RouteNames.profile) {
      return DealOneNavTab.profile;
    }
    return null;
  }

  static String routeForTab(DealOneNavTab tab) {
    final match = primaryItems.firstWhere(
      (item) => item.customId == null && item.tab == tab,
      orElse: () => primaryItems[2],
    );
    return match.route;
  }
}
