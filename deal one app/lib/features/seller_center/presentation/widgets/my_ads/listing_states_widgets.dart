import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';

/// Helpful empty state widget when a seller has no listings or no matches for active filters.
class ListingEmptyStateWidget extends StatelessWidget {
  final bool hasActiveFilters;
  final VoidCallback onCreateNew;
  final VoidCallback onResetFilters;

  const ListingEmptyStateWidget({
    super.key,
    required this.hasActiveFilters,
    required this.onCreateNew,
    required this.onResetFilters,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: DealOneTokens.navy.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                hasActiveFilters
                    ? Icons.filter_alt_off_outlined
                    : Icons.inventory_2_outlined,
                size: 40,
                color: DealOneTokens.navy,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              hasActiveFilters
                  ? (isArabic
                      ? 'لا توجد منشورات مطابقة للفلاتر الحالية'
                      : 'No listings match your current filters')
                  : (isArabic
                      ? 'لم تقم بإضافة أي منشورات بعد'
                      : 'You have not created any listings yet'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: DealOneTokens.textPrimaryOf(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hasActiveFilters
                  ? (isArabic
                      ? 'جرّب تغيير البحث أو إعادة ضبط الفلاتر لعرض جميع منشوراتك.'
                      : 'Try adjusting your search or resetting filters to view all listings.')
                  : (isArabic
                      ? 'ابدأ بنشر أول إعلان لك للوصول إلى آلاف المشترين على ديل وان.'
                      : 'Publish your first listing to reach thousands of buyers on Deal One.'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
            const SizedBox(height: 18),
            if (hasActiveFilters)
              OutlinedButton.icon(
                onPressed: onResetFilters,
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: Text(isArabic ? 'إعادة ضبط الفلاتر' : 'Reset Filters'),
              )
            else
              FilledButton.icon(
                onPressed: onCreateNew,
                style: FilledButton.styleFrom(
                  backgroundColor: DealOneTokens.amber,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(isArabic ? 'إضافة أول منشور' : 'Create First Listing'),
              ),
          ],
        ),
      ),
    );
  }
}

/// Skeleton loading placeholder list shown during initial load.
class ListingLoadingWidget extends StatelessWidget {
  final int itemCount;

  const ListingLoadingWidget({super.key, this.itemCount = 4});

  @override
  Widget build(BuildContext context) {
    final base = DealOneTokens.cardBorderOf(context).withValues(alpha: 0.45);
    final surface = DealOneTokens.cardSurfaceOf(context);

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: itemCount,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, _) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: DealOneTokens.cardBorderOf(context)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: base,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 14,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: base,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 11,
                    width: 140,
                    decoration: BoxDecoration(
                      color: base,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        height: 18,
                        width: 80,
                        decoration: BoxDecoration(
                          color: base,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        height: 18,
                        width: 64,
                        decoration: BoxDecoration(
                          color: base,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Clear error state widget with retry action.
class ListingErrorWidget extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ListingErrorWidget({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              size: 42,
              color: DealOneTokens.dangerRed,
            ),
            const SizedBox(height: 12),
            Text(
              isArabic ? 'تعذر تحميل المنشورات' : 'Could not load listings',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: DealOneTokens.textPrimaryOf(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: DealOneTokens.textSecondaryOf(context),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: DealOneTokens.navy,
                foregroundColor: Colors.white,
              ),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: Text(isArabic ? 'إعادة المحاولة' : 'Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Server-side pagination footer showing progress and manual "Load more" trigger.
class ListingPaginationWidget extends StatelessWidget {
  final int loadedCount;
  final int totalCount;
  final int currentPage;
  final int totalPages;
  final bool hasMore;
  final bool isLoadingMore;
  final VoidCallback onLoadMore;

  const ListingPaginationWidget({
    super.key,
    required this.loadedCount,
    required this.totalCount,
    required this.currentPage,
    required this.totalPages,
    required this.hasMore,
    required this.isLoadingMore,
    required this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        children: [
          Text(
            isArabic
                ? 'عرض $loadedCount من $totalCount منشور (صفحة $currentPage من $totalPages)'
                : 'Showing $loadedCount of $totalCount listings (Page $currentPage of $totalPages)',
            style: TextStyle(
              fontSize: 12,
              color: DealOneTokens.textSecondaryOf(context),
            ),
          ),
          if (hasMore) ...[
            const SizedBox(height: 10),
            isLoadingMore
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  )
                : OutlinedButton.icon(
                    onPressed: onLoadMore,
                    icon: const Icon(Icons.expand_more_rounded, size: 18),
                    label: Text(isArabic ? 'تحميل المزيد' : 'Load More'),
                  ),
          ],
        ],
      ),
    );
  }
}
