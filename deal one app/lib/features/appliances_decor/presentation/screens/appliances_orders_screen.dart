import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/design_system/loading/loading.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_tokens.dart';
import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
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
  _OrderFilterTab('جديد', 'PENDING_SELLER'),
  _OrderFilterTab('تم التأكيد', 'CONFIRMED'),
  _OrderFilterTab('قيد التجهيز', 'PROCESSING'),
  _OrderFilterTab('جاهز للشحن', 'READY_FOR_SHIPMENT'),
  _OrderFilterTab('تم الشحن', 'SHIPPED'),
  _OrderFilterTab('تم التسليم', 'DELIVERED'),
  _OrderFilterTab('ملغي', 'CANCELLED'),
  _OrderFilterTab('استرجاع / استبدال', 'DISPUTED'),
];

String _statusLabelAr(String status) {
  switch (status) {
    case 'PENDING_SELLER':
      return 'جديد';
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
    case 'CANCELLED':
      return 'ملغي';
    case 'REJECTED':
      return 'مرفوض';
    case 'DISPUTED':
      return 'استرجاع / استبدال';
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
        backgroundColor: DealOneTokens.pageBgOf(context),
        extendBody: true,
        bottomNavigationBar: const DealOneSectionBottomNav(
          sectionId: kHomeAppliancesDepartmentSlug,
          activeTabId: SectionNavigationRegistry.ordersTabId,
        ),
        appBar: AppBar(
          title: const Text('طلبات الأجهزة والديكور'),
          centerTitle: false,
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.notifications_outlined),
              tooltip: 'الإشعارات',
              onPressed: () => context.push(RouteNames.globalNotifications),
            ),
          ],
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
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                DealOneBottomNavTokens.safeScrollBottomPadding(context),
              ),
              children: [
                statsAsync.when(
                  data: (stats) => _StatsOverviewGrid(stats: stats),
                  loading: () => const SizedBox(
                    height: 82,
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
                  loading: () => const SizedBox(
              height: 320,
              child: OrdersSkeleton(),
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

/// Dedicated, strictly isolated Seller Orders screen for Home Appliances & Decor,
/// matching the Deal One Real Estate Seller Orders design system.
class AppliancesSellerOrdersScreen extends ConsumerStatefulWidget {
  final bool embedded;

  const AppliancesSellerOrdersScreen({
    super.key,
    this.embedded = false,
  });

  @override
  ConsumerState<AppliancesSellerOrdersScreen> createState() =>
      _AppliancesSellerOrdersScreenState();
}

class _AppliancesSellerOrdersScreenState
    extends ConsumerState<AppliancesSellerOrdersScreen> {
  int _selectedTabIndex = 0;
  String _searchQuery = '';
  bool _isMutating = false;

  Future<void> _transition(
    OrderEntity order,
    String toStatus, {
    String? reason,
  }) async {
    if (_isMutating) return;
    setState(() => _isMutating = true);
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
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _confirmReject(OrderEntity order) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('رفض الطلب'),
        content: TextField(
          controller: controller,
          maxLines: 2,
          decoration: const InputDecoration(
            hintText: 'اكتب سبب رفض الطلب (إلزامي)...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) Navigator.of(ctx).pop(text);
            },
            child: const Text('تأكيد الرفض'),
          ),
        ],
      ),
    );
    if (reason != null && reason.isNotEmpty) {
      await _transition(order, 'REJECTED', reason: reason);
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

    final body = RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(
          departmentSellerOrderStatsProvider(kHomeAppliancesDepartmentSlug),
        );
        ref.invalidate(
          departmentSellerOrdersProvider((
            departmentSlug: kHomeAppliancesDepartmentSlug,
            status: activeStatus,
          )),
        );
      },
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          DealOneBottomNavTokens.safeScrollBottomPadding(context),
        ),
        children: [
          statsAsync.when(
            data: (stats) => _StatsOverviewGrid(
              stats: stats,
              isSeller: true,
              selectedTabIndex: _selectedTabIndex,
              onSelectTab: (idx) => setState(() => _selectedTabIndex = idx),
            ),
            loading: () => const SizedBox(
              height: 82,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: (v) => setState(() => _searchQuery = v.trim()),
            decoration: InputDecoration(
              hintText: 'ابحث برقم الطلب أو اسم المنتج...',
              prefixIcon: const Icon(Icons.search_rounded, size: 20),
              filled: true,
              fillColor: DealOneTokens.cardSurfaceOf(context),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: DealOneTokens.cardBorderOf(context)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: DealOneTokens.cardBorderOf(context)),
              ),
            ),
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
              final q = _searchQuery.toLowerCase();
              final filtered = q.isEmpty
                  ? orders
                  : orders.where((o) {
                      final inNumber = o.orderNumber.toLowerCase().contains(q);
                      final inItems = o.items.any(
                        (i) => i.titleSnapshot.toLowerCase().contains(q),
                      );
                      return inNumber || inItems;
                    }).toList();

              if (filtered.isEmpty) {
                return const _EmptyOrdersView(
                  message:
                      'لا توجد طلبات واردة لقسم الأجهزة الكهربائية والديكور حالياً',
                );
              }
              return Column(
                children: filtered
                    .map(
                      (o) => _OrderSummaryCard(
                        order: o,
                        isSeller: true,
                        onSellerTransition: (toStatus) =>
                            _transition(o, toStatus),
                        onSellerReject: o.status == 'PENDING_SELLER'
                            ? () => _confirmReject(o)
                            : null,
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
            loading: () => const SizedBox(
              height: 320,
              child: OrdersSkeleton(),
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
    );

    if (widget.embedded) {
      return body;
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: DealOneTokens.pageBgOf(context),
        extendBody: true,
        bottomNavigationBar: const DealOneSectionBottomNav(
          sectionId: kHomeAppliancesDepartmentSlug,
          activeTabId: SectionNavigationRegistry.ordersTabId,
        ),
        appBar: AppBar(
          title: const Text('الطلبات'),
          centerTitle: false,
          elevation: 0,
        ),
        body: SafeArea(child: body),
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
    final surface = DealOneTokens.cardSurfaceOf(context);
    final border = DealOneTokens.cardBorderOf(context);
    final textPrimary = DealOneTokens.textPrimaryOf(context);
    final textSecondary = DealOneTokens.textSecondaryOf(context);

    final steps = [
      ('تم إنشاء الطلب', true),
      (
        'تم تأكيد الطلب',
        const [
          'CONFIRMED',
          'PROCESSING',
          'READY_FOR_SHIPMENT',
          'SHIPPED',
          'DELIVERED',
          'COMPLETED',
        ].contains(order.status),
      ),
      (
        'قيد التجهيز',
        const [
          'PROCESSING',
          'READY_FOR_SHIPMENT',
          'SHIPPED',
          'DELIVERED',
          'COMPLETED',
        ].contains(order.status),
      ),
      (
        'جاهز للشحن',
        const [
          'READY_FOR_SHIPMENT',
          'SHIPPED',
          'DELIVERED',
          'COMPLETED',
        ].contains(order.status),
      ),
      (
        'تم الشحن',
        const ['SHIPPED', 'DELIVERED', 'COMPLETED'].contains(order.status),
      ),
      (
        'تم التسليم',
        const ['DELIVERED', 'COMPLETED'].contains(order.status),
      ),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: DealOneTokens.pageBgOf(context),
        extendBody: true,
        bottomNavigationBar: const DealOneSectionBottomNav(
          sectionId: kHomeAppliancesDepartmentSlug,
          activeTabId: SectionNavigationRegistry.ordersTabId,
        ),
        appBar: AppBar(
          title: Text('تفاصيل الطلب #${order.orderNumber}'),
          elevation: 0,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // A. Order Summary & Payment
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            '#${order.orderNumber}',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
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
                      'طريقة الدفع: ${order.paymentMethod} • الحالة: ${order.paymentStatus}',
                      style: TextStyle(color: textSecondary, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'المجموع الفرعي: ${order.subtotalAmount} ${order.currency}',
                      style: TextStyle(color: textSecondary, fontSize: 13),
                    ),
                    Text(
                      'الشحن: ${order.shippingAmount} ${order.currency}',
                      style: TextStyle(color: textSecondary, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'الإجمالي: ${order.totalAmount} ${order.currency}',
                      style: const TextStyle(
                        color: Color(0xFFF59E0B),
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // B. Products
              Text(
                'المنتجات المطلوبة (${order.items.length})',
                style: TextStyle(
                  color: textPrimary,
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
                    color: surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: border),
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
                              style: TextStyle(
                                color: textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'الكمية: ${item.quantity} × ${item.unitPriceSnapshot} ${item.currency}',
                              style: TextStyle(
                                color: textSecondary,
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
              const SizedBox(height: 16),

              // F. Order Timeline
              Text(
                'مسار الطلب',
                style: TextStyle(
                  color: textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: border),
                ),
                child: Column(
                  children: steps.map((s) {
                    final (label, reached) = s;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            reached
                                ? Icons.check_circle_rounded
                                : Icons.radio_button_unchecked_rounded,
                            size: 18,
                            color: reached
                                ? const Color(0xFF22C55E)
                                : textSecondary,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            label,
                            style: TextStyle(
                              color: reached ? textPrimary : textSecondary,
                              fontWeight: reached
                                  ? FontWeight.w600
                                  : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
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
  final bool isSeller;
  final int? selectedTabIndex;
  final ValueChanged<int>? onSelectTab;

  const _StatsOverviewGrid({
    required this.stats,
    this.isSeller = false,
    this.selectedTabIndex,
    this.onSelectTab,
  });

  @override
  Widget build(BuildContext context) {
    final surface = DealOneTokens.cardSurfaceOf(context);
    final border = DealOneTokens.cardBorderOf(context);
    final textSecondary = DealOneTokens.textSecondaryOf(context);

    // Priority order for Seller RTL: جديد (orange, first on right) -> كل الطلبات -> قيد التجهيز -> قيد التوصيل -> مكتملة
    final items = isSeller
        ? [
            ('جديد', stats.inProgress, const Color(0xFFF59E0B), 1),
            ('كل الطلبات', stats.total, const Color(0xFF38BDF8), 0),
            ('قيد التجهيز', stats.inProgress, const Color(0xFF60A5FA), 3),
            ('قيد التوصيل', stats.inTransit, const Color(0xFFA78BFA), 5),
            ('مكتملة', stats.completed, const Color(0xFF22C55E), 6),
          ]
        : [
            ('إجمالي الطلبات', stats.total, const Color(0xFFF59E0B), 0),
            ('قيد المعالجة', stats.inProgress, const Color(0xFF38BDF8), 1),
            ('في الطريق', stats.inTransit, const Color(0xFFA78BFA), 5),
            ('مكتملة', stats.completed, const Color(0xFF22C55E), 7),
            ('ملغية / مرتجعة', stats.cancelledOrReturned, const Color(0xFFEF4444), 8),
          ];

    return SizedBox(
      height: 82,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final (label, count, color, targetTab) = items[i];
          final isSelected = selectedTabIndex == targetTab;
          return GestureDetector(
            onTap: onSelectTab != null ? () => onSelectTab!(targetTab) : null,
            child: Container(
              width: 118,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected ? color.withValues(alpha: 0.14) : surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected ? color : border,
                  width: isSelected ? 1.5 : 1,
                ),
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
                      fontSize: 19,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isSelected ? color : textSecondary,
                      fontSize: 11.5,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ],
              ),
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
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: tabs.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final selected = i == selectedIndex;
          return ChoiceChip(
            showCheckmark: false,
            label: Text(tabs[i].label),
            selected: selected,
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
  final VoidCallback? onSellerReject;

  const _OrderSummaryCard({
    required this.order,
    required this.isSeller,
    required this.onTapDetails,
    this.onSellerTransition,
    this.onSellerReject,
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
        return 'تأكيد الطلب';
      case 'PROCESSING':
        return 'بدء التجهيز';
      case 'READY_FOR_SHIPMENT':
        return 'تم التجهيز';
      case 'SHIPPED':
        return 'تسليم للشحن';
      case 'DELIVERED':
        return 'تأكيد التسليم';
      default:
        return next;
    }
  }

  @override
  Widget build(BuildContext context) {
    final badgeColor = _statusColor(order.status);
    final surface = DealOneTokens.cardSurfaceOf(context);
    final border = DealOneTokens.cardBorderOf(context);
    final textPrimary = DealOneTokens.textPrimaryOf(context);
    final textSecondary = DealOneTokens.textSecondaryOf(context);
    final firstItem = order.items.isNotEmpty ? order.items.first : null;
    final nextStatus = isSeller ? _nextSellerStatus(order.status) : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  '#${order.orderNumber}',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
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
              style: TextStyle(
                color: textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'الكمية: ${firstItem.quantity}${order.items.length > 1 ? ' • +${order.items.length - 1} منتجات' : ''}',
              style: TextStyle(color: textSecondary, fontSize: 12),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            'الدفع: ${order.paymentMethod} (${order.paymentStatus})',
            style: TextStyle(color: textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text(
                  '${order.totalAmount} ${order.currency}',
                  style: const TextStyle(
                    color: Color(0xFFF59E0B),
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    TextButton(
                      onPressed: onTapDetails,
                      child: const Text('عرض التفاصيل'),
                    ),
                    if (onSellerReject != null)
                      OutlinedButton(
                        onPressed: onSellerReject,
                        child: const Text('رفض'),
                      ),
                    if (nextStatus != null && onSellerTransition != null)
                      FilledButton(
                        onPressed: () => onSellerTransition!(nextStatus),
                        child: Text(_nextSellerActionLabel(nextStatus)),
                      ),
                  ],
                ),
              ],
            ),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.shopping_bag_outlined,
            size: 52,
            color: DealOneTokens.textSecondaryOf(context).withValues(alpha: 0.6),
          ),
          const SizedBox(height: 14),
          Text(
            'لسه مفيش طلبات',
            style: TextStyle(
              color: DealOneTokens.textPrimaryOf(context),
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'هتظهر هنا طلبات العملاء بمجرد إتمام عمليات الشراء.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: DealOneTokens.textSecondaryOf(context),
              fontSize: 13,
            ),
          ),
        ],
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
        color: DealOneTokens.cardSurfaceOf(context),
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
          FilledButton(
            onPressed: onRetry,
            child: const Text('إعادة المحاولة'),
          ),
        ],
      ),
    );
  }
}
