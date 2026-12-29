import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/building_materials/presentation/widgets/bm_buyer_page_shell.dart';
import 'package:market_space/features/construction_electrical/presentation/theme/materials_dark_tokens.dart';
import 'package:market_space/features/orders/application/providers/orders_providers.dart';

/// Page 10/23 — Payments & Outstanding Balances Page
class BuildingMaterialsPaymentsBalancesPage extends ConsumerStatefulWidget {
  const BuildingMaterialsPaymentsBalancesPage({super.key});

  @override
  ConsumerState<BuildingMaterialsPaymentsBalancesPage> createState() =>
      _BuildingMaterialsPaymentsBalancesPageState();
}

class _BuildingMaterialsPaymentsBalancesPageState
    extends ConsumerState<BuildingMaterialsPaymentsBalancesPage> {
  String _filter = 'ALL';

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
      title: 'المدفوعات والمستحقات',
      subtitle: 'متابعة المدفوعات المسددة والمبالغ المستحقة لمشترياتك',
      actions: [
        IconButton(
          tooltip: 'مركز المعاملات',
          icon: const Icon(Icons.account_balance_wallet_outlined),
          onPressed: () => context.push(RouteNames.buyerTransactionCenter),
        ),
      ],
      body: ordersAsync.when(
        loading: () => const BmLoadingView(),
        error: (_, _) => BmErrorState(
          message: 'تعذر تحميل بيانات المدفوعات والمستحقات.',
          onRetry: () => ref.read(buyerOrdersNotifierProvider.notifier).load(),
        ),
        data: (orders) {
          double totalPaid = 0;
          double totalDue = 0;
          for (final o in orders) {
            final st = o.status.toUpperCase();
            if (st.contains('CANCEL')) continue;
            final amount = double.tryParse(o.totalAmount) ?? 0;
            if (st.contains('DELIVER') ||
                st.contains('COMPLET') ||
                st.contains('PAID')) {
              totalPaid += amount;
            } else {
              totalDue += amount;
            }
          }

          final filtered = orders.where((o) {
            final st = o.status.toUpperCase();
            if (_filter == 'PAID') {
              return st.contains('DELIVER') ||
                  st.contains('COMPLET') ||
                  st.contains('PAID');
            }
            if (_filter == 'DUE') {
              return !st.contains('DELIVER') &&
                  !st.contains('COMPLET') &&
                  !st.contains('PAID') &&
                  !st.contains('CANCEL');
            }
            return true;
          }).toList();

          return RefreshIndicator(
            color: MaterialsDarkTokens.amber,
            onRefresh: () =>
                ref.read(buyerOrdersNotifierProvider.notifier).load(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: BmKpiTile(
                        label: 'إجمالي المدفوع',
                        value: '${totalPaid.toStringAsFixed(0)} ج.م',
                        icon: Icons.check_circle_outline_rounded,
                        accentColor: Colors.greenAccent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: BmKpiTile(
                        label: 'المستحقات الجارية',
                        value: '${totalDue.toStringAsFixed(0)} ج.م',
                        icon: Icons.pending_actions_rounded,
                        accentColor: MaterialsDarkTokens.amber,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final (code, label) in const [
                      ('ALL', 'الكل'),
                      ('DUE', 'مستحقة'),
                      ('PAID', 'مدفوعة'),
                    ]) ...[
                      ChoiceChip(
                        label: Text(label),
                        selected: _filter == code,
                        selectedColor: MaterialsDarkTokens.amber,
                        labelStyle: TextStyle(
                          color: _filter == code
                              ? Colors.black
                              : MaterialsDarkTokens.textPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                        onSelected: (_) => setState(() => _filter = code),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                if (filtered.isEmpty)
                  const BmEmptyState(
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'لا توجد معاملات مالية مطابقة',
                    subtitle: 'ستظهر حركات الدفع والمستحقات المرتبطة بطلباتك هنا.',
                  )
                else
                  for (final order in filtered) ...[
                    BmSurfaceCard(
                      onTap: () => context.push(
                        '${RouteNames.buildingMaterialsOrderDetail}?id=${order.id}',
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'طلب #${order.orderNumber}',
                                  style: const TextStyle(
                                    color: MaterialsDarkTokens.textPrimary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  order.status,
                                  style: const TextStyle(
                                    color: MaterialsDarkTokens.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${order.totalAmount} ${order.currency}',
                            style: const TextStyle(
                              color: MaterialsDarkTokens.amber,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          );
        },
      ),
    );
  }
}
