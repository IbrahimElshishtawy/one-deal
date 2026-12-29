import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/building_materials/presentation/pages/building_materials_projects_page.dart';

/// Page 12/23 — My Projects Page (reuses the live BuildingMaterialsProjectsPage)
class BuildingMaterialsMyProjectsPage extends StatelessWidget {
  const BuildingMaterialsMyProjectsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const BuildingMaterialsProjectsPage(embeddedInShell: false);
  }
}
