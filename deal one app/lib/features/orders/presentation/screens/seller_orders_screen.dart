import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/loading/loading.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_tokens.dart';
import 'package:market_space/features/orders/application/providers/orders_providers.dart';
import 'package:market_space/features/orders/domain/entities/order_entity.dart';

class SellerOrdersScreen extends ConsumerStatefulWidget {
  final String? categorySlug;
  final bool embedded;

  const SellerOrdersScreen({
    super.key,
    this.categorySlug,
    this.embedded = false,
  });

  @override
  ConsumerState<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends ConsumerState<SellerOrdersScreen> {
  String _selectedFilter = 'ALL';

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref
          .read(sellerOrdersNotifierProvider.notifier)
          .load(categorySlug: widget.categorySlug),
    );
  }

  List<OrderEntity> _applyFilter(List<OrderEntity> orders) {
    return switch (_selectedFilter) {
      'NEW' => orders.where((o) => o.status == 'PENDING_SELLER').toList(),
      'CONFIRMED' => orders.where((o) => o.status == 'CONFIRMED').toList(),
      'PREPARING' => orders
          .where(
            (o) =>
                o.status == 'PROCESSING' || o.status == 'READY_FOR_SHIPMENT',
          )
          .toList(),
      'SHIPPED' => orders.where((o) => o.status == 'SHIPPED').toList(),
      'COMPLETED' => orders
          .where((o) => o.status == 'DELIVERED' || o.status == 'COMPLETED')
          .toList(),
      'CANCELLED' => orders
          .where((o) => o.status == 'CANCELLED' || o.status == 'REJECTED')
          .toList(),
      'RETURNS' => orders.where((o) => o.status == 'DISPUTED').toList(),
      _ => orders,
    };
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(sellerOrdersNotifierProvider);
    final theme = Theme.of(context);
    final isAr = Directionality.of(context) == TextDirection.rtl;

    final filters = <(String, String, String)>[
      ('ALL', 'الكل', 'All'),
      ('NEW', 'جديد', 'New'),
      ('CONFIRMED', 'قيد التأكيد', 'Confirmed'),
      ('PREPARING', 'قيد التجهيز', 'Preparing'),
      ('SHIPPED', 'في الشحن', 'Shipped'),
      ('COMPLETED', 'مكتمل', 'Completed'),
      ('CANCELLED', 'ملغي', 'Cancelled'),
      ('RETURNS', 'مرتجعات', 'Returns'),
    ];

    final content = Column(
      children: [
        SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            itemCount: filters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final (key, labelAr, labelEn) = filters[index];
              final selected = _selectedFilter == key;
              return ChoiceChip(
                label: Text(isAr ? labelAr : labelEn),
                selected: selected,
                onSelected: (_) => setState(() => _selectedFilter = key),
              );
            },
          ),
        ),
        Expanded(
          child: ordersAsync.when(
            loading: () => const OrdersSkeleton(),
            error: (_, _) => Center(
              child: FilledButton.icon(
                onPressed: () => ref
                    .read(sellerOrdersNotifierProvider.notifier)
                    .load(categorySlug: widget.categorySlug),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
              ),
            ),
            data: (orders) {
              final filtered = _applyFilter(orders);
              if (filtered.isEmpty) {
                return Center(
                  child: Text(
                    isAr
                        ? 'لا توجد طلبات مطابقة حالياً.'
                        : 'No matching incoming orders.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () => ref
                    .read(sellerOrdersNotifierProvider.notifier)
                    .load(categorySlug: widget.categorySlug),
                child: ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    DealOneBottomNavTokens.safeScrollBottomPadding(context),
                  ),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) => _SellerOrderCard(
                    order: filtered[index],
                    isAr: isAr,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );

    if (widget.embedded) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'الطلبات الواردة' : 'Incoming Orders'),
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      body: content,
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
              if (order.status == 'PROCESSING')
                FilledButton(
                  onPressed: () =>
                      notifier.transition(order.id, 'READY_FOR_SHIPMENT'),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(isAr ? 'جاهز للشحن' : 'Ready to Ship'),
                ),
              if (order.status == 'READY_FOR_SHIPMENT')
                FilledButton(
                  onPressed: () => notifier.transition(order.id, 'SHIPPED'),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(isAr ? 'تم الشحن' : 'Mark Shipped'),
                ),
              if (order.status == 'SHIPPED')
                FilledButton(
                  onPressed: () => notifier.transition(order.id, 'DELIVERED'),
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(isAr ? 'إكمال الطلب' : 'Mark Delivered'),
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
