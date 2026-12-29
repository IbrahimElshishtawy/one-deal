import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';
import 'package:market_space/features/orders/application/providers/orders_providers.dart';

/// Page 15/23 — Supply Schedules Page (chronological delivery & supply schedule)
class BuildingMaterialsSupplySchedulesPage extends ConsumerStatefulWidget {
  const BuildingMaterialsSupplySchedulesPage({super.key});

  @override
  ConsumerState<BuildingMaterialsSupplySchedulesPage> createState() =>
      _BuildingMaterialsSupplySchedulesPageState();
}

class _BuildingMaterialsSupplySchedulesPageState
    extends ConsumerState<BuildingMaterialsSupplySchedulesPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(buyerOrdersNotifierProvider.notifier).load(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(buyerOrdersNotifierProvider);

    return BmBuyerPageScaffold(
      title: 'جداول التوريد',
      subtitle: 'متابعة مواعيد تسليم الشحنات وجدولة توريد مواد البناء',
      body: ordersAsync.when(
        loading: () => const BmLoadingView(),
        error: (_, _) => BmErrorState(
          message: 'تعذر تحميل جداول التوريد.',
          onRetry: () => ref.read(buyerOrdersNotifierProvider.notifier).load(),
        ),
        data: (orders) {
          final active = orders
              .where((o) => !o.status.toUpperCase().contains('CANCEL'))
              .toList();
          if (active.isEmpty) {
            return const BmEmptyState(
              icon: Icons.calendar_month_outlined,
              title: 'لا توجد مواعيد توريد مجدولة',
              subtitle:
                  'عند تأكيد طلبات التوريد ستظهر مواعيد التسليم والجدول الزمني هنا.',
            );
          }

          return RefreshIndicator(
            color: MaterialsDarkTokens.amber,
            onRefresh: () =>
                ref.read(buyerOrdersNotifierProvider.notifier).load(),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: active.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, idx) {
                final order = active[idx];
                return BmSurfaceCard(
                  onTap: () => context.push(
                    '${RouteNames.buildingMaterialsOrderDetail}?id=${order.id}',
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: MaterialsDarkTokens.amber.withValues(
                            alpha: 0.14,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.local_shipping_outlined,
                          color: MaterialsDarkTokens.amber,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'توريد طلب #${order.orderNumber}',
                              style: const TextStyle(
                                color: MaterialsDarkTokens.textPrimary,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'عدد الأصناف: ${order.items.length} • الإجمالي: ${order.totalAmount} ${order.currency}',
                              style: const TextStyle(
                                color: MaterialsDarkTokens.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      BmStatusBadge(
                        label: order.status,
                        color: MaterialsDarkTokens.amber,
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
