import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';
import 'package:market_space/features/orders/application/providers/orders_providers.dart';

/// Page 9/23 — Invoices & Documents Page (wired to live buyer orders & Transaction Center)
class BuildingMaterialsInvoicesDocumentsPage extends ConsumerStatefulWidget {
  const BuildingMaterialsInvoicesDocumentsPage({super.key});

  @override
  ConsumerState<BuildingMaterialsInvoicesDocumentsPage> createState() =>
      _BuildingMaterialsInvoicesDocumentsPageState();
}

class _BuildingMaterialsInvoicesDocumentsPageState
    extends ConsumerState<BuildingMaterialsInvoicesDocumentsPage> {
  String _query = '';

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
      title: 'الفواتير والمستندات',
      subtitle: 'عرض وتنزيل فواتير الشراء ومستندات التوريد المعتمدة',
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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: BmSearchBar(
              hintText: 'ابحث برقم الفاتورة أو الطلب...',
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: ordersAsync.when(
              loading: () => const BmLoadingView(),
              error: (_, _) => BmErrorState(
                message: 'تعذر تحميل الفواتير والمستندات.',
                onRetry: () =>
                    ref.read(buyerOrdersNotifierProvider.notifier).load(),
              ),
              data: (orders) {
                final filtered = _query.isEmpty
                    ? orders
                    : orders
                          .where(
                            (o) => o.orderNumber.toLowerCase().contains(_query),
                          )
                          .toList();
                if (filtered.isEmpty) {
                  return const BmEmptyState(
                    icon: Icons.description_outlined,
                    title: 'لا توجد فواتير صادرة بعد',
                    subtitle:
                        'تظهر الفواتير والمستندات تلقائياً عند تأكيد طلبات الشراء.',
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
                                Icons.receipt_rounded,
                                color: MaterialsDarkTokens.amber,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'فاتورة طلب #${order.orderNumber}',
                                    style: const TextStyle(
                                      color: MaterialsDarkTokens.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${order.totalAmount} ${order.currency} • ${order.status}',
                                    style: const TextStyle(
                                      color: MaterialsDarkTokens.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_left_rounded,
                              color: MaterialsDarkTokens.textSecondary,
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
