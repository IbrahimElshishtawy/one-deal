import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_tokens.dart';
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_department_switcher_bar.dart';
import 'package:market_space/shared/widgets/app_loading_indicator.dart';

class SellerCommerceDashboardTab extends ConsumerWidget {
  final VoidCallback onOpenOrders;
  final VoidCallback onOpenProducts;

  const SellerCommerceDashboardTab({
    super.key,
    required this.onOpenOrders,
    required this.onOpenProducts,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final asyncData = ref.watch(sellerCommerceDashboardProvider);

    return asyncData.when(
      loading: () => const Center(child: DealOneDotLoader(dotSize: 9)),
      error: (err, _) => DealOneErrorStateView(
        error: err,
        onRetry: () => ref.invalidate(sellerCommerceDashboardProvider),
      ),
      data: (data) => RefreshIndicator(
        onRefresh: () async => ref.invalidate(sellerCommerceDashboardProvider),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            12,
            16,
            DealOneBottomNavTokens.safeScrollBottomPadding(context),
          ),
          children: [
            const SellerDepartmentSwitcherBar(),
            // Sales Summary Row
            Row(
              children: [
                Expanded(
                  child: _KpiCard(
                    title: isArabic ? 'مبيعات اليوم' : "Today's Sales",
                    value: '${data.salesTodayEgp.toStringAsFixed(0)} EGP',
                    subtitle: data.salesChangePercent != null
                        ? (isArabic
                              ? '${data.ordersTodayCount} طلبات (${data.salesChangePercent! >= 0 ? '+' : ''}${data.salesChangePercent}% عن الأمس)'
                              : '${data.ordersTodayCount} orders (${data.salesChangePercent! >= 0 ? '+' : ''}${data.salesChangePercent}% vs yesterday)')
                        : (isArabic
                              ? '${data.ordersTodayCount} طلبات اليوم'
                              : '${data.ordersTodayCount} orders today'),
                    accent: const Color(0xFF10B981),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _KpiCard(
                    title: isArabic ? 'إجمالي المبيعات' : 'Total Sales',
                    value: '${data.totalSalesEgp.toStringAsFixed(0)} EGP',
                    subtitle: isArabic
                        ? '${data.totalOrdersCount} إجمالي الطلبات'
                        : '${data.totalOrdersCount} total orders',
                    accent: const Color(0xFF3B82F6),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Orders Action Row
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: onOpenOrders,
                    borderRadius: BorderRadius.circular(14),
                    child: _KpiCard(
                      title: isArabic ? 'طلبات جديدة' : 'New Orders',
                      value: '${data.newOrdersCount}',
                      subtitle: isArabic ? 'تحتاج تجهيز' : 'Needs prep',
                      accent: const Color(0xFFF59E0B),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: onOpenOrders,
                    borderRadius: BorderRadius.circular(14),
                    child: _KpiCard(
                      title: isArabic ? 'قيد التنفيذ' : 'In Progress',
                      value: '${data.inProgressOrdersCount}',
                      subtitle: isArabic
                          ? 'مرتجعات: ${data.returnRequestsCount}'
                          : 'Returns: ${data.returnRequestsCount}',
                      accent: const Color(0xFF8B5CF6),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Inventory & Products Status Grid
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: DealOneTokens.cardSurfaceOf(context),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Theme.of(context).dividerColor,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        isArabic ? 'حالة المنتجات والمخزون' : 'Products & Inventory',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: DealOneTokens.textPrimaryOf(context),
                        ),
                      ),
                      TextButton(
                        onPressed: onOpenProducts,
                        child: Text(isArabic ? 'إدارة المنتجات' : 'Manage'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _StatusChip(
                        label: isArabic ? 'نشط' : 'Active',
                        count: data.activeProducts,
                        color: const Color(0xFF10B981),
                      ),
                      _StatusChip(
                        label: isArabic ? 'مخزون منخفض' : 'Low Stock',
                        count: data.lowStockProducts,
                        color: const Color(0xFFF59E0B),
                      ),
                      _StatusChip(
                        label: isArabic ? 'نفد المخزون' : 'Out of Stock',
                        count: data.outOfStockProducts,
                        color: const Color(0xFFEF4444),
                      ),
                      _StatusChip(
                        label: isArabic ? 'قيد المراجعة' : 'Pending',
                        count: data.pendingReviewProducts,
                        color: const Color(0xFF3B82F6),
                      ),
                      _StatusChip(
                        label: isArabic ? 'مسودة' : 'Draft',
                        count: data.draftProducts,
                        color: Colors.grey,
                      ),
                      _StatusChip(
                        label: isArabic ? 'مرفوض' : 'Rejected',
                        count: data.rejectedProducts,
                        color: const Color(0xFFDC2626),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (data.recentAlerts.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                isArabic ? 'التنبيهات الأخيرة' : 'Recent Alerts',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: DealOneTokens.textPrimaryOf(context),
                ),
              ),
              const SizedBox(height: 8),
              ...data.recentAlerts.map((alert) {
                final isError = alert['severity'] == 'error';
                final title = isArabic
                    ? (alert['titleAr'] ?? '').toString()
                    : (alert['titleEn'] ?? '').toString();
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: (isError
                            ? const Color(0xFFEF4444)
                            : const Color(0xFFF59E0B))
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isError
                            ? Icons.error_outline_rounded
                            : Icons.warning_amber_rounded,
                        size: 18,
                        color: isError
                            ? const Color(0xFFEF4444)
                            : const Color(0xFFF59E0B),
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

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color accent;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DealOneTokens.cardSurfaceOf(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: DealOneTokens.textSecondaryOf(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: DealOneTokens.textPrimaryOf(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _StatusChip({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$label: $count',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
