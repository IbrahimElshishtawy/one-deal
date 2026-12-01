import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/seller_center/application/providers/seller_center_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/domain/repositories/seller_center_repository.dart';

class MyAdsState {
  final List<SellerListingItemEntity> items;
  final MyAdsStatusCounts counts;
  final MyAdsStatusFilter filter;
  final MyAdsSortOption sort;
  final String searchQuery;
  final int page;
  final int total;
  final int totalPages;
  final bool isLoadingInitial;
  final bool isLoadingMore;
  final bool isRefreshing;
  final bool isLoadingCounts;
  final Object? error;
  final Set<String> busyListingIds;
  final bool isSelectionMode;
  final Set<String> selectedIds;
  final bool isBulkActionRunning;

  const MyAdsState({
    this.items = const [],
    this.counts = const MyAdsStatusCounts(),
    this.filter = MyAdsStatusFilter.all,
    this.sort = MyAdsSortOption.newest,
    this.searchQuery = '',
    this.page = 1,
    this.total = 0,
    this.totalPages = 1,
    this.isLoadingInitial = true,
    this.isLoadingMore = false,
    this.isRefreshing = false,
    this.isLoadingCounts = true,
    this.error,
    this.busyListingIds = const {},
    this.isSelectionMode = false,
    this.selectedIds = const {},
    this.isBulkActionRunning = false,
  });

  bool get hasMore => page < totalPages;

  List<SellerListingItemEntity> get visibleItems =>
      MyAdLifecycleRules.sortListings(
        MyAdLifecycleRules.filterByQuery(items, searchQuery),
        sort,
      );

  List<SellerListingItemEntity> get selectedAds =>
      items.where((ad) => selectedIds.contains(ad.id)).toList();

  int get selectedDraftCount =>
      selectedAds.where((ad) => ad.isDraft).length;

  int get selectedArchivableCount =>
      selectedAds.where((ad) => !ad.isArchived).length;

  MyAdsState copyWith({
    List<SellerListingItemEntity>? items,
    MyAdsStatusCounts? counts,
    MyAdsStatusFilter? filter,
    MyAdsSortOption? sort,
    String? searchQuery,
    int? page,
    int? total,
    int? totalPages,
    bool? isLoadingInitial,
    bool? isLoadingMore,
    bool? isRefreshing,
    bool? isLoadingCounts,
    Object? error,
    bool clearError = false,
    Set<String>? busyListingIds,
    bool? isSelectionMode,
    Set<String>? selectedIds,
    bool? isBulkActionRunning,
  }) {
    return MyAdsState(
      items: items ?? this.items,
      counts: counts ?? this.counts,
      filter: filter ?? this.filter,
      sort: sort ?? this.sort,
      searchQuery: searchQuery ?? this.searchQuery,
      page: page ?? this.page,
      total: total ?? this.total,
      totalPages: totalPages ?? this.totalPages,
      isLoadingInitial: isLoadingInitial ?? this.isLoadingInitial,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isLoadingCounts: isLoadingCounts ?? this.isLoadingCounts,
      error: clearError ? null : (error ?? this.error),
      busyListingIds: busyListingIds ?? this.busyListingIds,
      isSelectionMode: isSelectionMode ?? this.isSelectionMode,
      selectedIds: selectedIds ?? this.selectedIds,
      isBulkActionRunning: isBulkActionRunning ?? this.isBulkActionRunning,
    );
  }
}

class MyAdsController extends StateNotifier<MyAdsState> {
  final SellerCenterRepository repository;
  final int pageSize;
  Timer? _searchDebounce;
  int _loadEpoch = 0;

