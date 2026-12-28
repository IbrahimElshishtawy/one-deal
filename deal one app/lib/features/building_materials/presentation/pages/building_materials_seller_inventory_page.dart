import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/drawer/config/categories/building_materials_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';
import 'package:market_space/features/listings/presentation/providers/seller_management_providers.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';

/// Seller Tab 4: **المخزون** (Inventory Management) for Building Materials & Electrical.
///
/// Wired directly to `sellerListingsControllerProvider('building-materials')`
/// to display product availability, low/out-of-stock alerts, and warehouse/branch links.
class BuildingMaterialsSellerInventoryPage extends ConsumerStatefulWidget {
  final bool embeddedInShell;
  final VoidCallback? onOpenDrawer;

  const BuildingMaterialsSellerInventoryPage({
    super.key,
    this.embeddedInShell = false,
    this.onOpenDrawer,
  });

  @override
  ConsumerState<BuildingMaterialsSellerInventoryPage> createState() =>
      _BuildingMaterialsSellerInventoryPageState();
}

class _BuildingMaterialsSellerInventoryPageState
    extends ConsumerState<BuildingMaterialsSellerInventoryPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _onlyLowStock = false;

  @override
  Widget build(BuildContext context) {
    const slug = MapCategoryRegistry.buildingMaterialsSlug;
    final state = ref.watch(sellerListingsControllerProvider(slug));
    final items = _onlyLowStock
        ? state.items
              .where((i) => i.availabilityStatus.toUpperCase() != 'AVAILABLE')
              .toList()
        : state.items;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: MaterialsDarkTokens.canvas,
      drawer: widget.embeddedInShell ? null : const BuildingMaterialsDrawer(),
      bottomNavigationBar: widget.embeddedInShell
          ? null
          : const DealOneSectionBottomNav(
              sectionId: slug,
              activeTabId: SectionNavigationRegistry.inventoryTabId,
            ),
      appBar: AppBar(
        backgroundColor: MaterialsDarkTokens.surface,
        foregroundColor: MaterialsDarkTokens.textPrimary,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'إدارة المخزون والمستودعات',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          IconButton(
            tooltip: 'الفروع والمخازن',
            icon: const Icon(Icons.warehouse_outlined),
            onPressed: () => context.push(RouteNames.businessCenter),
          ),
          IconButton(
            key: const Key('bm_seller_inventory_drawer_btn'),
            tooltip: 'القائمة الجانبية',
            icon: const Icon(Icons.menu_rounded),
            onPressed: () {
              if (widget.onOpenDrawer != null) {
                widget.onOpenDrawer!();
              } else {
                _scaffoldKey.currentState?.openDrawer();
              }
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        color: MaterialsDarkTokens.amber,
        onRefresh: () => ref
            .read(sellerListingsControllerProvider(slug).notifier)
            .loadInitial(),
        child: ListView(
          key: const PageStorageKey<String>('bm_seller_inventory_scroll'),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
          children: [
            Row(
              children: [
                FilterChip(
                  label: const Text('جميع المنتجات'),
                  selected: !_onlyLowStock,
                  selectedColor: MaterialsDarkTokens.amber,
                  backgroundColor: MaterialsDarkTokens.surface,
                  labelStyle: TextStyle(
                    color: !_onlyLowStock
                        ? Colors.black
                        : MaterialsDarkTokens.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => _onlyLowStock = false),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('غير متوفر / منخفض المخزون'),
                  selected: _onlyLowStock,
                  selectedColor: MaterialsDarkTokens.amber,
                  backgroundColor: MaterialsDarkTokens.surface,
                  labelStyle: TextStyle(
                    color: _onlyLowStock
                        ? Colors.black
                        : MaterialsDarkTokens.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => _onlyLowStock = true),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (state.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(
                  child: CircularProgressIndicator(
                    color: MaterialsDarkTokens.amber,
                  ),
                ),
              )
            else if (items.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: MaterialsDarkTokens.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: MaterialsDarkTokens.border),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.warehouse_outlined,
                      size: 44,
                      color: MaterialsDarkTokens.amber,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'لا توجد منتجات مطابقة في المخزون',
                      style: TextStyle(
                        color: MaterialsDarkTokens.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...items.map((item) {
                final isAvailable =
                    item.availabilityStatus.toUpperCase() == 'AVAILABLE';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    tileColor: MaterialsDarkTokens.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: MaterialsDarkTokens.border),
                    ),
                    title: Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: MaterialsDarkTokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      isAvailable ? 'متاح للتوريد' : 'غير متاح / نفد المخزون',
                      style: TextStyle(
                        color: isAvailable
                            ? Colors.greenAccent
                            : MaterialsDarkTokens.amber,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.edit_outlined,
                      color: MaterialsDarkTokens.textSecondary,
                      size: 20,
                    ),
                    onTap: () => context.push('/listings/${item.id}'),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
