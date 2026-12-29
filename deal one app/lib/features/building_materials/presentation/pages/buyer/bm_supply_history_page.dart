import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/building_materials/presentation/pages/building_materials_supply_tracking_page.dart';

/// Page 11/23 — Supply History Page (reuses the live 4-stage supply tracking page without duplicating code)
class BuildingMaterialsSupplyHistoryPage extends StatelessWidget {
  const BuildingMaterialsSupplyHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const BuildingMaterialsSupplyTrackingPage();
  }
}
