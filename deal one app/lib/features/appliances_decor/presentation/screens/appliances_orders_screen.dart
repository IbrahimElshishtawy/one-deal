import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/features/orders/application/providers/orders_providers.dart';
import 'package:market_space/features/orders/domain/entities/order_entity.dart';

const String kHomeAppliancesDepartmentSlug = 'home-appliances';

class _OrderFilterTab {
  final String label;
  final String? status;
  const _OrderFilterTab(this.label, this.status);
}

const List<_OrderFilterTab> _buyerFilterTabs = [
  _OrderFilterTab('الكل', null),
  _OrderFilterTab('بانتظار التأكيد', 'PENDING_SELLER'),
  _OrderFilterTab('تم التأكيد', 'CONFIRMED'),
  _OrderFilterTab('جاري التجهيز', 'PROCESSING'),
  _OrderFilterTab('جاهز للشحن', 'READY_FOR_SHIPMENT'),
  _OrderFilterTab('تم الشحن', 'SHIPPED'),
  _OrderFilterTab('تم التوصيل', 'DELIVERED'),
  _OrderFilterTab('مكتمل', 'COMPLETED'),
  _OrderFilterTab('ملغي', 'CANCELLED'),
  _OrderFilterTab('مرتجع', 'DISPUTED'),
];

const List<_OrderFilterTab> _sellerFilterTabs = [
  _OrderFilterTab('الكل', null),
  _OrderFilterTab('طلبات جديدة', 'PENDING_SELLER'),
  _OrderFilterTab('بانتظار التأكيد', 'CONFIRMED'),
  _OrderFilterTab('جاري التجهيز', 'PROCESSING'),
  _OrderFilterTab('جاهز للشحن', 'READY_FOR_SHIPMENT'),
  _OrderFilterTab('تم الشحن', 'SHIPPED'),
  _OrderFilterTab('تم التوصيل', 'DELIVERED'),
  _OrderFilterTab('مكتمل', 'COMPLETED'),
  _OrderFilterTab('طلبات الإلغاء', 'CANCELLED'),
  _OrderFilterTab('طلبات الإرجاع', 'DISPUTED'),
];

String _statusLabelAr(String status) {
  switch (status) {
    case 'PENDING_SELLER':
      return 'بانتظار التأكيد';
    case 'CONFIRMED':
      return 'تم التأكيد';
    case 'PROCESSING':
      return 'جاري التجهيز';
    case 'READY_FOR_SHIPMENT':
      return 'جاهز للشحن';
    case 'SHIPPED':
      return 'تم الشحن';
    case 'DELIVERED':
      return 'تم التوصيل';
    case 'COMPLETED':
      return 'مكتمل';
    case 'CANCELLED':
      return 'ملغي';
    case 'REJECTED':
      return 'مرفوض';
    case 'DISPUTED':
      return 'مرتجع / نزاع';
    default:
      return status;
  }
}

Color _statusColor(String status) {
  switch (status) {
    case 'COMPLETED':
    case 'DELIVERED':
      return const Color(0xFF22C55E);
    case 'CANCELLED':
    case 'REJECTED':
    case 'DISPUTED':
      return const Color(0xFFEF4444);
    default:
      return const Color(0xFFF59E0B);
  }
}

/// Dedicated, strictly isolated Buyer Orders screen for Home Appliances & Decor.
class AppliancesBuyerOrdersScreen extends ConsumerStatefulWidget {
  const AppliancesBuyerOrdersScreen({super.key});

  @override
  ConsumerState<AppliancesBuyerOrdersScreen> createState() =>
      _AppliancesBuyerOrdersScreenState();
}

