import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/drawer/config/categories/building_materials_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/building_materials/presentation/pages/building_materials_supply_tracking_page.dart';
import 'package:market_space/features/activity_hub/application/providers/rfq_provider.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';

/// Buyer Tab 5: **مشاريعي** (My Projects & Procurement) for Building Materials & Electrical.
///
/// Aggregates live backend project RFQs (BOQ material lists) and links directly
/// to Transaction Center for supply tracking, invoices, and procurement history.
class BuildingMaterialsProjectsPage extends ConsumerStatefulWidget {
  final bool embeddedInShell;
  final VoidCallback? onOpenDrawer;

  const BuildingMaterialsProjectsPage({
    super.key,
    this.embeddedInShell = false,
    this.onOpenDrawer,
  });

  @override
  ConsumerState<BuildingMaterialsProjectsPage> createState() =>
      _BuildingMaterialsProjectsPageState();
}

class _BuildingMaterialsProjectsPageState
    extends ConsumerState<BuildingMaterialsProjectsPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final rfqState = ref.watch(rfqProvider);
    final rfqs = rfqState.items.valueOrNull ?? const [];
    final totalBoqItems = rfqs.fold<int>(
      0,
      (sum, r) => sum + r.requestedItemsCount,
    );
    final totalQuotes = rfqs.fold<int>(0, (sum, r) => sum + r.quotationsCount);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: MaterialsDarkTokens.canvas,
      drawer: widget.embeddedInShell ? null : const BuildingMaterialsDrawer(),
      bottomNavigationBar: widget.embeddedInShell
          ? null
          : const DealOneSectionBottomNav(
              sectionId: MapCategoryRegistry.buildingMaterialsSlug,
              activeTabId: SectionNavigationRegistry.myProjectsTabId,
            ),
      appBar: AppBar(
        backgroundColor: MaterialsDarkTokens.surface,
        foregroundColor: MaterialsDarkTokens.textPrimary,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'مشاريعي ومشتريات المقايسة',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          IconButton(
            key: const Key('bm_projects_drawer_btn'),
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
        onRefresh: () => ref.read(rfqProvider.notifier).loadRfqs(refresh: true),
        child: ListView(
          key: const PageStorageKey<String>('bm_projects_scroll'),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
          children: [
            // Live KPI Summary Row
            Row(
              children: [
                Expanded(
                  child: _ProjectKpiCard(
                    title: 'المشاريع / المقايسات',
                    value: '${rfqs.length}',
                    icon: Icons.architecture_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ProjectKpiCard(
                    title: 'بنود BOQ',
                    value: '$totalBoqItems',
                    icon: Icons.checklist_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _ProjectKpiCard(
                    title: 'عروض الموردين',
                    value: '$totalQuotes',
                    icon: Icons.local_offer_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Quick Actions
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    key: const Key('bm_projects_new_rfq_btn'),
                    style: FilledButton.styleFrom(
                      backgroundColor: MaterialsDarkTokens.amber,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () => context.go(RouteNames.buildingMaterialsRfq),
                    icon: const Icon(Icons.request_quote_outlined, size: 18),
                    label: const Text(
                      'طلب تسعير لمشروع',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('bm_projects_transactions_btn'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: MaterialsDarkTokens.textPrimary,
                      side: const BorderSide(color: MaterialsDarkTokens.border),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            const BuildingMaterialsSupplyTrackingPage(),
                      ),
                    ),
                    icon: const Icon(Icons.local_shipping_outlined, size: 18),
                    label: const Text(
                      'متابعة التوريدات',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            const Text(
              'قوائم احتياجات المشاريع (BOQ)',
              style: TextStyle(
                color: MaterialsDarkTokens.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),

            if (rfqState.items.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: CircularProgressIndicator(
                    color: MaterialsDarkTokens.amber,
                  ),
                ),
              )
            else if (rfqs.isEmpty)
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
                      Icons.folder_special_outlined,
                      color: MaterialsDarkTokens.amber,
                      size: 40,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'لا توجد مشاريع مشتريات نشطة حالياً',
                      style: TextStyle(
                        color: MaterialsDarkTokens.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'ابدأ بإنشاء طلب تسعير بقائمة المواد (BOQ) لمتابعة عروض الموردين والتوريدات.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: MaterialsDarkTokens.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...rfqs.map(
                (rfq) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    tileColor: MaterialsDarkTokens.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: MaterialsDarkTokens.border),
                    ),
                    leading: const CircleAvatar(
                      backgroundColor: MaterialsDarkTokens.surfaceElevated,
                      child: Icon(
                        Icons.architecture_rounded,
                        color: MaterialsDarkTokens.amber,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      rfq.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: MaterialsDarkTokens.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '${rfq.requestedItemsCount} بند • ${rfq.quotationsCount} عرض سعر',
                      style: const TextStyle(
                        color: MaterialsDarkTokens.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right_rounded,
                      color: MaterialsDarkTokens.textSecondary,
                    ),
                    onTap: () =>
                        context.push(RouteNames.buyerTransactionCenter),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProjectKpiCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const _ProjectKpiCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MaterialsDarkTokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MaterialsDarkTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: MaterialsDarkTokens.amber, size: 20),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: MaterialsDarkTokens.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: MaterialsDarkTokens.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
