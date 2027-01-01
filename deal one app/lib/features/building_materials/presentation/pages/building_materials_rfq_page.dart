import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/drawer/config/categories/building_materials_drawer.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/activity_hub/application/providers/rfq_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/rfq_entity.dart';
import 'package:market_space/features/building_materials/presentation/pages/building_materials_rfq_quotations_page.dart';
import 'package:market_space/features/building_materials/presentation/pages/create_building_materials_rfq_page.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';

/// Buyer Tab 4: **طلب تسعير** (RFQ & Negotiation Center) for Building Materials & Electrical.
///
/// Wired directly to the live Backend `/api/v1/rfqs` (`rfqProvider`) and
/// Transaction Center (`RouteNames.buyerTransactionCenter`) with zero mock data.
class BuildingMaterialsRfqPage extends ConsumerStatefulWidget {
  final bool embeddedInShell;
  final VoidCallback? onOpenDrawer;

  const BuildingMaterialsRfqPage({
    super.key,
    this.embeddedInShell = false,
    this.onOpenDrawer,
  });

  @override
  ConsumerState<BuildingMaterialsRfqPage> createState() =>
      _BuildingMaterialsRfqPageState();
}

class _BuildingMaterialsRfqPageState
    extends ConsumerState<BuildingMaterialsRfqPage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String _selectedFilter = 'all';

  static const List<({String id, String labelAr})> _statusFilters = [
    (id: 'all', labelAr: 'الكل'),
    (id: 'open', labelAr: 'مفتوحة'),
    (id: 'quoted', labelAr: 'عروض مستلمة'),
    (id: 'negotiating', labelAr: 'قيد التفاوض'),
    (id: 'accepted', labelAr: 'مقبولة'),
    (id: 'closed', labelAr: 'منتهية'),
  ];

  bool _matchesFilter(RfqRequestEntity rfq) {
    final status = rfq.status.name.toLowerCase();
    switch (_selectedFilter) {
      case 'open':
        return status == 'open' || status == 'draft' || status == 'submitted';
      case 'quoted':
        return rfq.quotationsCount > 0 || status == 'quoted';
      case 'negotiating':
        return status == 'negotiating' || status == 'inreview';
      case 'accepted':
        return status == 'accepted' || status == 'awarded';
      case 'closed':
        return status == 'closed' ||
            status == 'expired' ||
            status == 'cancelled';
      default:
        return true;
    }
  }

  Future<void> _openCreateRfq() async {
    final created = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => const CreateBuildingMaterialsRfqPage(),
      ),
    );
    if (created == true && mounted) {
      ref.read(rfqProvider.notifier).loadRfqs(refresh: true);
    }
  }

  Future<void> _openEditRfq(RfqRequestEntity rfq) async {
    final updated = await Navigator.of(context, rootNavigator: true).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CreateBuildingMaterialsRfqPage(existingRfq: rfq),
      ),
    );
    if (updated == true && mounted) {
      ref.read(rfqProvider.notifier).loadRfqs(refresh: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rfqState = ref.watch(rfqProvider);

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: MaterialsDarkTokens.canvas,
      drawer: widget.embeddedInShell ? null : const BuildingMaterialsDrawer(),
      bottomNavigationBar: widget.embeddedInShell
          ? null
          : const DealOneSectionBottomNav(
              sectionId: MapCategoryRegistry.buildingMaterialsSlug,
              activeTabId: SectionNavigationRegistry.priceRequestsTabId,
            ),
      appBar: AppBar(
        backgroundColor: MaterialsDarkTokens.surface,
        foregroundColor: MaterialsDarkTokens.textPrimary,
        elevation: 0,
        automaticallyImplyLeading: false,
        title: const Text(
          'طلب تسعير ومقايسات',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          IconButton(
            key: const Key('bm_rfq_transactions_btn'),
            tooltip: 'مركز المعاملات',
            icon: const Icon(Icons.handshake_outlined),
            onPressed: () => context.push(RouteNames.buyerTransactionCenter),
          ),
          IconButton(
            key: const Key('bm_rfq_drawer_btn'),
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
      floatingActionButton: widget.embeddedInShell
          ? null
          : FloatingActionButton.extended(
              key: const Key('bm_create_rfq_fab'),
              backgroundColor: MaterialsDarkTokens.amber,
              foregroundColor: Colors.black,
              onPressed: _openCreateRfq,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'طلب تسعير جديد',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
      body: RefreshIndicator(
        color: MaterialsDarkTokens.amber,
        onRefresh: () => ref.read(rfqProvider.notifier).loadRfqs(refresh: true),
        child: CustomScrollView(
          key: const PageStorageKey<String>('bm_rfq_scroll'),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _statusFilters.map((filter) {
                      final isSelected = _selectedFilter == filter.id;
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          label: Text(filter.labelAr),
                          selected: isSelected,
                          selectedColor: MaterialsDarkTokens.amber,
                          backgroundColor: MaterialsDarkTokens.surface,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.black
                                : MaterialsDarkTokens.textSecondary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                          onSelected: (_) =>
                              setState(() => _selectedFilter = filter.id),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
            rfqState.items.when(
              loading: () => const SliverFillRemaining(
                child: Center(
                  child: CircularProgressIndicator(
                    color: MaterialsDarkTokens.amber,
                  ),
                ),
              ),
              error: (err, _) => SliverFillRemaining(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: MaterialsDarkTokens.amber,
                          size: 40,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'تعذر تحميل طلبات التسعير',
                          style: TextStyle(
                            color: MaterialsDarkTokens.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        FilledButton(
                          onPressed: () =>
                              ref.read(rfqProvider.notifier).loadRfqs(),
                          child: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              data: (rfqs) {
                final filtered = rfqs.where(_matchesFilter).toList();
                if (filtered.isEmpty) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.request_quote_outlined,
                              size: 48,
                              color: MaterialsDarkTokens.amber,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'لا توجد طلبات تسعير في هذا التصنيف',
                              style: TextStyle(
                                color: MaterialsDarkTokens.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'أنشئ طلب تسعير جديد واستقبل عروضاً تنافسية من الموردين المعتمدين',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: MaterialsDarkTokens.textSecondary,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: _openCreateRfq,
                              style: FilledButton.styleFrom(
                                backgroundColor: MaterialsDarkTokens.amber,
                                foregroundColor: Colors.black,
                              ),
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('إنشاء طلب تسعير'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }

                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                  sliver: SliverList.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final rfq = filtered[index];
                      return _RfqCard(
                        rfq: rfq,
                        onTap: () {
                          Navigator.of(context, rootNavigator: true).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  BuildingMaterialsRfqQuotationsPage(
                                    rfqId: rfq.id,
                                    initialRfq: rfq,
                                  ),
                            ),
                          );
                        },
                        onEdit: rfq.canEdit ? () => _openEditRfq(rfq) : null,
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _RfqCard extends StatelessWidget {
  final RfqRequestEntity rfq;
  final VoidCallback onTap;
  final VoidCallback? onEdit;

  const _RfqCard({
    required this.rfq,
    required this.onTap,
    this.onEdit,
  });

  String _formatRemaining(Duration d) {
    final hours = d.inHours;
    final mins = d.inMinutes.remainder(60);
    if (hours > 0 && mins > 0) return '$hours س $mins د';
    if (hours > 0) return '$hours ساعة';
    return '$mins دقيقة';
  }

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
          border: Border.all(color: MaterialsDarkTokens.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    rfq.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: MaterialsDarkTokens.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: MaterialsDarkTokens.amber.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    rfq.status.name,
                    style: const TextStyle(
                      color: MaterialsDarkTokens.amber,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (rfq.projectDescription != null &&
                rfq.projectDescription!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                rfq.projectDescription!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: MaterialsDarkTokens.textSecondary,
                  fontSize: 12.5,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.inventory_2_outlined,
                  size: 14,
                  color: MaterialsDarkTokens.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  '${rfq.requestedItemsCount} بند',
                  style: const TextStyle(
                    color: MaterialsDarkTokens.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(width: 14),
                const Icon(
                  Icons.local_offer_outlined,
                  size: 14,
                  color: MaterialsDarkTokens.amber,
                ),
                const SizedBox(width: 4),
                Text(
                  '${rfq.quotationsCount} عرض سعر',
                  style: const TextStyle(
                    color: MaterialsDarkTokens.amber,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                if (onEdit != null)
                  TextButton.icon(
                    onPressed: onEdit,
                    style: TextButton.styleFrom(
                      foregroundColor: MaterialsDarkTokens.amber,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 15),
                    label: Text(
                      'تعديل (${_formatRemaining(rfq.remainingEditWindow)})',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else if (rfq.status == RfqStatus.submitted)
                  const Text(
                    'مغلق للتعديل',
                    style: TextStyle(
                      color: MaterialsDarkTokens.textSecondary,
                      fontSize: 11,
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
