import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/loading/loading.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';
import 'package:market_space/features/orders/application/providers/orders_providers.dart';
import 'package:market_space/features/orders/domain/entities/order_entity.dart';

/// Dedicated Supply & Delivery Tracking Page for Building Materials buyers.
/// Reuses the existing `myOrdersProvider` with a 4-stage supply timeline.
class BuildingMaterialsSupplyTrackingPage extends ConsumerStatefulWidget {
  const BuildingMaterialsSupplyTrackingPage({super.key});

  @override
  ConsumerState<BuildingMaterialsSupplyTrackingPage> createState() =>
      _BuildingMaterialsSupplyTrackingPageState();
}

class _BuildingMaterialsSupplyTrackingPageState
    extends ConsumerState<BuildingMaterialsSupplyTrackingPage> {
  String _selectedFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(buyerOrdersNotifierProvider.notifier).load(),
    );
  }

  static const _filters = [
    ('ALL', 'الكل'),
    ('PREPARING', 'قيد التجهيز'),
    ('SHIPPED', 'في الطريق'),
    ('DELIVERED', 'تم التسليم'),
    ('CANCELLED', 'ملغي'),
  ];

  int _stageForOrderStatus(String rawStatus) {
    final s = rawStatus.toUpperCase();
    if (s.contains('CANCEL') || s.contains('REFUND')) return -1;
    if (s.contains('DELIVER') || s.contains('COMPLET')) return 3;
    if (s.contains('SHIP') || s.contains('TRANSIT') || s.contains('OUT_FOR')) {
      return 2;
    }
    if (s.contains('CONFIRM') || s.contains('PROCESS') || s.contains('PACK')) {
      return 1;
    }
    return 0;
  }

  bool _matchesFilter(OrderEntity order) {
    if (_selectedFilter == 'ALL') return true;
    final stage = _stageForOrderStatus(order.status);
    return switch (_selectedFilter) {
      'PREPARING' => stage == 0 || stage == 1,
      'SHIPPED' => stage == 2,
      'DELIVERED' => stage == 3,
      'CANCELLED' => stage == -1,
      _ => true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(buyerOrdersNotifierProvider);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: MaterialsDarkTokens.canvas,
        appBar: AppBar(
          backgroundColor: MaterialsDarkTokens.surface,
          title: const Text('متابعة التوريدات والشحن'),
        ),
        body: Column(
          children: [
            SizedBox(
              height: 50,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: _filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final (code, label) = _filters[idx];
                  final selected = _selectedFilter == code;
                  return ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    selectedColor: MaterialsDarkTokens.amber,
                    backgroundColor: MaterialsDarkTokens.surface,
                    labelStyle: TextStyle(
                      color: selected
                          ? Colors.black
                          : MaterialsDarkTokens.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                    onSelected: (_) => setState(() => _selectedFilter = code),
                  );
                },
              ),
            ),
            Expanded(
              child: ordersAsync.when(
                loading: () => const OrdersSkeleton(),
                error: (err, _) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'تعذر تحميل بيانات التوريدات.',
                        style: TextStyle(color: MaterialsDarkTokens.textSecondary),
                      ),
                      const SizedBox(height: 10),
                      FilledButton(
                        onPressed: () => ref
                            .read(buyerOrdersNotifierProvider.notifier)
                            .load(),
                        child: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                ),
                data: (orders) {
                  final filtered = orders.where(_matchesFilter).toList();
                  if (filtered.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.local_shipping_outlined,
                              size: 52,
                              color: MaterialsDarkTokens.amber,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'لا توجد توريدات نشطة في هذه الحالة حالياً',
                              style: TextStyle(
                                color: MaterialsDarkTokens.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'عند تأكيد أي طلب توريد مواد بناء ستتمكن من متابعة مراحل التجهيز والشحن والتسليم هنا لحظياً.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: MaterialsDarkTokens.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () => ref
                        .read(buyerOrdersNotifierProvider.notifier)
                        .load(),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, idx) =>
                          _SupplyOrderCard(
                            order: filtered[idx],
                            stageIndex: _stageForOrderStatus(filtered[idx].status),
                            onChatTap: () =>
                                context.go(RouteNames.conversations),
                          ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SupplyOrderCard extends StatelessWidget {
  final OrderEntity order;
  final int stageIndex;
  final VoidCallback onChatTap;

  const _SupplyOrderCard({
    required this.order,
    required this.stageIndex,
    required this.onChatTap,
  });

  @override
  Widget build(BuildContext context) {
    const stages = ['تأكيد الطلب', 'التجهيز', 'في الطريق', 'تم التسليم'];
    final isCancelled = stageIndex == -1;

    return Container(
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
                  'طلب توريد #${order.orderNumber}',
                  style: const TextStyle(
                    color: MaterialsDarkTokens.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (isCancelled ? Colors.red : MaterialsDarkTokens.amber)
                      .withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  order.status,
                  style: TextStyle(
                    color: isCancelled ? Colors.redAccent : MaterialsDarkTokens.amber,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'الإجمالي: ${order.totalAmount} ${order.currency} • ${order.items.length} صنف',
            style: const TextStyle(
              color: MaterialsDarkTokens.textSecondary,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 12),
          if (!isCancelled)
            Row(
              children: [
                for (int i = 0; i < stages.length; i++) ...[
                  Expanded(
                    child: Column(
                      children: [
                        Icon(
                          i <= stageIndex
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          size: 18,
                          color: i <= stageIndex
                              ? MaterialsDarkTokens.amber
                              : MaterialsDarkTokens.textMuted,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          stages[i],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: i == stageIndex
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: i <= stageIndex
                                ? MaterialsDarkTokens.textPrimary
                                : MaterialsDarkTokens.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onChatTap,
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
              label: const Text('محادثة المورد'),
            ),
          ),
        ],
      ),
    );
  }
}
