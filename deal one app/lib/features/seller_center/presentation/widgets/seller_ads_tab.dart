import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_tokens.dart';
import 'package:market_space/core/errors/error_presenter.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/presentation/controllers/seller_listing_action_handler.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_action_bottom_sheet_widget.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_category_filter_widget.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_list_widget.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_search_widget.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_sort_widget.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_states_widgets.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_statistics_widget.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/listing_status_filter_widget.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/my_ads_bulk_bar.dart';
import 'package:market_space/features/seller_center/presentation/widgets/my_ads/seller_listings_header_widget.dart';

/// Complete Seller Listings Management Center ("المنشورات – My Listings").
///
/// Composed exclusively of independent, reusable UI widgets backed by
/// [myAdsControllerProvider] and real backend endpoints.
/// Uses [AutomaticKeepAliveClientMixin] so tab switches and detail navigation
/// preserve scroll offset, search text, and active filters.
class SellerAdsTab extends ConsumerStatefulWidget {
  final MyAdsStatusFilter? initialFilter;

  const SellerAdsTab({super.key, this.initialFilter});

  @override
  ConsumerState<SellerAdsTab> createState() => _SellerAdsTabState();
}

class _SellerAdsTabState extends ConsumerState<SellerAdsTab>
    with AutomaticKeepAliveClientMixin {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    final currentQuery = ref.read(myAdsControllerProvider).searchQuery;
    if (currentQuery.isNotEmpty) {
      _searchController.text = currentQuery;
    }
    if (widget.initialFilter != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(myAdsControllerProvider.notifier)
            .setFilter(widget.initialFilter!);
      });
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 260) {
      ref.read(myAdsControllerProvider.notifier).loadMore();
    }
  }

  Future<void> _openCreateAd({SellerListingItemEntity? copyFrom}) async {
    final slug = (copyFrom != null && copyFrom.categorySlug.isNotEmpty)
        ? copyFrom.categorySlug
        : 'real-estate';
    final kind = copyFrom?.listingKind ?? 'sale';
    final route = RouteNames.createListingFor(slug, listingKind: kind);

    final extra = copyFrom == null
        ? null
        : <String, dynamic>{
            'copyDraft': <String, dynamic>{
              'title': copyFrom.title,
              'description': copyFrom.description ?? '',
              'price': copyFrom.price,
              'listingKind': copyFrom.listingKind,
            },
          };

    await context.push(route, extra: extra);
    if (mounted) {
      await ref.read(myAdsControllerProvider.notifier).refreshAll();
    }
  }

  Future<void> _openActionsSheet(SellerListingItemEntity ad) async {
    final picked = await ListingActionBottomSheetWidget.show(
      context,
      listing: ad,
    );
    if (picked == null || !mounted) return;
    final handler = SellerListingActionHandler(context: context, ref: ref);
    await handler.handle(ad, picked);
  }

  Future<void> _openListingDetail(SellerListingItemEntity ad) async {
    final handler = SellerListingActionHandler(context: context, ref: ref);
    await handler.handle(ad, MyAdAction.viewDetails);
  }

  Future<void> _openRejectionBanner(SellerListingItemEntity ad) async {
    final handler = SellerListingActionHandler(context: context, ref: ref);
    await handler.handle(ad, MyAdAction.viewRejection);
  }

  Future<bool> _confirmBulk({
    required String title,
    required String message,
    required String confirmLabel,
    bool isDanger = false,
  }) async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor:
                  isDanger ? DealOneTokens.dangerRed : DealOneTokens.navy,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? DealOneTokens.dangerRed : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleBulkArchive() async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final state = ref.read(myAdsControllerProvider);
    final count = state.selectedArchivableCount;
    if (count == 0) return;

    final ok = await _confirmBulk(
      title: isArabic ? 'أرشفة المنشورات المحددة' : 'Archive Selected Listings',
      message: isArabic
          ? 'سيتم أرشفة $count منشور وإخفاؤها عن المشترين. هل تريد المتابعة؟'
          : '$count listings will be archived and hidden from buyers. Continue?',
      confirmLabel: isArabic ? 'أرشفة ($count)' : 'Archive ($count)',
    );
    if (!ok || !mounted) return;

    final res = await ref
        .read(myAdsControllerProvider.notifier)
        .bulkArchiveSelected();
    if (!mounted) return;
    _showSnack(
      isArabic
          ? 'تمت أرشفة ${res.succeeded} منشور${res.failed > 0 ? ' (فشل ${res.failed})' : ''}'
          : 'Archived ${res.succeeded} listings${res.failed > 0 ? ' (${res.failed} failed)' : ''}',
      isError: res.succeeded == 0 && res.failed > 0,
    );
  }

  Future<void> _handleBulkDeleteDrafts() async {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final state = ref.read(myAdsControllerProvider);
    final count = state.selectedDraftCount;
    if (count == 0) return;

    final ok = await _confirmBulk(
      title: isArabic ? 'حذف المسودات المحددة' : 'Delete Selected Drafts',
      message: isArabic
          ? 'سيتم حذف $count مسودة نهائياً. هل تريد المتابعة؟'
          : '$count drafts will be deleted. Continue?',
      confirmLabel: isArabic ? 'حذف ($count)' : 'Delete ($count)',
      isDanger: true,
    );
    if (!ok || !mounted) return;

    final res = await ref
        .read(myAdsControllerProvider.notifier)
        .bulkDeleteSelectedDrafts();
    if (!mounted) return;
    _showSnack(
      isArabic
          ? 'تم حذف ${res.succeeded} مسودة${res.failed > 0 ? ' (فشل ${res.failed})' : ''}'
          : 'Deleted ${res.succeeded} drafts${res.failed > 0 ? ' (${res.failed} failed)' : ''}',
      isError: res.succeeded == 0 && res.failed > 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final state = ref.watch(myAdsControllerProvider);
    final controller = ref.read(myAdsControllerProvider.notifier);
    final visibleItems = state.visibleItems;
    final hasAnyActiveFilters = state.filter != MyAdsStatusFilter.all ||
        state.searchQuery.trim().isNotEmpty ||
        state.hasActiveAdvancedFilters;

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            color: DealOneTokens.navy,
            onRefresh: controller.refreshAll,
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: SellerListingsHeaderWidget(
                    totalCount: state.counts.isLoaded
                        ? state.counts.all
                        : state.total,
                    isSelectionMode: state.isSelectionMode,
                    isRefreshing: state.isRefreshing,
                    onCreateNew: () => _openCreateAd(),
                    onRefresh: controller.refreshAll,
                    onToggleSelection: controller.toggleSelectionMode,
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ListingSearchWidget(
                          controller: _searchController,
                          query: state.searchQuery,
                          onChanged: controller.setSearchQuery,
                          onClear: () {
                            _searchController.clear();
                            controller.setSearchQuery('');
                          },
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            ListingStatisticsWidget(
                              counts: state.counts,
                              activeFilter: state.filter,
                              isLoading: state.isLoadingCounts,
                              onSelectFilter: controller.setFilter,
                            ),
                            ListingCategoryFilterWidget(
                              selectedCategorySlug: state.categorySlug,
                              selectedCategoryLabel: state.categoryLabel,
                              minPrice: state.minPrice,
                              maxPrice: state.maxPrice,
                              createdFrom: state.createdFrom,
                              createdTo: state.createdTo,
                              expiresBefore: state.expiresBefore,
                              activeCount: state.activeAdvancedFilterCount,
                              onApply: (values) {
                                controller.setAdvancedFilters(
                                  categorySlug: values.categorySlug,
                                  categoryLabel: values.categoryLabel,
                                  minPrice: values.minPrice,
                                  maxPrice: values.maxPrice,
                                  createdFrom: values.createdFrom,
                                  createdTo: values.createdTo,
                                  expiresBefore: values.expiresBefore,
                                );
                              },
                              onReset: () {
                                controller.setAdvancedFilters();
                              },
                            ),
                            ListingSortWidget(
                              activeSort: state.sort,
                              onChanged: controller.setSort,
                            ),
                            InkWell(
                              key: const Key('seller_ads_select_items_button'),
                              onTap: controller.toggleSelectionMode,
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: state.isSelectionMode
                                      ? const Color(0xFFF59E0B)
                                          .withValues(alpha: 0.16)
                                      : DealOneTokens.cardSurfaceOf(context),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: state.isSelectionMode
                                        ? const Color(0xFFF59E0B)
                                        : DealOneTokens.cardBorderOf(context),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      state.isSelectionMode
                                          ? Icons.close_rounded
                                          : Icons.checklist_rtl_rounded,
                                      size: 16,
                                      color: state.isSelectionMode
                                          ? const Color(0xFFF59E0B)
                                          : DealOneTokens.textPrimaryOf(
                                              context,
                                            ),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      state.isSelectionMode
                                          ? (isArabic
                                              ? 'إلغاء التحديد'
                                              : 'Cancel')
                                          : (isArabic
                                              ? 'تحديد العناصر'
                                              : 'Select Items'),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: state.isSelectionMode
                                            ? const Color(0xFFF59E0B)
                                            : DealOneTokens.textPrimaryOf(
                                                context,
                                              ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (hasAnyActiveFilters)
                              TextButton(
                                onPressed: () {
                                  _searchController.clear();
                                  controller.resetAllFilters();
                                },
                                child: Text(
                                  isArabic ? 'مسح الكل' : 'Clear all',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: ListingStatusFilterWidget(
                    activeFilter: state.filter,
                    counts: state.counts,
                    onChanged: controller.setFilter,
                  ),
                ),
                const SliverToBoxAdapter(
                  child: SizedBox(height: AppSpacing.sm),
                ),
                if (state.isLoadingInitial)
                  const SliverToBoxAdapter(child: ListingLoadingWidget())
                else if (state.error != null && visibleItems.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: ListingErrorWidget(
                      message: ErrorPresenter.present(
                        state.error!,
                        isArabic: isArabic,
                      ).message,
                      onRetry: controller.refreshAll,
                    ),
                  )
                else if (visibleItems.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: ListingEmptyStateWidget(
                      hasActiveFilters: hasAnyActiveFilters,
                      onCreateNew: () => _openCreateAd(),
                      onResetFilters: () {
                        _searchController.clear();
                        controller.resetAllFilters();
                      },
                    ),
                  )
                else
                  ListingListWidget(
                    items: visibleItems,
                    busyListingIds: state.busyListingIds,
                    isSelectionMode: state.isSelectionMode,
                    selectedIds: state.selectedIds,
                    totalCount: state.total,
                    currentPage: state.page,
                    totalPages: state.totalPages,
                    hasMore: state.hasMore,
                    isLoadingMore: state.isLoadingMore,
                    onTapListing: _openListingDetail,
                    onToggleSelect: controller.toggleSelected,
                    onOpenActions: _openActionsSheet,
                    onTapRejectionBanner: _openRejectionBanner,
                    onLoadMore: controller.loadMore,
                  ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: DealOneBottomNavTokens.safeScrollBottomPadding(
                      context,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (state.isSelectionMode)
          MyAdsBulkBar(
            selectedCount: state.selectedIds.length,
            archivableCount: state.selectedArchivableCount,
            draftCount: state.selectedDraftCount,
            isRunning: state.isBulkActionRunning,
            onArchiveSelected: _handleBulkArchive,
            onDeleteDrafts: _handleBulkDeleteDrafts,
            onCancel: controller.clearSelection,
          ),
      ],
    );
  }
}
