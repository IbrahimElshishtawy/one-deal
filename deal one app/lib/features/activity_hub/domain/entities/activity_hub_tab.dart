import 'package:market_space/core/routing/route_names.dart';

/// Role mode for the Activity Hub Buyer/Seller segmented switch.
enum ActivityHubRoleMode { buyer, seller }

/// Unified status filter supported across Activity Hub tabs.
enum ActivityStatusFilter { all, active, completed, cancelled }

/// Primary navigation tabs inside the Activity & Commerce Hub.
enum ActivityHubTab {
  cart,
  bookings,
  rfq,
  favorites,
  purchaseRequests;

  /// Ordered primary tabs displayed in the redesigned Activity Hub tab bar.
  static const List<ActivityHubTab> hubTabs = [
    ActivityHubTab.cart,
    ActivityHubTab.rfq,
    ActivityHubTab.bookings,
    ActivityHubTab.purchaseRequests,
  ];

  static ActivityHubTab fromQuery(String? value) {
    switch (value?.toLowerCase().trim()) {
      case 'cart':
        return ActivityHubTab.cart;
      case 'bookings':
      case 'reservations':
        return ActivityHubTab.bookings;
      case 'rfq':
      case 'price_requests':
      case 'quotations':
        return ActivityHubTab.rfq;
      case 'favorites':
        return ActivityHubTab.favorites;
      case 'purchase_requests':
      case 'purchaserequests':
      case 'requests':
      case 'negotiations':
        return ActivityHubTab.purchaseRequests;
      default:
        return ActivityHubTab.cart;
    }
  }
}

/// Canonical 6 marketplace sectors used across Favorites, Cart, Bookings, and RFQ.
enum MarketplaceSectorCategory {
  all,
  realEstate,
  carsMaintenance,
  servicesEngineering,
  buildingMaterials,
  homeAppliances,
  fashionAccessories;

  /// Resolves a backend category slug into a canonical [MarketplaceSectorCategory].
  static MarketplaceSectorCategory fromCategorySlug(String? slug) {
    final s = (slug ?? '').toLowerCase().trim();
    if (s.isEmpty) return MarketplaceSectorCategory.all;

    // 1. Fashion & Accessories (must run before loose substrings like 'ac' or 'car')
    if (s.contains('fashion') ||
        s.contains('cloth') ||
        s.contains('accessor') ||
        s.contains('shoe') ||
        s.contains('bag') ||
        s.contains('watch') ||
        s.contains('jewel') ||
        s.contains('silver') ||
        s.contains('gold') ||
        s.contains('perfume') ||
        s.contains('scarf') ||
        s.contains('scarves') ||
        s.contains('أزياء') ||
        s.contains('ملابس') ||
        s.contains('إكسسوار')) {
      return MarketplaceSectorCategory.fashionAccessories;
    }

    // 2. Real Estate
    if (s.contains('real') ||
        s.contains('estate') ||
        s.contains('property') ||
        s.contains('land') ||
        s.contains('apartment') ||
        s.contains('villa') ||
        s.contains('chalet') ||
        s.contains('office') ||
        s.contains('shop') ||
        s.contains('عقار')) {
      return MarketplaceSectorCategory.realEstate;
    }

    // 3. Cars & Maintenance
    if (RegExp(r'(^|[-_])cars?($|[-_])').hasMatch(s) ||
        s.contains('auto') ||
        s.contains('vehicle') ||
        s.contains('motor') ||
        s.contains('spare-part') ||
        s.contains('سيار')) {
      return MarketplaceSectorCategory.carsMaintenance;
    }

    // 4. Home Appliances & Decor
    if (s.contains('appliance') ||
        s.contains('decor') ||
        s.contains('furniture') ||
        s.contains('kitchen') ||
        s.contains('home-appliance') ||
        s.contains('أجهز')) {
      return MarketplaceSectorCategory.homeAppliances;
    }

    // 5. Building Materials
    if (s.contains('build') ||
        s.contains('material') ||
        s.contains('cement') ||
        s.contains('steel') ||
        s.contains('rebar') ||
        s.contains('tile') ||
        s.contains('ceramic') ||
        s.contains('paint') ||
        s.contains('بناء')) {
      return MarketplaceSectorCategory.buildingMaterials;
    }

    // 6. Services & Engineering (strict token match for 'ac', not substring of 'accessories')
    if (s.contains('service') ||
        s.contains('engineer') ||
        s.contains('plumb') ||
        s.contains('electr') ||
        s.contains('construct') ||
        s.contains('carpentr') ||
        s.contains('air-condition') ||
        s.contains('hvac') ||
        RegExp(r'(^|[-_])ac($|[-_])').hasMatch(s) ||
        s.contains('maint') ||
        s.contains('خدم') ||
        s.contains('تكييف') ||
        s.contains('سباك') ||
        s.contains('كهرب')) {
      return MarketplaceSectorCategory.servicesEngineering;
    }

    return MarketplaceSectorCategory.all;
  }

  /// Target route for navigating to the original marketplace section.
  String get sectionRoute {
    switch (this) {
      case MarketplaceSectorCategory.all:
        return RouteNames.root;
      case MarketplaceSectorCategory.realEstate:
        return RouteNames.realEstate;
      case MarketplaceSectorCategory.carsMaintenance:
        return RouteNames.cars;
      case MarketplaceSectorCategory.servicesEngineering:
        return RouteNames.homeServices;
      case MarketplaceSectorCategory.buildingMaterials:
        return RouteNames.buildingMaterials;
      case MarketplaceSectorCategory.homeAppliances:
        return RouteNames.homeAppliances;
      case MarketplaceSectorCategory.fashionAccessories:
        return RouteNames.fashion;
    }
  }
}
