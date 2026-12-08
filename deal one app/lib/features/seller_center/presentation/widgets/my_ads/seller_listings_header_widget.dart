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
                        color: DealOneTokens.navy.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$totalCount',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: DealOneTokens.navy,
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
          IconButton(
            tooltip: isArabic ? 'تحديث' : 'Refresh',
            onPressed: isRefreshing ? null : onRefresh,
            icon: isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded, size: 21),
          ),
          IconButton(
            tooltip: isSelectionMode
                ? (isArabic ? 'إنهاء التحديد' : 'Done selecting')
                : (isArabic ? 'تحديد متعدد' : 'Bulk select'),
            onPressed: onToggleSelection,
            icon: Icon(
              isSelectionMode
                  ? Icons.close_rounded
                  : Icons.checklist_rtl_rounded,
              size: 21,
              color: isSelectionMode ? DealOneTokens.dangerRed : null,
            ),
          ),
          const SizedBox(width: 4),
          FilledButton.icon(
            onPressed: onCreateNew,
            style: FilledButton.styleFrom(
              backgroundColor: DealOneTokens.amber,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(
              isArabic ? 'إعلان جديد' : 'New Listing',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
