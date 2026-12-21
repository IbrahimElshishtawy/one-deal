import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';

/// Page header for the Seller Center "My Listings" management dashboard.
/// Pure presentation widget: delegates all actions via callbacks.
class SellerListingsHeaderWidget extends StatelessWidget {
  final int totalCount;
  final bool isSelectionMode;
  final bool isRefreshing;
  final VoidCallback onCreateNew;
  final VoidCallback onRefresh;
  final VoidCallback onToggleSelection;

  const SellerListingsHeaderWidget({
    super.key,
    required this.totalCount,
    required this.isSelectionMode,
    required this.isRefreshing,
    required this.onCreateNew,
    required this.onRefresh,
    required this.onToggleSelection,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        isArabic ? 'إدارة المنشورات' : 'My Listings',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: DealOneTokens.textPrimaryOf(context),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$totalCount',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFF59E0B),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  isArabic
                      ? 'تابع حالة منشوراتك وعدّلها وأدر المبيعات بسهولة'
                      : 'Manage, filter, edit, and track all your listings',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            key: const Key('seller_ads_select_items_button'),
            onTap: onToggleSelection,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: isSelectionMode
                    ? const Color(0xFFF59E0B).withValues(alpha: 0.16)
                    : DealOneTokens.cardSurfaceOf(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelectionMode
                      ? const Color(0xFFF59E0B)
                      : DealOneTokens.cardBorderOf(context),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isSelectionMode
                        ? Icons.close_rounded
                        : Icons.checklist_rtl_rounded,
                    size: 16,
                    color: isSelectionMode
                        ? const Color(0xFFF59E0B)
                        : DealOneTokens.textPrimaryOf(context),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    isSelectionMode
                        ? (isArabic ? 'إلغاء التحديد' : 'Cancel')
                        : (isArabic ? 'تحديد العناصر' : 'Select Items'),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isSelectionMode
                          ? const Color(0xFFF59E0B)
                          : DealOneTokens.textPrimaryOf(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