class _AppliancesBuyerOrdersScreenState
    extends ConsumerState<AppliancesBuyerOrdersScreen> {
  int _selectedTabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final activeStatus = _buyerFilterTabs[_selectedTabIndex].status;
    final statsAsync = ref.watch(
      departmentBuyerOrderStatsProvider(kHomeAppliancesDepartmentSlug),
    );
    final ordersAsync = ref.watch(
      departmentBuyerOrdersProvider((
        departmentSlug: kHomeAppliancesDepartmentSlug,
        status: activeStatus,
      )),
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B0F17),
        appBar: AppBar(
          backgroundColor: const Color(0xFF111827),
          title: const Text('طلبات الأجهزة والديكور'),
        ),
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(
                departmentBuyerOrderStatsProvider(
                  kHomeAppliancesDepartmentSlug,
                ),
              );
              ref.invalidate(
                departmentBuyerOrdersProvider((
                  departmentSlug: kHomeAppliancesDepartmentSlug,
                  status: activeStatus,
                )),
              );
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                statsAsync.when(
                  data: (stats) => _StatsOverviewGrid(stats: stats),
                  loading: () => const SizedBox(
                    height: 84,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, _) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 12),
                _FilterChipsBar(
                  tabs: _buyerFilterTabs,
                  selectedIndex: _selectedTabIndex,
                  onSelected: (i) => setState(() => _selectedTabIndex = i),
                ),
                const SizedBox(height: 14),
                ordersAsync.when(
                  data: (orders) {
                    if (orders.isEmpty) {
                      return const _EmptyOrdersView(
                        message:
                            'لا توجد طلبات في قسم الأجهزة الكهربائية والديكور حالياً',
                      );
                    }
                    return Column(
                      children: orders
                          .map(
                            (o) => _OrderSummaryCard(
                              order: o,
                              isSeller: false,
                              onTapDetails: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => AppliancesOrderDetailScreen(
                                    order: o,
                                    isSeller: false,
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                  loading: () => const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (err, _) => _ErrorOrdersView(
                    message: err.toString(),
                    onRetry: () => ref.invalidate(
                      departmentBuyerOrdersProvider((
                        departmentSlug: kHomeAppliancesDepartmentSlug,
                        status: activeStatus,
                      )),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dedicated, strictly isolated Seller Orders screen for Home Appliances & Decor.
class AppliancesSellerOrdersScreen extends ConsumerStatefulWidget {
  const AppliancesSellerOrdersScreen({super.key});

  @override
  ConsumerState<AppliancesSellerOrdersScreen> createState() =>
      _AppliancesSellerOrdersScreenState();
}

class _AppliancesSellerOrdersScreenState
    extends ConsumerState<AppliancesSellerOrdersScreen> {
  int _selectedTabIndex = 0;

  Future<void> _transition(
    OrderEntity order,
    String toStatus, {
    String? reason,
  }) async {
    try {
      await ref.read(ordersRepositoryProvider).transitionBySeller(
            orderId: order.id,
            toStatus: toStatus,
            reason: reason,
          );
      if (!mounted) return;
      final activeStatus = _sellerFilterTabs[_selectedTabIndex].status;
      ref.invalidate(
        departmentSellerOrderStatsProvider(kHomeAppliancesDepartmentSlug),
      );
      ref.invalidate(
        departmentSellerOrdersProvider((
          departmentSlug: kHomeAppliancesDepartmentSlug,
          status: activeStatus,
        )),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم تحديث حالة الطلب إلى ${_statusLabelAr(toStatus)}'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تحديث الطلب: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeStatus = _sellerFilterTabs[_selectedTabIndex].status;
    final statsAsync = ref.watch(
      departmentSellerOrderStatsProvider(kHomeAppliancesDepartmentSlug),
    );
    final ordersAsync = ref.watch(
      departmentSellerOrdersProvider((
        departmentSlug: kHomeAppliancesDepartmentSlug,
        status: activeStatus,
      )),
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B0F17),
        appBar: AppBar(
          backgroundColor: const Color(0xFF111827),
          title: const Text('إدارة طلبات الأجهزة والديكور'),
        ),
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(
                departmentSellerOrderStatsProvider(
                  kHomeAppliancesDepartmentSlug,
                ),
              );
              ref.invalidate(
                departmentSellerOrdersProvider((
                  departmentSlug: kHomeAppliancesDepartmentSlug,
                  status: activeStatus,
                )),
              );
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: [
                statsAsync.when(
                  data: (stats) => _StatsOverviewGrid(stats: stats),
                  loading: () => const SizedBox(
                    height: 84,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, _) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 12),
                _FilterChipsBar(
                  tabs: _sellerFilterTabs,
                  selectedIndex: _selectedTabIndex,
                  onSelected: (i) => setState(() => _selectedTabIndex = i),
                ),
                const SizedBox(height: 14),
                ordersAsync.when(
                  data: (orders) {
                    if (orders.isEmpty) {
                      return const _EmptyOrdersView(
                        message:
                            'لا توجد طلبات واردة لقسم الأجهزة الكهربائية والديكور حالياً',
                      );
                    }
                    return Column(
                      children: orders
                          .map(
                            (o) => _OrderSummaryCard(
                              order: o,
                              isSeller: true,
                              onSellerTransition: (toStatus) =>
                                  _transition(o, toStatus),
                              onTapDetails: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => AppliancesOrderDetailScreen(
                                    order: o,
                                    isSeller: true,
                                  ),
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                  loading: () => const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (err, _) => _ErrorOrdersView(
                    message: err.toString(),
                    onRetry: () => ref.invalidate(
                      departmentSellerOrdersProvider((
                        departmentSlug: kHomeAppliancesDepartmentSlug,
                        status: activeStatus,
                      )),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AppliancesOrderDetailScreen extends StatelessWidget {
  final OrderEntity order;
  final bool isSeller;

  const AppliancesOrderDetailScreen({
    super.key,
    required this.order,
    required this.isSeller,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor = _statusColor(order.status);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B0F17),
        appBar: AppBar(
          backgroundColor: const Color(0xFF111827),
          title: Text('تفاصيل الطلب #${order.orderNumber}'),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF141B29),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF1F2937)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '#${order.orderNumber}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            _statusLabelAr(order.status),
                            style: TextStyle(
                              color: badgeColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'حالة الدفع: ${order.paymentStatus} (${order.paymentMethod})',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'المجموع الفرعي: ${order.subtotalAmount} ${order.currency}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    Text(
                      'الشحن: ${order.shippingAmount} ${order.currency}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'الإجمالي: ${order.totalAmount} ${order.currency}',
                      style: const TextStyle(
                        color: Color(0xFFF59E0B),
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'المنتجات المطلوبة',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 8),
              ...order.items.map(
                (item) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF141B29),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF1F2937)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.titleSnapshot,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'الكمية: ${item.quantity}',
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${item.lineTotalAmount} ${item.currency}',
                        style: const TextStyle(
                          color: Color(0xFFF59E0B),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsOverviewGrid extends StatelessWidget {
  final DepartmentOrderStats stats;
  const _StatsOverviewGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    final items = [
      ('إجمالي الطلبات', stats.total, const Color(0xFFF59E0B)),
      ('قيد المعالجة', stats.inProgress, const Color(0xFF38BDF8)),
      ('في الطريق', stats.inTransit, const Color(0xFFA78BFA)),
      ('مكتملة', stats.completed, const Color(0xFF22C55E)),
      ('ملغية / مرتجعة', stats.cancelledOrReturned, const Color(0xFFEF4444)),
    ];
    return SizedBox(
      height: 78,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final (label, count, color) = items[i];
          return Container(
            width: 126,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFF141B29),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF1F2937)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$count',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _FilterChipsBar extends StatelessWidget {
  final List<_OrderFilterTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _FilterChipsBar({
    required this.tabs,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: tabs.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final selected = i == selectedIndex;
          return ChoiceChip(
            label: Text(tabs[i].label),
            selected: selected,
            selectedColor: const Color(0xFFF59E0B),
            backgroundColor: const Color(0xFF141B29),
            labelStyle: TextStyle(
              color: selected ? Colors.black : Colors.white70,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            onSelected: (_) => onSelected(i),
          );
        },
      ),
    );
  }
}

class _OrderSummaryCard extends StatelessWidget {
  final OrderEntity order;
  final bool isSeller;
  final VoidCallback onTapDetails;
  final ValueChanged<String>? onSellerTransition;

  const _OrderSummaryCard({
    required this.order,
    required this.isSeller,
    required this.onTapDetails,
    this.onSellerTransition,
  });

  String? _nextSellerStatus(String current) {
    switch (current) {
      case 'PENDING_SELLER':
        return 'CONFIRMED';
      case 'CONFIRMED':
        return 'PROCESSING';
      case 'PROCESSING':
        return 'READY_FOR_SHIPMENT';
      case 'READY_FOR_SHIPMENT':
        return 'SHIPPED';
      case 'SHIPPED':
        return 'DELIVERED';
      default:
        return null;
    }
  }

  String _nextSellerActionLabel(String next) {
    switch (next) {
      case 'CONFIRMED':
        return 'قبول الطلب';
      case 'PROCESSING':
        return 'بدء التجهيز';
      case 'READY_FOR_SHIPMENT':
        return 'جاهز للشحن';
      case 'SHIPPED':
        return 'تأكيد الشحن';
      case 'DELIVERED':
        return 'تأكيد التسليم';
      default:
        return next;
    }
  }

  @override
  Widget build(BuildContext context) {
    final badgeColor = _statusColor(order.status);
    final firstItem = order.items.isNotEmpty ? order.items.first : null;
    final nextStatus = isSeller ? _nextSellerStatus(order.status) : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF141B29),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF1F2937)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '#${order.orderNumber}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  _statusLabelAr(order.status),
                  style: TextStyle(
                    color: badgeColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (firstItem != null) ...[
            const SizedBox(height: 8),
            Text(
              firstItem.titleSnapshot,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              'الكمية: ${firstItem.quantity}${order.items.length > 1 ? ' (+${order.items.length - 1} منتجات أخرى)' : ''}',
              style: const TextStyle(color: Colors.white60, fontSize: 12),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${order.totalAmount} ${order.currency}',
                style: const TextStyle(
                  color: Color(0xFFF59E0B),
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              Row(
                children: [
                  TextButton(
                    onPressed: onTapDetails,
                    child: const Text('عرض التفاصيل'),
                  ),
                  if (nextStatus != null && onSellerTransition != null)
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF59E0B),
                        foregroundColor: Colors.black,
                      ),
                      onPressed: () => onSellerTransition!(nextStatus),
                      child: Text(_nextSellerActionLabel(nextStatus)),
                    ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyOrdersView extends StatelessWidget {
  final String message;
  const _EmptyOrdersView({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: const Color(0xFF141B29),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF1F2937)),
      ),
      child: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70),
        ),
      ),
    );
  }
}

class _ErrorOrdersView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorOrdersView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF141B29),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF7F1D1D)),
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFFCA5A5)),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: onRetry,
            child: const Text('إعادة المحاولة'),
          ),
        ],
      ),
    );
  }
}