  MyAdsController({
    required this.repository,
    this.pageSize = 20,
    bool autoLoad = true,
  }) : super(const MyAdsState()) {
    if (autoLoad) {
      unawaited(loadInitial());
      unawaited(refreshCounts());
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  /// Fetches authoritative server-side totals per status via single endpoint
  /// `GET /seller-center/listings/stats`.
  Future<void> refreshCounts() async {
    if (!mounted) return;
    state = state.copyWith(isLoadingCounts: true);
    try {
      final counts = await repository.getSellerListingsStats();
      if (!mounted) return;
      state = state.copyWith(
        counts: counts,
        isLoadingCounts: false,
      );
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(isLoadingCounts: false);
    }
  }

  Future<void> loadInitial({bool isRefresh = false}) async {
    final epoch = ++_loadEpoch;
    state = state.copyWith(
      isLoadingInitial: !isRefresh && state.items.isEmpty,
      isRefreshing: isRefresh,
      clearError: true,
    );

    try {
      final trimmed = state.searchQuery.trim();
      final result = await repository.getSellerListings(
        status: state.filter.apiValue,
        search: trimmed.isEmpty ? null : trimmed,
        sort: state.sort.apiValue,
        page: 1,
        limit: pageSize,
      );
      if (!mounted || epoch != _loadEpoch) return;
      state = state.copyWith(
        items: result.items,
        page: 1,
        total: result.total,
        totalPages: result.totalPages < 1 ? 1 : result.totalPages,
        isLoadingInitial: false,
        isRefreshing: false,
        clearError: true,
      );
    } catch (err) {
      if (!mounted || epoch != _loadEpoch) return;
      state = state.copyWith(
        isLoadingInitial: false,
        isRefreshing: false,
        error: err,
      );
    }
  }

  Future<void> refreshAll() async {
    await Future.wait([
      loadInitial(isRefresh: true),
      refreshCounts(),
    ]);
  }

  Future<void> loadMore() async {
    if (state.isLoadingInitial ||
        state.isLoadingMore ||
        !state.hasMore) {
      return;
    }

    final epoch = _loadEpoch;
    final nextPage = state.page + 1;
    state = state.copyWith(isLoadingMore: true);

    try {
      final trimmed = state.searchQuery.trim();
      final result = await repository.getSellerListings(
        status: state.filter.apiValue,
        search: trimmed.isEmpty ? null : trimmed,
        sort: state.sort.apiValue,
        page: nextPage,
        limit: pageSize,
      );
      if (!mounted || epoch != _loadEpoch) return;

      final existingIds = state.items.map((e) => e.id).toSet();
      final merged = [
        ...state.items,
        ...result.items.where((e) => !existingIds.contains(e.id)),
      ];
      state = state.copyWith(
        items: merged,
        page: nextPage,
        total: result.total,
        totalPages: result.totalPages < 1 ? 1 : result.totalPages,
        isLoadingMore: false,
      );
    } catch (_) {
      if (!mounted || epoch != _loadEpoch) return;
      state = state.copyWith(isLoadingMore: false);
    }
  }

  void setFilter(MyAdsStatusFilter filter) {
    if (state.filter == filter) return;
    state = state.copyWith(
      filter: filter,
      items: const [],
      page: 1,
      totalPages: 1,
      selectedIds: const {},
      clearError: true,
    );
    unawaited(loadInitial());
  }

  void setSort(MyAdsSortOption sort) {
    if (state.sort == sort) return;
    state = state.copyWith(sort: sort);
    unawaited(loadInitial());
  }

  void setSearchQuery(String query) {
    if (state.searchQuery == query) return;
    state = state.copyWith(searchQuery: query);
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        unawaited(loadInitial());
      }
    });
  }

  void toggleSelectionMode() {
    state = state.copyWith(
      isSelectionMode: !state.isSelectionMode,
      selectedIds: const {},
    );
  }

  void toggleSelected(String listingId) {
    final next = Set<String>.from(state.selectedIds);
    if (!next.add(listingId)) {
      next.remove(listingId);
    }
    state = state.copyWith(selectedIds: next);
  }

  void clearSelection() {
    state = state.copyWith(isSelectionMode: false, selectedIds: const {});
  }

  Future<void> _runGuardedAction(
    String listingId,
    Future<void> Function() action,
  ) async {
    if (state.busyListingIds.contains(listingId)) return;
    state = state.copyWith(
      busyListingIds: {...state.busyListingIds, listingId},
    );
    try {
      await action();
      await refreshAll();
    } finally {
      if (mounted) {
        final next = Set<String>.from(state.busyListingIds)..remove(listingId);
        state = state.copyWith(busyListingIds: next);
      }
    }
  }

  Future<void> pauseAd(String listingId) => _runGuardedAction(
        listingId,
        () => repository.updateListingPublicationStatus(listingId, 'hidden'),
      );

  Future<void> resumeAd(String listingId) => _runGuardedAction(
        listingId,
        () => repository.updateListingPublicationStatus(
          listingId,
          'published',
        ),
      );

  Future<void> renewAd(String listingId) => _runGuardedAction(
        listingId,
        () => repository.renewListing(listingId),
      );

  Future<String?> duplicateAd(String listingId) async {
    if (state.busyListingIds.contains(listingId)) return null;
    state = state.copyWith(
      busyListingIds: {...state.busyListingIds, listingId},
    );
    try {
      final newId = await repository.duplicateListingAsDraft(listingId);
      await refreshAll();
      return newId;
    } finally {
      if (mounted) {
        final next = Set<String>.from(state.busyListingIds)..remove(listingId);
        state = state.copyWith(busyListingIds: next);
      }
    }
  }

  Future<void> archiveAd(String listingId) => _runGuardedAction(
        listingId,
        () => repository.updateListingPublicationStatus(
          listingId,
          'archived',
        ),
      );

  Future<void> submitForModeration(String listingId) => _runGuardedAction(
        listingId,
        () => repository.submitListingForModeration(listingId),
      );

  Future<void> updateAvailability(
    String listingId,
    String availabilityStatus,
  ) =>
      _runGuardedAction(
        listingId,
        () => repository.updateListingAvailability(
          listingId,
          availabilityStatus,
        ),
      );

  Future<void> updateListingDetails(
    String listingId, {
    String? title,
    String? description,
    double? price,
    bool resubmitAfterEdit = false,
  }) =>
      _runGuardedAction(listingId, () async {
        await repository.updateListingDetails(
          listingId,
          title: title,
          description: description,
          price: price,
        );
        if (resubmitAfterEdit) {
          await repository.submitListingForModeration(listingId);
        }
      });

  Future<void> deleteAd(String listingId) => _runGuardedAction(
        listingId,
        () => repository.deleteListing(listingId),
      );

  /// Safely archives all selected non-archived ads via `POST /seller-center/listings/bulk`.
  Future<({int succeeded, int failed})> bulkArchiveSelected() async {
    if (state.isBulkActionRunning) return (succeeded: 0, failed: 0);
    final targets = state.selectedAds.where((ad) => !ad.isArchived).toList();
    if (targets.isEmpty) return (succeeded: 0, failed: 0);

    state = state.copyWith(isBulkActionRunning: true);
    try {
      final res = await repository.bulkListingAction(
        action: 'archive',
        listingIds: targets.map((e) => e.id).toList(),
      );
      if (mounted) {
        state = state.copyWith(
          isSelectionMode: false,
          selectedIds: const {},
          isBulkActionRunning: false,
        );
        await refreshAll();
      }
      return res;
    } finally {
      if (mounted && state.isBulkActionRunning) {
        state = state.copyWith(isBulkActionRunning: false);
      }
    }
  }

  /// Safely deletes ONLY selected Draft ads via `POST /seller-center/listings/bulk`.
  Future<({int succeeded, int failed})> bulkDeleteSelectedDrafts() async {
    if (state.isBulkActionRunning) return (succeeded: 0, failed: 0);
    final targets = state.selectedAds.where((ad) => ad.isDraft).toList();
    if (targets.isEmpty) return (succeeded: 0, failed: 0);

    state = state.copyWith(isBulkActionRunning: true);
    try {
      final res = await repository.bulkListingAction(
        action: 'delete_drafts',
        listingIds: targets.map((e) => e.id).toList(),
      );
      if (mounted) {
        state = state.copyWith(
          isSelectionMode: false,
          selectedIds: const {},
          isBulkActionRunning: false,
        );
        await refreshAll();
      }
      return res;
    } finally {
      if (mounted && state.isBulkActionRunning) {
        state = state.copyWith(isBulkActionRunning: false);
      }
    }
  }
}

final myAdsControllerProvider =
    StateNotifierProvider.autoDispose<MyAdsController, MyAdsState>((ref) {
  ref.watch(sessionProvider.select((s) => (s.isAuthenticated, s.userId)));
  final repo = ref.watch(sellerCenterRepositoryProvider);
  return MyAdsController(repository: repo);
});

final listingAnalyticsProvider = FutureProvider.autoDispose
    .family<ListingAnalyticsEntity, String>((ref, listingId) async {
  return ref.watch(sellerCenterRepositoryProvider).getListingAnalytics(listingId);
});
