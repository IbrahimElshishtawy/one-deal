import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/features/building_materials/presentation/drawers/buyer/building_materials_buyer_drawer.dart';
import 'package:market_space/features/building_materials/presentation/navigation/building_materials_drawer_config.dart';
import 'package:market_space/features/building_materials/presentation/widgets/building_materials_drawer_scaffold.dart';

/// Dedicated Seller Section Drawer for **Building Materials & Electrical Supplies**.
///
/// Strictly gated by [AccountCapabilities.canManageBuildingMaterialsProducts].
/// Falls back safely to [BuildingMaterialsBuyerDrawer] if unauthorized.
class BuildingMaterialsSellerDrawer extends ConsumerWidget {
  final ValueChanged<String>? onRouteSelected;

  const BuildingMaterialsSellerDrawer({super.key, this.onRouteSelected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final capabilities = ref.watch(accountCapabilitiesProvider);
    if (!capabilities.canManageBuildingMaterialsProducts) {
      return BuildingMaterialsBuyerDrawer(onRouteSelected: onRouteSelected);
    }

    final flags = ref.watch(buildingMaterialsDrawerFeatureFlagsProvider);
    final sections = BuildingMaterialsDrawerConfig.resolveSellerSections(
      capabilities: capabilities,
      flags: flags,
    );

    return BuildingMaterialsDrawerScaffold(
      drawerKey: const Key('building_materials_seller_drawer'),
      isSellerMode: true,
      sections: sections,
      onRouteSelected: onRouteSelected,
    );
  }
}
