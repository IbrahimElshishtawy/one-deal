import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/drawer/config/categories/building_materials_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';
import 'package:market_space/features/transactions/presentation/screens/seller_transaction_center_screen.dart';

/// Seller Tab 5: **التوريدات** (Fulfillment & Deliveries) for Building Materials & Electrical.
///
/// Reuses the live [SellerTransactionCenterScreen] connected to Backend
/// `/api/v1/transactions` and `/api/v1/fulfillments` without duplicating business logic.
class BuildingMaterialsSellerFulfillmentPage extends ConsumerWidget {
  final bool embeddedInShell;
  final VoidCallback? onOpenDrawer;

  const BuildingMaterialsSellerFulfillmentPage({
    super.key,
    this.embeddedInShell = false,
    this.onOpenDrawer,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (embeddedInShell) {
      return const SellerTransactionCenterScreen();
    }

    return const Scaffold(
      backgroundColor: MaterialsDarkTokens.canvas,
      drawer: BuildingMaterialsDrawer(),
      bottomNavigationBar: DealOneSectionBottomNav(
        sectionId: MapCategoryRegistry.buildingMaterialsSlug,
        activeTabId: SectionNavigationRegistry.fulfillmentTabId,
      ),
      body: SellerTransactionCenterScreen(),
    );
  }
}
