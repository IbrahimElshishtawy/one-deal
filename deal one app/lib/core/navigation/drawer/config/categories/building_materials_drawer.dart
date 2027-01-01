import 'package:market_space/core/navigation/drawer/config/shared_reels_drawer_sections.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/drawer/models/drawer_item_config.dart';
import 'package:market_space/core/navigation/drawer/providers/drawer_badge_providers.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/building_materials/presentation/drawers/buyer/building_materials_buyer_drawer.dart';
import 'package:market_space/features/building_materials/presentation/drawers/seller/building_materials_seller_drawer.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';

/// Mode-aware Section Drawer entry point for **Building Materials & Electrical**
/// (`building-materials`). Completely independent from the Global Home Drawer.
class BuildingMaterialsDrawer extends ConsumerWidget {
  final ValueChanged<String>? onRouteSelected;

  const BuildingMaterialsDrawer({super.key, this.onRouteSelected});

  static const String slug = MapCategoryRegistry.buildingMaterialsSlug;

  /// Preserved static item registry for [CategoryDrawerRegistry] compatibility.
  static List<DrawerItemConfig> items() => [
    ...buildBuyerReelsDrawerItems(slug),
    ...buildSellerReelsDrawerItems(slug),
    const DrawerItemConfig(
      id: 'drawer_bm_favorites',
      labelAr: 'المفضلة',
      labelEn: 'Favorites',
      icon: Icons.favorite_outline_rounded,
      routeName: RouteNames.favoritesName,
      route: RouteNames.favorites,
      categoryContext: slug,
      requiredCapability: NavigationCapability.manageBuildingMaterialsProducts,
      visibilityRule: NavigationVisibilityRule.sellerOnly,
      featureAvailable: true,
    ),
    const DrawerItemConfig(
      id: 'drawer_bm_supplier_discovery',
      labelAr: 'استكشاف الموردين',
      labelEn: 'Supplier Discovery',
      icon: Icons.store_mall_directory_outlined,
      routeName: RouteNames.searchName,
      route: RouteNames.search,
      categoryContext: slug,
      action: DrawerItemAction.openCategorySearch,
      featureAvailable: true,
    ),
    DrawerItemConfig(
      id: 'drawer_bm_add_product',
      labelAr: 'إضافة منتج مواد بناء',
      labelEn: 'Add Product',
      icon: Icons.add_box_outlined,
      routeName: RouteNames.createListingName,
      queryParameters: const {'category': slug, 'kind': 'product'},
      route: RouteNames.createListingFor(slug, listingKind: 'product'),
      categoryContext: slug,
      requiredCapability: NavigationCapability.manageBuildingMaterialsProducts,
      visibilityRule: NavigationVisibilityRule.sellerOnly,
      featureAvailable: true,
    ),
    DrawerItemConfig(
      id: 'drawer_bm_incoming_rfqs',
      labelAr: 'طلبات الأسعار الواردة',
      labelEn: 'Incoming RFQs',
      icon: Icons.request_quote_outlined,
      routeName: RouteNames.sellerManagementName,
      pathParameters: const {'categorySlug': slug, 'mode': 'products'},
      queryParameters: const {'tab': 'incoming'},
      route: '${RouteNames.sellerManagementFor(slug, 'products')}?tab=incoming',
      categoryContext: slug,
      requiredCapability: NavigationCapability.manageBuildingMaterialsProducts,
      visibilityRule: NavigationVisibilityRule.sellerOnly,
      featureAvailable: true,
      badgeProvider: drawerIncomingRfqsCountProvider,
      badgeKey: 'incoming_rfqs_building_materials',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final capabilities = ref.watch(accountCapabilitiesProvider);
    final modeOverride = ref.watch(buildingMaterialsModeOverrideProvider);
    final isSellerMode =
        capabilities.canManageBuildingMaterialsProducts &&
        modeOverride != RealEstateUserMode.buyer;

    if (isSellerMode) {
      return BuildingMaterialsSellerDrawer(onRouteSelected: onRouteSelected);
    }
    return BuildingMaterialsBuyerDrawer(onRouteSelected: onRouteSelected);
  }
}
