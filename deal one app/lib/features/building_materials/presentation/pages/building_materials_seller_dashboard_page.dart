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

/// Seller Tab 1: **الرئيسية** (Seller Dashboard) for Building Materials & Electrical.
///
/// Displays live backend KPIs from `sellerListingsControllerProvider` and
/// `supplierOpenRfqsProvider`, plus quick links to Products, RFQs, Inventory,
/// and Fulfillment.
class BuildingMaterialsSellerDashboardPage extends ConsumerStatefulWidget {
  final bool embeddedInShell;
  final VoidCallback? onOpenDrawer;

  const BuildingMaterialsSellerDashboardPage({
    super.key,
    this.embeddedInShell = false,
    this.onOpenDrawer,
  });

  @override
  ConsumerState<BuildingMaterialsSellerDashboardPage> createState() =>
      _BuildingMaterialsSellerDashboardPageState();
}

class _BuildingMaterialsSellerDashboardPageState
    extends ConsumerState<BuildingMaterialsSellerDashboardPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    const slug = MapCategoryRegistry.buildingMaterialsSlug;
    final listingsState = ref.watch(sellerListingsControllerProvider(slug));
    final incomingRfqsAsync = ref.watch(supplierOpenRfqsProvider(slug));

    final productsCount = listingsState.items.length;
    final unavailableCount = listingsState.items
        .where((item) => item.availabilityStatus.toUpperCase() != 'AVAILABLE')
        .length;
    final incomingRfqsCount = incomingRfqsAsync.valueOrNull?.length ?? 0;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: MaterialsDarkTokens.canvas,
      drawer: widget.embeddedInShell ? null : const BuildingMaterialsDrawer(),
      bottomNavigationBar: widget.embeddedInShell
          ? null
          : const DealOneSectionBottomNav(
              sectionId: slug,
              activeTabId: SectionNavigationRegistry.dashboardTabId,
            ),
      appBar: AppBar(
        backgroundColor: MaterialsDarkTokens.surface,
        foregroundColor: MaterialsDarkTokens.textPrimary,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'لوحة تحكم المورد',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          IconButton(
            key: const Key('bm_seller_dashboard_notifications_btn'),
            tooltip: 'الإشعارات',
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed: () => context.push(RouteNames.globalNotifications),
          ),
          IconButton(
            key: const Key('bm_seller_dashboard_drawer_btn'),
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
        onRefresh: () async {
          ref.invalidate(supplierOpenRfqsProvider(slug));
          await ref
              .read(sellerListingsControllerProvider(slug).notifier)
              .loadInitial();
        },
        child: ListView(
          key: const PageStorageKey<String>('bm_seller_dashboard_scroll'),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
          children: [
            // KPI Grid
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.55,
              children: [
                _SellerKpiTile(
                  title: 'المنتجات المدرجة',
                  value: '$productsCount',
                  icon: Icons.inventory_2_outlined,
                  onTap: () =>
                      context.go(RouteNames.buildingMaterialsSellerProducts),
                ),
                _SellerKpiTile(
                  title: 'طلبات تسعير واردة',
                  value: '$incomingRfqsCount',
                  icon: Icons.request_quote_outlined,
                  highlight: incomingRfqsCount > 0,
                  onTap: () =>
                      context.go(RouteNames.buildingMaterialsSellerQuotations),
                ),
                _SellerKpiTile(
                  title: 'تنبيهات المخزون',
                  value: '$unavailableCount',
                  icon: Icons.warning_amber_rounded,
                  highlight: unavailableCount > 0,
                  onTap: () =>
                      context.go(RouteNames.buildingMaterialsSellerInventory),
                ),
                _SellerKpiTile(
                  title: 'التوريدات والطلبات',
                  value: 'عرض',
                  icon: Icons.local_shipping_outlined,
                  onTap: () =>
                      context.go(RouteNames.buildingMaterialsSellerFulfillment),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Quick Actions
            const Text(
              'إجراءات سريعة',
              style: TextStyle(
                color: MaterialsDarkTokens.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              key: const Key('bm_seller_add_product_btn'),
              style: FilledButton.styleFrom(
                backgroundColor: MaterialsDarkTokens.amber,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              onPressed: () => context.push(
                RouteNames.createListingFor(slug, listingKind: 'product'),
              ),
              icon: const Icon(Icons.add_box_outlined),
              label: const Text(
                'إضافة منتج جديد',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: MaterialsDarkTokens.textPrimary,
                side: const BorderSide(color: MaterialsDarkTokens.border),
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              onPressed: () => context.push(RouteNames.sellerTransactionCenter),
              icon: const Icon(Icons.point_of_sale_outlined),
              label: const Text(
                'مركز معاملات المبيعات والتوريدات',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SellerKpiTile extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final bool highlight;
  final VoidCallback onTap;

  const _SellerKpiTile({
    required this.title,
    required this.value,
    required this.icon,
    this.highlight = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: MaterialsDarkTokens.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: highlight
                ? MaterialsDarkTokens.amber
                : MaterialsDarkTokens.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(
              icon,
              color: highlight
                  ? MaterialsDarkTokens.amber
                  : MaterialsDarkTokens.textSecondary,
              size: 22,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: MaterialsDarkTokens.textPrimary,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: MaterialsDarkTokens.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
