import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_card_widget.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_states_widgets.dart';

/// Paginated list widget rendering seller [ListingCardWidget] items + [ListingPaginationWidget].
class ListingListWidget extends StatelessWidget {
  final List<SellerListingItemEntity> items;
  final Set<String> busyListingIds;
  final bool isSelectionMode;
  final Set<String> selectedIds;
  final int totalCount;
  final int currentPage;
  final int totalPages;
  final bool hasMore;
  final bool isLoadingMore;
  final ValueChanged<SellerListingItemEntity> onTapListing;
  final ValueChanged<String> onToggleSelect;
  final ValueChanged<SellerListingItemEntity> onOpenActions;
  final ValueChanged<SellerListingItemEntity> onTapRejectionBanner;
  final VoidCallback onLoadMore;

  const ListingListWidget({
    super.key,
    required this.items,
    required this.busyListingIds,
    required this.isSelectionMode,
    required this.selectedIds,
    required this.totalCount,
    required this.currentPage,
    required this.totalPages,
    required this.hasMore,
    required this.isLoadingMore,
    required this.onTapListing,
    required this.onToggleSelect,
    required this.onOpenActions,
    required this.onTapRejectionBanner,
    required this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          if (index == items.length) {
            return ListingPaginationWidget(
              loadedCount: items.length,
              totalCount: totalCount,
              currentPage: currentPage,
              totalPages: totalPages,
              hasMore: hasMore,
              isLoadingMore: isLoadingMore,
              onLoadMore: onLoadMore,
            );
          }
          final ad = items[index];
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: ListingCardWidget(
              listing: ad,
              isBusy: busyListingIds.contains(ad.id),
              isSelectionMode: isSelectionMode,
              isSelected: selectedIds.contains(ad.id),
              onTap: () => onTapListing(ad),
              onToggleSelect: () => onToggleSelect(ad.id),
              onOpenActionsSheet: () => onOpenActions(ad),
              onTapRejectionBanner: () => onTapRejectionBanner(ad),
            ),
          );
        },
        childCount: items.length + 1,
      ),
    );
  }
}
