import 'package:market_space/core/navigation/drawer/config/shared_reels_drawer_sections.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/drawer/deal_one_navigation_drawer.dart';
import 'package:market_space/core/navigation/drawer/models/drawer_item_config.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';

/// Category-specific Navigation Drawer for **Home & Living / Appliances & Decor** (`home-appliances`).
/// Complements Buyer Bottom Nav: Discover | Stores | Shop the Look | Cart | My Orders.
class AppliancesDrawer extends StatelessWidget {
  final ValueChanged<String>? onRouteSelected;

  const AppliancesDrawer({super.key, this.onRouteSelected});

  static const String slug = MapCategoryRegistry.homeAppliancesSlug;

  static List<DrawerItemConfig> items() => [
    ...buildBuyerReelsDrawerItems(slug),
    ...buildSellerReelsDrawerItems(slug),
    const DrawerItemConfig(
      id: 'drawer_app_favorites',
      labelAr: 'المفضلة والمنتجات المحفوظة',
      labelEn: 'Favorites & Saved Products',
      icon: Icons.favorite_outline_rounded,
      routeName: RouteNames.favoritesName,
      route: RouteNames.favorites,
      categoryContext: slug,
      featureAvailable: true,
    ),
    const DrawerItemConfig(
      id: 'drawer_app_compare',
      labelAr: 'مقارنة المنتجات',
      labelEn: 'Product Comparison',
      icon: Icons.compare_arrows_rounded,
      routeName: RouteNames.compareName,
      route: RouteNames.compare,
      categoryContext: slug,
      featureAvailable: true,
    ),
    const DrawerItemConfig(
      id: 'drawer_app_saved_designs',
      labelAr: 'التصميمات المحفوظة',
      labelEn: 'Saved Designs',
      icon: Icons.auto_awesome_outlined,
      route: RouteNames.appliancesSavedDesigns,
      categoryContext: slug,
      featureAvailable: true,
    ),
    DrawerItemConfig(
      id: 'drawer_app_store_map',
      labelAr: 'خريطة المتاجر والمعارض',
      labelEn: 'Stores & Showrooms Map',
      icon: Icons.map_outlined,
      routeName: RouteNames.categoryMapName,
      pathParameters: const {'categorySlug': slug},
      route: RouteNames.categoryMapFor(slug),
      categoryContext: slug,
      featureAvailable: true,
    ),
    const DrawerItemConfig(
      id: 'drawer_app_warranty_invoices',
      labelAr: 'الضمان والفواتير',
      labelEn: 'Warranty & Invoices',
      icon: Icons.verified_user_outlined,
      route: RouteNames.appliancesWarrantyInvoices,
      categoryContext: slug,
      featureAvailable: true,
    ),
    const DrawerItemConfig(
      id: 'drawer_app_returns',
      labelAr: 'المرتجعات والاسترداد',
      labelEn: 'Returns & Refunds',
      icon: Icons.assignment_return_outlined,
      route: RouteNames.appliancesReturns,
      categoryContext: slug,
      featureAvailable: true,
    ),
    const DrawerItemConfig(
      id: 'drawer_app_recently_viewed',
      labelAr: 'شوهد مؤخراً',
      labelEn: 'Recently Viewed',
      icon: Icons.history_rounded,
      route: RouteNames.appliancesRecentlyViewed,
      categoryContext: slug,
      featureAvailable: true,
    ),
    const DrawerItemConfig(
      id: 'drawer_app_support',
      labelAr: 'الدعم الفني',
      labelEn: 'Customer Support',
      icon: Icons.support_agent_rounded,
      route: RouteNames.appliancesSupport,
      categoryContext: slug,
      featureAvailable: true,
    ),
    DrawerItemConfig(
      id: 'drawer_app_join_seller',
      labelAr: 'انضم كتاجر في القسم',
      labelEn: 'Join as a Merchant',
      icon: Icons.storefront_outlined,
      route: RouteNames.sectionOnboardingFor(slug),
      categoryContext: slug,
      featureAvailable: true,
    ),
    DrawerItemConfig(
      id: 'drawer_app_create_listing',
      labelAr: 'إضافة منتج جديد',
      labelEn: 'Create Listing',
      icon: Icons.add_business_outlined,
      routeName: RouteNames.createListingName,
      queryParameters: const {'category': slug},
      route: RouteNames.createListingFor(slug),
      categoryContext: slug,
      requiredCapability: NavigationCapability.manageAppliancesListings,
      visibilityRule: NavigationVisibilityRule.sellerOnly,
      featureAvailable: true,
    ),
    DrawerItemConfig(
      id: 'drawer_app_listing_management',
      labelAr: 'إدارة المنتجات',
      labelEn: 'Listing Management',
      icon: Icons.tune_rounded,
      routeName: RouteNames.sellerManagementName,
      pathParameters: const {'categorySlug': slug, 'mode': 'listings'},
      route: RouteNames.sellerManagementFor(slug, 'listings'),
      categoryContext: slug,
      requiredCapability: NavigationCapability.manageAppliancesListings,
      visibilityRule: NavigationVisibilityRule.sellerOnly,
      featureAvailable: true,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return DealOneNavigationDrawer(
      activeCategorySlug: slug,
      onRouteSelected: onRouteSelected,
    );
  }
}
