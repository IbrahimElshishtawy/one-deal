import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/routing/route_names.dart';

/// Validates remote navigation routes against known Deal One routes so that
/// malformed or unauthorized remote config entries can never crash GoRouter
/// or expose non-existent screens.
class NavigationRouteValidator {
  NavigationRouteValidator._();

  static const Set<String> _exactAllowedRoutes = {
    RouteNames.root,
    RouteNames.realEstate,
    RouteNames.realEstateFavorites,
    RouteNames.realEstateOrders,
    RouteNames.homeServices,
    RouteNames.homeServicesCatalog,
    RouteNames.homeServicesBookings,
    RouteNames.homeServicesFavorites,
    RouteNames.homeServicesBookingWizard,
    RouteNames.homeAppliances,
    RouteNames.appliancesSellerStudio,
    RouteNames.appliancesPriceInventory,
    RouteNames.appliancesAllStores,
    RouteNames.appliancesShopTheLook,
    RouteNames.spacePlannerHome,
    RouteNames.spacePlannerCreate,
    RouteNames.appliancesSavedDesigns,
    RouteNames.appliancesWarrantyInvoices,
    RouteNames.appliancesReturns,
    RouteNames.appliancesRecentlyViewed,
    RouteNames.appliancesSupport,
    RouteNames.appliancesCart,
    RouteNames.buildingMaterials,
    RouteNames.buildingMaterialsCategories,
    RouteNames.buildingMaterialsCart,
    RouteNames.buildingMaterialsOrders,
    RouteNames.buildingMaterialsRfq,
    RouteNames.cars,
    RouteNames.carsBrowse,
    RouteNames.fashion,
    RouteNames.fashionCart,
    RouteNames.fashionCategories,
    RouteNames.explore,
    RouteNames.myActivity,
    RouteNames.activityHub,
    RouteNames.favorites,
    RouteNames.compare,
    RouteNames.profile,
    RouteNames.editAccount,
    RouteNames.myRequests,
    RouteNames.inspectionAppointments,
    RouteNames.settings,
    RouteNames.helpCenter,
    RouteNames.globalStores,
    RouteNames.search,
    RouteNames.conversations,
    RouteNames.createListing,
    RouteNames.sellerCenter,
  };

  static const List<String> _allowedPrefixes = [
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
  ];

  static bool isValidRoute(String route) {
    final trimmed = route.trim();
    if (trimmed.isEmpty || !trimmed.startsWith('/')) return false;
    final pathOnly = trimmed.split('?').first;
    if (_exactAllowedRoutes.contains(pathOnly)) return true;
    return _allowedPrefixes.any((prefix) => pathOnly.startsWith(prefix));
  }

  /// Resolves a string icon key from remote/local config to active & inactive Material icons.
  static ({IconData active, IconData inactive}) resolveIcon(String iconKey) {
    switch (iconKey.trim().toLowerCase()) {
      case 'home':
        return (active: Icons.home_rounded, inactive: Icons.home_outlined);
      case 'explore':
      case 'discover':
        return (active: Icons.explore_rounded, inactive: Icons.explore_outlined);
      case 'dashboard':
        return (active: Icons.dashboard_rounded, inactive: Icons.dashboard_outlined);
      case 'map':
      case 'nearby':
        return (active: Icons.map_rounded, inactive: Icons.map_outlined);
      case 'orders':
      case 'receipt_long':
        return (active: Icons.receipt_long_rounded, inactive: Icons.receipt_long_outlined);
      case 'chat':
      case 'chat_bubble':
        return (active: Icons.chat_bubble_rounded, inactive: Icons.chat_bubble_outlined);
      case 'favorite':
      case 'favorites':
        return (active: Icons.favorite_rounded, inactive: Icons.favorite_border_rounded);
      case 'apartment':
      case 'real_estate':
        return (active: Icons.apartment_rounded, inactive: Icons.apartment_outlined);
      case 'add_circle':
      case 'add':
        return (active: Icons.add_circle_rounded, inactive: Icons.add_circle_outline_rounded);
      case 'storefront':
      case 'stores':
        return (active: Icons.storefront_rounded, inactive: Icons.storefront_outlined);
      case 'shopping_cart':
      case 'cart':
        return (active: Icons.shopping_cart_rounded, inactive: Icons.shopping_cart_outlined);
      case 'directions_car':
      case 'cars':
        return (active: Icons.directions_car_rounded, inactive: Icons.directions_car_outlined);
      case 'build':
      case 'maintenance':
        return (active: Icons.build_rounded, inactive: Icons.build_outlined);
      case 'engineering':
      case 'services':
        return (active: Icons.engineering_rounded, inactive: Icons.engineering_outlined);
      case 'construction':
      case 'building_materials':
        return (active: Icons.construction_rounded, inactive: Icons.construction_outlined);
      case 'checkroom':
      case 'fashion':
        return (active: Icons.checkroom_rounded, inactive: Icons.checkroom_outlined);
      case 'chair':
      case 'appliances':
        return (active: Icons.chair_rounded, inactive: Icons.chair_outlined);
      case 'event_note':
      case 'bookings':
      case 'viewings':
        return (active: Icons.event_note_rounded, inactive: Icons.event_note_outlined);
      case 'request_quote':
      case 'rfq':
        return (active: Icons.request_quote_rounded, inactive: Icons.request_quote_outlined);
      case 'inventory':
      case 'inventory_2':
        return (active: Icons.inventory_2_rounded, inactive: Icons.inventory_2_outlined);
      case 'play_circle':
      case 'reels':
      case 'tours':
        return (active: Icons.play_circle_rounded, inactive: Icons.play_circle_outline_rounded);
      case 'history':
        return (active: Icons.history_rounded, inactive: Icons.history_outlined);
      case 'compare':
        return (active: Icons.compare_arrows_rounded, inactive: Icons.compare_arrows_outlined);
      case 'description':
      case 'contracts':
        return (active: Icons.description_rounded, inactive: Icons.description_outlined);
      case 'search':
        return (active: Icons.search_rounded, inactive: Icons.search_outlined);
      case 'grid_view':
      case 'categories':
        return (active: Icons.grid_view_rounded, inactive: Icons.grid_view_outlined);
      case 'person':
      case 'profile':
        return (active: Icons.person_rounded, inactive: Icons.person_outline_rounded);
      case 'notifications':
        return (active: Icons.notifications_rounded, inactive: Icons.notifications_outlined);
      case 'payments':
      case 'account_balance_wallet':
        return (active: Icons.account_balance_wallet_rounded, inactive: Icons.account_balance_wallet_outlined);
      case 'location_on':
      case 'addresses':
        return (active: Icons.location_on_rounded, inactive: Icons.location_on_outlined);
      case 'support_agent':
      case 'support':
        return (active: Icons.support_agent_rounded, inactive: Icons.support_agent_outlined);
      case 'settings':
        return (active: Icons.settings_rounded, inactive: Icons.settings_outlined);
      case 'swap_horiz':
      case 'transactions':
        return (active: Icons.swap_horiz_rounded, inactive: Icons.swap_horiz_outlined);
      default:
        return (active: Icons.circle_rounded, inactive: Icons.circle_outlined);
    }
  }
}
