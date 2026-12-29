import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';
import 'package:market_space/features/orders/application/providers/orders_providers.dart';

/// Page 5/23 — Purchase History Page (wired to live `/orders/my`)
class BuildingMaterialsPurchaseHistoryPage extends ConsumerStatefulWidget {
  const BuildingMaterialsPurchaseHistoryPage({super.key});

  @override
  ConsumerState<BuildingMaterialsPurchaseHistoryPage> createState() =>
      _BuildingMaterialsPurchaseHistoryPageState();
}

class _BuildingMaterialsPurchaseHistoryPageState
    extends ConsumerState<BuildingMaterialsPurchaseHistoryPage> {
  String _query = '';
  String _status = 'ALL';

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(buyerOrdersNotifierProvider.notifier).load(),
    );
  }

  static const _statuses = [
    ('ALL', 'الكل'),
    ('DELIVERED', 'مكتملة'),
    ('PENDING', 'قيد التنفيذ'),
    ('CANCELLED', 'ملغاة'),
  ];

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(buyerOrdersNotifierProvider);

    return BmBuyerPageScaffold(
      title: 'سجل المشتريات',
      subtitle: 'جميع طلبات ومشتريات مواد البناء السابقة والحالية',
      actions: [
        IconButton(
          tooltip: 'مركز المعاملات',
          icon: const Icon(Icons.handshake_outlined),
          onPressed: () => context.push(RouteNames.buyerTransactionCenter),
        ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: BmSearchBar(
              hintText: 'ابحث برقم الطلب أو المورد...',
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              itemCount: _statuses.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final (code, label) = _statuses[idx];
                final selected = _status == code;
                return ChoiceChip(
                  label: Text(label),
                  selected: selected,
                  selectedColor: MaterialsDarkTokens.amber,
                  labelStyle: TextStyle(
                    color: selected
                        ? Colors.black
                        : MaterialsDarkTokens.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _status = code),
                );
              },
            ),
          ),
          Expanded(
            child: ordersAsync.when(
              loading: () => const BmLoadingView(),
              error: (_, _) => BmErrorState(
                message: 'تعذر تحميل سجل المشتريات.',
                onRetry: () =>
                    ref.read(buyerOrdersNotifierProvider.notifier).load(),
              ),
              data: (orders) {
                final filtered = orders.where((o) {
                  final st = o.status.toUpperCase();
                  final matchStatus = switch (_status) {
                    'DELIVERED' =>
                      st.contains('DELIVER') || st.contains('COMPLET'),
                    'CANCELLED' => st.contains('CANCEL'),
                    'PENDING' =>
                      !st.contains('DELIVER') &&
                          !st.contains('COMPLET') &&
                          !st.contains('CANCEL'),
                    _ => true,
                  };
                  final matchQuery =
                      _query.isEmpty ||
                      o.orderNumber.toLowerCase().contains(_query) ||
                      o.status.toLowerCase().contains(_query);
                  return matchStatus && matchQuery;
                }).toList();

                if (filtered.isEmpty) {
                  return BmEmptyState(
                    icon: Icons.history_rounded,
                    title: 'لا توجد مشتريات مسجلة',
                    subtitle: 'ستظهر جميع طلبات الشراء المكتملة والجارية هنا.',
                    actionLabel: 'تصفح مواد البناء',
                    onAction: () => context.go(RouteNames.buildingMaterials),
                  );
                }

                return RefreshIndicator(
                  color: MaterialsDarkTokens.amber,
                  onRefresh: () =>
                      ref.read(buyerOrdersNotifierProvider.notifier).load(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final order = filtered[idx];
                      return BmSurfaceCard(
                        onTap: () => context.push(
                          '${RouteNames.buildingMaterialsOrderDetail}?id=${order.id}',
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'طلب #${order.orderNumber}',
                                    style: const TextStyle(
                                      color: MaterialsDarkTokens.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                BmStatusBadge(
                                  label: order.status,
                                  color: MaterialsDarkTokens.amber,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'الإجمالي: ${order.totalAmount} ${order.currency}',
                                  style: const TextStyle(
                                    color: MaterialsDarkTokens.amber,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                Text(
                                  '${order.items.length} صنف',
                                  style: const TextStyle(
                                    color: MaterialsDarkTokens.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
