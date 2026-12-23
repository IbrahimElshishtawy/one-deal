import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_tokens.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';
import 'package:market_space/features/appliances_decor/presentation/screens/appliances_orders_screen.dart';
import 'package:market_space/features/appliances_decor/seller_studio/presentation/widgets/studio_components.dart';
import 'package:market_space/features/orders/application/providers/orders_providers.dart';
import 'package:market_space/features/orders/domain/entities/order_entity.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_department_switcher_bar.dart';
import 'package:market_space/features/seller_settings/application/providers/seller_settings_providers.dart';

/// Screen 1 — Seller Overview for Appliances & Decor Seller Studio (Core v1).
class AppliancesStudioOverviewTab extends ConsumerWidget {
  final VoidCallback onOpenProducts;
  final VoidCallback onOpenOrders;
  final VoidCallback onOpenStore;
  final VoidCallback onOpenNotifications;

  const AppliancesStudioOverviewTab({
    super.key,
    required this.onOpenProducts,
    required this.onOpenOrders,
    required this.onOpenStore,
    required this.onOpenNotifications,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final dashboardAsync = ref.watch(sellerCommerceDashboardProvider);
    final profileAsync = ref.watch(businessProfileProvider);
    final recentOrdersAsync = ref.watch(
      departmentSellerOrdersProvider(const (
        departmentSlug: kHomeAppliancesDepartmentSlug,
        status: null,
      )),
    );

    return dashboardAsync.when(
      loading: () => const StudioLoadingState(),
      error: (err, _) => StudioErrorState(
        error: err,
        onRetry: () => ref.invalidate(sellerCommerceDashboardProvider),
      ),
      data: (data) => RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(sellerCommerceDashboardProvider);
          ref.invalidate(businessProfileProvider);
          ref.invalidate(
            departmentSellerOrdersProvider(const (
              departmentSlug: kHomeAppliancesDepartmentSlug,
              status: null,
            )),
          );
        },
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            DealOneBottomNavTokens.safeScrollBottomPadding(context) + 16,
          ),
          children: [
            const SellerDepartmentSwitcherBar(),
            _StudioStoreHeader(
              profile: profileAsync.valueOrNull,
              unreadCount: data.unreadMessagesCount,
              onOpenNotifications: onOpenNotifications,
              onOpenStore: onOpenStore,
            ),
            const SizedBox(height: 16),

            // Quick Actions
            Row(
              children: [
                Expanded(
                  child: StudioQuickAction(
                    label: isArabic ? 'إضافة منتج' : 'Add Product',
                    icon: Icons.add_box_outlined,
                    color: DealOneTokens.primaryAccentOf(context),
                    onTap: () => context.push(
                      '${RouteNames.createListing}?categorySlug=$kHomeAppliancesDepartmentSlug',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StudioQuickAction(
                    label: isArabic ? 'منتجاتي' : 'Products',
                    icon: Icons.inventory_2_outlined,
                    color: DealOneTokens.successGreen,
                    onTap: onOpenProducts,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StudioQuickAction(
                    label: isArabic ? 'الطلبات' : 'Orders',
                    icon: Icons.local_shipping_outlined,
                    color: DealOneTokens.amberWarm,
                    onTap: onOpenOrders,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StudioQuickAction(
                    label: isArabic ? 'متجري' : 'My Store',
                    icon: Icons.storefront_outlined,
                    color: const Color(0xFF8B5CF6),
                    onTap: onOpenStore,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Business Summary (Strictly truthful metrics)
            StudioSectionHeader(
              title: isArabic ? 'ملخص النشاط' : 'Business Summary',
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: StudioMetricTile(
                    label: isArabic ? 'المبيعات المكتملة' : 'Completed Sales',
                    value:
                        '${data.completedSalesEgp.toStringAsFixed(0)} ${isArabic ? 'ج.م' : 'EGP'}',
                    subtitle: isArabic
                        ? '${data.completedOrdersCount} طلب مكتمل / مسلّم'
                        : '${data.completedOrdersCount} completed orders',
                    icon: Icons.payments_outlined,
                    accent: DealOneTokens.successGreen,
                    onTap: onOpenOrders,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StudioMetricTile(
                    label: isArabic ? 'طلبات جديدة' : 'New Orders',
                    value: '${data.newOrdersCount}',
                    subtitle: isArabic
                        ? '${data.pendingConfirmationCount} بانتظار التأكيد'
                        : '${data.pendingConfirmationCount} awaiting confirm',
                    icon: Icons.fiber_new_outlined,
                    accent: DealOneTokens.amberWarm,
                    onTap: onOpenOrders,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: StudioMetricTile(
                    label: isArabic ? 'قيد التنفيذ' : 'In Progress',
                    value: '${data.inProgressOrdersCount}',
                    subtitle: isArabic
                        ? 'مرتجعات: ${data.returnRequestsCount}'
                        : 'Returns: ${data.returnRequestsCount}',
                    icon: Icons.sync_rounded,
                    accent: const Color(0xFF3B82F6),
                    onTap: onOpenOrders,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StudioMetricTile(
                    label: isArabic ? 'المنتجات النشطة' : 'Active Products',
                    value: '${data.activeProducts}',
                    subtitle: isArabic
                        ? 'منخفض المخزون: ${data.lowStockProducts}'
                        : 'Low stock: ${data.lowStockProducts}',
                    icon: Icons.inventory_2_outlined,
                    accent: data.lowStockProducts > 0 || data.outOfStockProducts > 0
                        ? DealOneTokens.dangerRed
                        : DealOneTokens.successGreen,
                    onTap: onOpenProducts,
                  ),
                ),
              ],
            ),

            // Operational Alerts (Real backend alerts only)
            if (data.recentAlerts.isNotEmpty) ...[
              const SizedBox(height: 24),
              StudioSectionHeader(
                title: isArabic ? 'تنبيهات تشغيلية' : 'Operational Alerts',
              ),
              const SizedBox(height: 10),
              ...data.recentAlerts.take(5).map((alert) {
                final isError = alert['severity'] == 'error';
                final title = isArabic
                    ? (alert['titleAr'] ?? '').toString()
                    : (alert['titleEn'] ?? '').toString();
                final type = (alert['type'] ?? '').toString();
                final color = isError
                    ? DealOneTokens.dangerRed
                    : DealOneTokens.amberWarm;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: type == 'new_orders' ? onOpenOrders : onOpenProducts,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: color.withValues(alpha: 0.25)),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isError
                                ? Icons.error_outline_rounded
                                : Icons.warning_amber_rounded,
                            size: 18,
                            color: color,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: DealOneTokens.textPrimaryOf(context),
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: DealOneTokens.textSecondaryOf(context),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],

            // Recent Orders
            const SizedBox(height: 24),
            StudioSectionHeader(
              title: isArabic ? 'آخر الطلبات' : 'Recent Orders',
              actionLabel: isArabic ? 'عرض الكل' : 'View All',
              onAction: onOpenOrders,
            ),
            const SizedBox(height: 10),
            recentOrdersAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: StudioLoadingState(),
              ),
              error: (_, _) => const SizedBox.shrink(),
              data: (orders) {
                if (orders.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: DealOneTokens.cardSurfaceOf(context),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: DealOneTokens.cardBorderOf(context),
                      ),
                    ),
                    child: Text(
                      isArabic
                          ? 'لا توجد طلبات حالياً في قسم الأجهزة والديكور.'
                          : 'No orders yet in Appliances & Decor.',
                      style: TextStyle(
                        fontSize: 13,
                        color: DealOneTokens.textSecondaryOf(context),
                      ),
                    ),
                  );
                }
                return Column(
                  children: orders
                      .take(4)
                      .map((o) => _RecentOrderRow(order: o))
                      .toList(),
                );
              },
            ),

            // Product Performance Preview (Real topProducts only)
            if (data.topProducts.isNotEmpty) ...[
              const SizedBox(height: 24),
              StudioSectionHeader(
                title: isArabic ? 'أبرز المنتجات أداءً' : 'Top Performing Products',
                actionLabel: isArabic ? 'إدارة المنتجات' : 'Manage',
                onAction: onOpenProducts,
              ),
              const SizedBox(height: 10),
              ...data.topProducts.take(4).map((p) {
                final title = (p['title'] ?? '').toString();
                final price = (p['price'] as num?)?.toDouble() ?? 0;
                final currency = (p['currency'] ?? 'EGP').toString();
                final views = (p['viewsCount'] as num?)?.toInt() ?? 0;
                final qty = (p['availableQuantity'] as num?)?.toInt() ?? 0;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: DealOneTokens.cardSurfaceOf(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: DealOneTokens.cardBorderOf(context),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: DealOneTokens.textPrimaryOf(context),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  '${price.toStringAsFixed(0)} $currency',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: DealOneTokens.primaryAccentOf(context),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Icon(
                                  Icons.visibility_outlined,
                                  size: 14,
                                  color: DealOneTokens.textSecondaryOf(context),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$views',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: DealOneTokens.textSecondaryOf(context),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      StudioStockIndicator(quantity: qty),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }
}

class _StudioStoreHeader extends StatelessWidget {
  final dynamic profile;
  final int unreadCount;
  final VoidCallback onOpenNotifications;
  final VoidCallback onOpenStore;

  const _StudioStoreHeader({
    required this.profile,
    required this.unreadCount,
    required this.onOpenNotifications,
    required this.onOpenStore,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final storeName = (profile?.businessName as String?)?.trim().isNotEmpty == true
        ? profile.businessName as String
        : (isArabic ? 'متجر الأجهزة والديكور' : 'Appliances & Decor Store');
    final logoUrl = (profile?.logoUrl as String?)?.trim();
    final isVerified =
        (profile?.verificationStatus as String?)?.toUpperCase() == 'APPROVED';

    return InkWell(
      onTap: onOpenStore,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: DealOneTokens.cardSurfaceOf(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: DealOneTokens.cardBorderOf(context)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: DealOneTokens.softTileBgOf(context),
              backgroundImage:
                  (logoUrl != null && logoUrl.isNotEmpty) ? NetworkImage(logoUrl) : null,
              child: (logoUrl == null || logoUrl.isEmpty)
                  ? Icon(
                      Icons.storefront_rounded,
                      color: DealOneTokens.primaryAccentOf(context),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isArabic ? 'أهلاً بك في استوديو البائع' : 'Welcome to Seller Studio',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: DealOneTokens.textSecondaryOf(context),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          storeName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: DealOneTokens.textPrimaryOf(context),
                          ),
                        ),
                      ),
                      if (isVerified) ...[
                        const SizedBox(width: 6),
                        const Icon(
                          Icons.verified_rounded,
                          size: 16,
                          color: DealOneTokens.successGreen,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onOpenNotifications,
              tooltip: isArabic ? 'الإشعارات' : 'Notifications',
              icon: Badge(
                isLabelVisible: unreadCount > 0,
                label: Text('$unreadCount'),
                child: Icon(
                  Icons.notifications_outlined,
                  color: DealOneTokens.textPrimaryOf(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentOrderRow extends StatelessWidget {
  final OrderEntity order;

  const _RecentOrderRow({required this.order});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final itemsCount = order.items.fold<int>(0, (s, i) => s + i.quantity);
    final shortId = order.orderNumber.isNotEmpty
        ? order.orderNumber
        : '#${order.id.substring(0, order.id.length >= 6 ? 6 : order.id.length)}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AppliancesOrderDetailScreen(
              order: order,
              isSeller: true,
            ),
          ),
        ),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: DealOneTokens.cardSurfaceOf(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: DealOneTokens.cardBorderOf(context)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          shortId,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: DealOneTokens.textPrimaryOf(context),
                          ),
                        ),
                        const SizedBox(width: 8),
                        StudioStatusBadge(
                          label: _orderStatusLabel(order.status, isArabic),
                          color: _orderStatusColor(order.status),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isArabic
                          ? '$itemsCount منتج • ${order.totalAmount} ${order.currency}'
                          : '$itemsCount items • ${order.totalAmount} ${order.currency}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: DealOneTokens.textSecondaryOf(context),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _orderStatusLabel(String status, bool isArabic) {
    switch (status) {
      case 'PENDING_SELLER':
        return isArabic ? 'جديد' : 'New';
      case 'CONFIRMED':
        return isArabic ? 'تم التأكيد' : 'Confirmed';
      case 'PROCESSING':
        return isArabic ? 'قيد التجهيز' : 'Processing';
      case 'READY_FOR_SHIPMENT':
        return isArabic ? 'جاهز للشحن' : 'Ready';
      case 'SHIPPED':
        return isArabic ? 'تم الشحن' : 'Shipped';
      case 'DELIVERED':
        return isArabic ? 'تم التسليم' : 'Delivered';
      case 'COMPLETED':
        return isArabic ? 'مكتمل' : 'Completed';
      case 'CANCELLED':
        return isArabic ? 'ملغي' : 'Cancelled';
      case 'DISPUTED':
        return isArabic ? 'مرتجع' : 'Disputed';
      default:
        return status;
    }
  }

  Color _orderStatusColor(String status) {
    switch (status) {
      case 'COMPLETED':
      case 'DELIVERED':
        return DealOneTokens.successGreen;
      case 'CANCELLED':
      case 'REJECTED':
      case 'DISPUTED':
        return DealOneTokens.dangerRed;
      default:
        return DealOneTokens.amberWarm;
    }
  }
}
