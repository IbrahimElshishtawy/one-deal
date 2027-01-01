import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/design_system/loading/loading.dart';
import 'package:market_space/features/orders/application/providers/orders_providers.dart';
import 'package:market_space/features/orders/domain/entities/order_entity.dart';

class MyOrdersScreen extends ConsumerStatefulWidget {
  final String? categorySlug;
  final VoidCallback? onOpenTransactions;
  final VoidCallback? onOpenDrawer;

  const MyOrdersScreen({
    super.key,
    this.categorySlug,
    this.onOpenTransactions,
    this.onOpenDrawer,
  });

  @override
  ConsumerState<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends ConsumerState<MyOrdersScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_loadOrders);
  }

  AsyncValue<List<OrderEntity>> _ordersState(WidgetRef ref) {
    final categorySlug = widget.categorySlug;
    return categorySlug == null
        ? ref.watch(buyerOrdersNotifierProvider)
        : ref.watch(buyerOrdersByCategoryProvider(categorySlug));
  }

  Future<void> _loadOrders() {
    final categorySlug = widget.categorySlug;
    return categorySlug == null
        ? ref.read(buyerOrdersNotifierProvider.notifier).load()
        : ref.read(buyerOrdersByCategoryProvider(categorySlug).notifier).load();
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = _ordersState(ref);
    final theme = Theme.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      appBar: AppBar(
        title: Text(isAr ? 'طلباتي' : 'My Orders'),
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 1,
        actions: [
          if (widget.onOpenTransactions != null)
            IconButton(
              tooltip: isAr ? 'مركز المعاملات' : 'Transaction Center',
              onPressed: widget.onOpenTransactions,
              icon: const Icon(Icons.account_balance_wallet_outlined),
            ),
          if (widget.onOpenDrawer != null)
            IconButton(
              tooltip: isAr ? 'قائمة الأزياء' : 'Fashion menu',
              onPressed: widget.onOpenDrawer,
              icon: const Icon(Icons.menu_rounded),
            ),
        ],
      ),
      body: ordersAsync.when(
        loading: () => const OrdersSkeleton(),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 44,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(height: 12),
                Text(
                  isAr
                      ? 'تعذر تحميل الطلبات. حاول مرة أخرى.'
                      : 'Could not load orders. Please try again.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () => _loadOrders(),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(isAr ? 'إعادة المحاولة' : 'Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (orders) {
          if (orders.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.receipt_long_outlined,
                      size: 52,
                      color: theme.colorScheme.outline,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isAr ? 'لا توجد طلبات حتى الآن' : 'No orders yet',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isAr
                          ? 'ستظهر طلباتك وحالة الشحن والدفع هنا فور إتمام الشراء.'
                          : 'Your orders, payment status, and shipment updates will appear here.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => _loadOrders(),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) =>
                  _OrderCard(order: orders[index], isAr: isAr),
            ),
          );
        },
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final OrderEntity order;
  final bool isAr;

  const _OrderCard({required this.order, required this.isAr});

  Color _statusColor(String status, ColorScheme scheme) {
    switch (status) {
      case 'COMPLETED':
      case 'DELIVERED':
        return const Color(0xFF15803D);
      case 'CANCELLED':
      case 'REJECTED':
        return scheme.error;
      case 'DISPUTED':
        return const Color(0xFFB45309);
      default:
        return scheme.primary;
    }
  }

  String _statusLabel(String status) {
    if (!isAr) return status.replaceAll('_', ' ');
    switch (status) {
      case 'PENDING_SELLER':
        return 'بانتظار البائع';
      case 'CONFIRMED':
        return 'تم التأكيد';
      case 'PROCESSING':
        return 'قيد التجهيز';
      case 'READY_FOR_SHIPMENT':
        return 'جاهز للشحن';
      case 'SHIPPED':
        return 'تم الشحن';
      case 'DELIVERED':
        return 'تم التسليم';
      case 'COMPLETED':
        return 'مكتمل';
      case 'DISPUTED':
        return 'قيد النزاع';
      case 'REJECTED':
        return 'مرفوض';
      case 'CANCELLED':
        return 'ملغي';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final badgeColor = _statusColor(order.status, scheme);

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
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _statusLabel(order.status),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: badgeColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isAr
                    ? 'العناصر: ${order.items.length}'
                    : 'Items: ${order.items.length}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Text(
                '${order.totalAmount} ${order.currency}',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(
                Icons.payments_outlined,
                size: 15,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                '${order.paymentMethod} · ${order.paymentStatus}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
