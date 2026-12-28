import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/features/building_materials/presentation/navigation/building_materials_drawer_config.dart';
import 'package:market_space/features/building_materials/presentation/widgets/building_materials_drawer_scaffold.dart';

/// Dedicated Buyer Section Drawer for **Building Materials & Electrical Supplies**.
class BuildingMaterialsBuyerDrawer extends ConsumerWidget {
  final ValueChanged<String>? onRouteSelected;

  const BuildingMaterialsBuyerDrawer({super.key, this.onRouteSelected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final capabilities = ref.watch(accountCapabilitiesProvider);
    final flags = ref.watch(buildingMaterialsDrawerFeatureFlagsProvider);
    final sections = BuildingMaterialsDrawerConfig.resolveBuyerSections(
      capabilities: capabilities,
      flags: flags,
    );

    return BuildingMaterialsDrawerScaffold(
      drawerKey: const Key('building_materials_buyer_drawer'),
      isSellerMode: false,
      sections: sections,
      onRouteSelected: onRouteSelected,
    );
  }
}
