import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/live_viewings/data/repositories/live_viewings_repository.dart';
import 'package:market_space/features/live_viewings/data/services/live_viewings_api_service.dart';
import 'package:market_space/features/live_viewings/domain/models/property_viewing_models.dart';

enum LiveViewingsLoadStatus {
  initial,
  loading,
  success,
  empty,
  error,
  refreshing,
}

class LiveViewingsState {
  final LiveViewingsLoadStatus status;
  final List<PropertyViewingEntity> items;
  final ViewingsPagination pagination;
  final ViewingFilterState filter;
  final Object? error;
  final bool isLoadingMore;

  const LiveViewingsState({
    this.status = LiveViewingsLoadStatus.initial,
    this.items = const [],
    this.pagination = const ViewingsPagination(),
    this.filter = const ViewingFilterState(),
    this.error,
    this.isLoadingMore = false,
  });

  LiveViewingsState copyWith({
    LiveViewingsLoadStatus? status,
    List<PropertyViewingEntity>? items,
    ViewingsPagination? pagination,
    ViewingFilterState? filter,
    Object? error,
    bool clearError = false,
    bool? isLoadingMore,
  }) {
    return LiveViewingsState(
      status: status ?? this.status,
      items: items ?? this.items,
      pagination: pagination ?? this.pagination,
      filter: filter ?? this.filter,
      error: clearError ? null : (error ?? this.error),
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

final liveViewingsApiServiceProvider = Provider<LiveViewingsApiService>((ref) {
  return LiveViewingsApiService(ref.watch(apiClientProvider));
});

final liveViewingsRepositoryProvider = Provider<LiveViewingsRepository>((ref) {
  return LiveViewingsRepositoryImpl(ref.watch(liveViewingsApiServiceProvider));
});

class LiveViewingsController extends StateNotifier<LiveViewingsState> {
  final LiveViewingsRepository _repo;

  LiveViewingsController(this._repo) : super(const LiveViewingsState());

  Future<void> loadInitial() async {
    if (state.status == LiveViewingsLoadStatus.loading) return;
    state = state.copyWith(
      status: LiveViewingsLoadStatus.loading,
      clearError: true,
    );
    await _fetchPage(page: 1, replace: true);
  }

  Future<void> refresh() async {
    state = state.copyWith(
      status: state.items.isEmpty
          ? LiveViewingsLoadStatus.loading
          : LiveViewingsLoadStatus.refreshing,
      clearError: true,
    );
    await _fetchPage(page: 1, replace: true);
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.pagination.hasMore) return;
    state = state.copyWith(isLoadingMore: true);
    await _fetchPage(page: state.pagination.page + 1, replace: false);
  }

  Future<void> setTimeframe(ViewingTimeframeTab tab) async {
    if (state.filter.timeframe == tab && state.status != LiveViewingsLoadStatus.initial) {
      return;
    }
    state = state.copyWith(
      filter: state.filter.copyWith(timeframe: tab),
      status: LiveViewingsLoadStatus.loading,
      clearError: true,
    );
    await _fetchPage(page: 1, replace: true);
  }

  Future<void> setSearchQuery(String query) async {
    state = state.copyWith(
      filter: state.filter.copyWith(searchQuery: query),
      status: LiveViewingsLoadStatus.loading,
      clearError: true,
    );
    await _fetchPage(page: 1, replace: true);
  }

  Future<void> applyFilter(ViewingFilterState nextFilter) async {
    state = state.copyWith(
      filter: nextFilter,
      status: LiveViewingsLoadStatus.loading,
      clearError: true,
    );
    await _fetchPage(page: 1, replace: true);
  }

  Future<void> resetFilters() async {
    state = state.copyWith(
      filter: ViewingFilterState(
        timeframe: state.filter.timeframe,
        searchQuery: state.filter.searchQuery,
      ),
      status: LiveViewingsLoadStatus.loading,
      clearError: true,
    );
    await _fetchPage(page: 1, replace: true);
  }

  void upsertViewingLocally(PropertyViewingEntity updated) {
    final idx = state.items.indexWhere((e) => e.id == updated.id);
    if (idx >= 0) {
      final copy = [...state.items];
      copy[idx] = updated;
      state = state.copyWith(
        items: copy,
        status: copy.isEmpty
            ? LiveViewingsLoadStatus.empty
            : LiveViewingsLoadStatus.success,
      );
    } else {
      state = state.copyWith(
        items: [updated, ...state.items],
        status: LiveViewingsLoadStatus.success,
      );
    }
  }

  Future<void> _fetchPage({required int page, required bool replace}) async {
    try {
      final response = await _repo.listViewings(state.filter, page: page);
      final combined =
          replace ? response.items : [...state.items, ...response.items];
      state = state.copyWith(
        items: combined,
        pagination: response.pagination,
        status: combined.isEmpty
            ? LiveViewingsLoadStatus.empty
            : LiveViewingsLoadStatus.success,
        isLoadingMore: false,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        status: LiveViewingsLoadStatus.error,
        error: e,
        isLoadingMore: false,
      );
    }
  }
}

final liveViewingsControllerProvider =
    StateNotifierProvider<LiveViewingsController, LiveViewingsState>((ref) {
  return LiveViewingsController(ref.watch(liveViewingsRepositoryProvider));
});

final viewingDetailProvider =
    FutureProvider.autoDispose.family<PropertyViewingEntity, String>((ref, id) {
  return ref.watch(liveViewingsRepositoryProvider).getViewingById(id);
});

final propertyUpcomingViewingsProvider = FutureProvider.autoDispose
    .family<List<PropertyViewingEntity>, String>((ref, propertyId) async {
  final res = await ref.watch(liveViewingsRepositoryProvider).listViewings(
        ViewingFilterState(
          propertyId: propertyId,
          timeframe: ViewingTimeframeTab.upcoming,
        ),
        page: 1,
        limit: 10,
      );
  return res.items;
});

final myBookedViewingsProvider =
    FutureProvider.autoDispose<List<MyBookedViewingItem>>((ref) {
  return ref.watch(liveViewingsRepositoryProvider).getMyBookedViewings();
});

final viewingBookingsProvider = FutureProvider.autoDispose
    .family<ViewingBookingsListResponse, String>((ref, viewingId) {
  return ref.watch(liveViewingsRepositoryProvider).getViewingBookings(viewingId);
});

class SellerViewingsState {
  final LiveViewingsLoadStatus status;
  final List<PropertyViewingEntity> items;
  final SellerViewingsSummary summary;
  final String? statusFilter;
  final Object? error;

  const SellerViewingsState({
    this.status = LiveViewingsLoadStatus.initial,
    this.items = const [],
    this.summary = const SellerViewingsSummary(),
    this.statusFilter,
    this.error,
  });

  SellerViewingsState copyWith({
    LiveViewingsLoadStatus? status,
    List<PropertyViewingEntity>? items,
    SellerViewingsSummary? summary,
    String? statusFilter,
    bool clearStatusFilter = false,
    Object? error,
    bool clearError = false,
  }) {
    return SellerViewingsState(
      status: status ?? this.status,
      items: items ?? this.items,
      summary: summary ?? this.summary,
      statusFilter:
          clearStatusFilter ? null : (statusFilter ?? this.statusFilter),
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class SellerViewingsController extends StateNotifier<SellerViewingsState> {
  final LiveViewingsRepository _repo;

  SellerViewingsController(this._repo) : super(const SellerViewingsState());

  Future<void> load({String? statusFilter, bool refresh = false}) async {
    final nextFilter = statusFilter ?? state.statusFilter;
    state = state.copyWith(
      status: refresh && state.items.isNotEmpty
          ? LiveViewingsLoadStatus.refreshing
          : LiveViewingsLoadStatus.loading,
      statusFilter: nextFilter,
      clearError: true,
    );
    try {
      final res = await _repo.getSellerViewings(status: nextFilter);
      state = state.copyWith(
        items: res.items,
        summary: res.summary,
        status: res.items.isEmpty
            ? LiveViewingsLoadStatus.empty
            : LiveViewingsLoadStatus.success,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        status: LiveViewingsLoadStatus.error,
        error: e,
      );
    }
  }

  Future<void> setStatusFilter(String? status) async {
    state = state.copyWith(
      statusFilter: status,
      clearStatusFilter: status == null,
    );
    await load(statusFilter: status);
  }
}

final sellerViewingsControllerProvider =
    StateNotifierProvider<SellerViewingsController, SellerViewingsState>((ref) {
  return SellerViewingsController(ref.watch(liveViewingsRepositoryProvider));
});
