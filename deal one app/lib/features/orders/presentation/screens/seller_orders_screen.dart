import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/loading/loading.dart';
import 'package:market_space/features/orders/application/providers/orders_providers.dart';
import 'package:market_space/features/orders/domain/entities/order_entity.dart';

class SellerOrdersScreen extends ConsumerStatefulWidget {
  const SellerOrdersScreen({super.key});

  @override
  ConsumerState<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends ConsumerState<SellerOrdersScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(sellerOrdersNotifierProvider.notifier).load());
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(sellerOrdersNotifierProvider);
    final theme = Theme.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'الطلبات الواردة' : 'Incoming Orders'),
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      body: ordersAsync.when(
        loading: () => const OrdersSkeleton(),
        error: (_, _) => Center(
          child: FilledButton.icon(
            onPressed: () =>
                ref.read(sellerOrdersNotifierProvider.notifier).load(),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
          ),
        ),
        data: (orders) {
          if (orders.isEmpty) {
            return Center(
              child: Text(
                isAr ? 'لا توجد طلبات واردة حالياً.' : 'No incoming orders yet.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () =>
                ref.read(sellerOrdersNotifierProvider.notifier).load(),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _SellerOrderCard(
                order: orders[index],
                isAr: isAr,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SellerOrderCard extends ConsumerWidget {
  final OrderEntity order;
  final bool isAr;

  const _SellerOrderCard({required this.order, required this.isAr});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final notifier = ref.read(sellerOrdersNotifierProvider.notifier);

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.7)),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.orderNumber,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${order.totalAmount} ${order.currency}',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${order.status} · ${order.paymentMethod} (${order.paymentStatus})',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (order.status == 'PENDING_SELLER') ...[
                FilledButton(
                  onPressed: () => notifier.transition(order.id, 'CONFIRMED'),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(isAr ? 'قبول الطلب' : 'Accept'),
                ),
                OutlinedButton(
                  onPressed: () => notifier.transition(order.id, 'REJECTED'),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(isAr ? 'رفض' : 'Reject'),
                ),
              ],
              if (order.status == 'CONFIRMED')
                FilledButton(
                  onPressed: () => notifier.transition(order.id, 'PROCESSING'),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(isAr ? 'بدء التجهيز' : 'Start Processing'),
                ),
              if (order.paymentStatus == 'AWAITING_VERIFICATION') ...[
                FilledButton.tonal(
                  onPressed: () => notifier.reviewTransfer(order.id, 'APPROVE'),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(isAr ? 'اعتماد التحويل' : 'Approve Transfer'),
                ),
                OutlinedButton(
                  onPressed: () => notifier.reviewTransfer(order.id, 'REJECT'),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(isAr ? 'رفض التحويل' : 'Reject Transfer'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
