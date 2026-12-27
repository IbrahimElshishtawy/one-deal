import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/real_estate/viewings/data/datasources/property_viewings_remote_datasource.dart';
import 'package:market_space/features/real_estate/viewings/data/repositories/property_viewings_repository_impl.dart';
import 'package:market_space/features/real_estate/viewings/domain/entities/property_viewing.dart';
import 'package:market_space/features/real_estate/viewings/domain/repositories/property_viewings_repository.dart';
import 'package:market_space/features/real_estate/viewings/domain/usecases/property_viewings_usecases.dart';

final propertyViewingsRemoteDataSourceProvider =
    Provider<PropertyViewingsRemoteDataSource>(
      (ref) => PropertyViewingsRemoteDataSource(
        apiClient: ref.watch(apiClientProvider),
      ),
    );

final propertyViewingsRepositoryProvider = Provider<PropertyViewingsRepository>(
  (ref) => PropertyViewingsRepositoryImpl(
    remoteDataSource: ref.watch(propertyViewingsRemoteDataSourceProvider),
  ),
);

final getMyViewingsUseCaseProvider = Provider<GetMyViewingsUseCase>(
  (ref) => GetMyViewingsUseCase(ref.watch(propertyViewingsRepositoryProvider)),
);

final rescheduleViewingUseCaseProvider = Provider<RescheduleViewingUseCase>(
  (ref) =>
      RescheduleViewingUseCase(ref.watch(propertyViewingsRepositoryProvider)),
);

final cancelViewingUseCaseProvider = Provider<CancelViewingUseCase>(
  (ref) => CancelViewingUseCase(ref.watch(propertyViewingsRepositoryProvider)),
);

final submitViewingReviewUseCaseProvider = Provider<SubmitViewingReviewUseCase>(
  (ref) => SubmitViewingReviewUseCase(
    ref.watch(propertyViewingsRepositoryProvider),
  ),
);

@immutable
class PropertyViewingsState {
  final ViewingFilterTab activeTab;
  final bool isCalendarView;
  final DateTime? selectedCalendarDate;
  final List<PropertyViewing> items;
  final ViewingStatusCounts counts;
  final int page;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final bool isMutating;
  final Object? error;

  const PropertyViewingsState({
    this.activeTab = ViewingFilterTab.upcoming,
    this.isCalendarView = false,
    this.selectedCalendarDate,
    this.items = const [],
    this.counts = const ViewingStatusCounts(),
    this.page = 1,
    this.hasMore = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.isMutating = false,
    this.error,
  });

  List<PropertyViewing> get filteredItems {
    if (!isCalendarView || selectedCalendarDate == null) return items;
    final target = selectedCalendarDate!;
    return items
        .where(
          (v) =>
              v.scheduledAt.year == target.year &&
              v.scheduledAt.month == target.month &&
              v.scheduledAt.day == target.day,
        )
        .toList(growable: false);
  }

  PropertyViewingsState copyWith({
    ViewingFilterTab? activeTab,
    bool? isCalendarView,
    DateTime? selectedCalendarDate,
    bool clearCalendarDate = false,
    List<PropertyViewing>? items,
    ViewingStatusCounts? counts,
    int? page,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    bool? isMutating,
    Object? error,
    bool clearError = false,
  }) {
    return PropertyViewingsState(
      activeTab: activeTab ?? this.activeTab,
      isCalendarView: isCalendarView ?? this.isCalendarView,
      selectedCalendarDate: clearCalendarDate
          ? null
          : (selectedCalendarDate ?? this.selectedCalendarDate),
      items: items ?? this.items,
      counts: counts ?? this.counts,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isMutating: isMutating ?? this.isMutating,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class PropertyViewingsController extends StateNotifier<PropertyViewingsState> {
  final Ref _ref;

  PropertyViewingsController(this._ref) : super(const PropertyViewingsState()) {
    loadInitial();
  }

  Future<void> loadInitial() async {
    state = state.copyWith(isLoading: true, page: 1, clearError: true);
    try {
      final result = await _ref.read(getMyViewingsUseCaseProvider)(
        tab: state.activeTab,
        page: 1,
        limit: 20,
      );
      if (!mounted) return;
      final mergedCounts = _mergeCounts(
        state.counts,
        result.counts,
        state.activeTab,
      );
      state = state.copyWith(
        items: result.items,
        counts: mergedCounts,
        page: 1,
        hasMore: result.hasMore,
        isLoading: false,
        clearError: true,
      );
    } catch (e) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, error: e);
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore) return;
    final nextPage = state.page + 1;
    state = state.copyWith(isLoadingMore: true);
    try {
      final result = await _ref.read(getMyViewingsUseCaseProvider)(
        tab: state.activeTab,
        page: nextPage,
        limit: 20,
      );
      if (!mounted) return;
      final existing = state.items.map((e) => e.id).toSet();
      state = state.copyWith(
        items: [
          ...state.items,
          ...result.items.where((e) => !existing.contains(e.id)),
        ],
        page: nextPage,
        hasMore: result.hasMore,
        isLoadingMore: false,
      );
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(isLoadingMore: false);
    }
  }

  void selectTab(ViewingFilterTab tab) {
    if (state.activeTab == tab) return;
    state = state.copyWith(activeTab: tab, clearCalendarDate: true);
    loadInitial();
  }

  void toggleCalendarView() {
    state = state.copyWith(
      isCalendarView: !state.isCalendarView,
      clearCalendarDate: state.isCalendarView,
    );
  }

  void selectCalendarDate(DateTime? date) {
    state = state.copyWith(
      selectedCalendarDate: date,
      clearCalendarDate: date == null,
    );
  }

  Future<bool> rescheduleViewing(RescheduleViewingParams params) async {
    state = state.copyWith(isMutating: true);
    try {
      await _ref.read(rescheduleViewingUseCaseProvider)(params);
      if (!mounted) return false;
      state = state.copyWith(isMutating: false);
      await loadInitial();
      return true;
    } catch (_) {
      if (!mounted) return false;
      state = state.copyWith(isMutating: false);
      return false;
    }
  }

  Future<bool> cancelViewing(CancelViewingParams params) async {
    state = state.copyWith(isMutating: true);
    try {
      await _ref.read(cancelViewingUseCaseProvider)(params);
      if (!mounted) return false;
      final updatedItems = state.items
          .where((v) => v.id != params.viewingId)
          .toList(growable: false);
      final nextCounts = state.counts.copyWith(
        upcoming: state.activeTab == ViewingFilterTab.upcoming
            ? (state.counts.upcoming - 1).clamp(0, 9999)
            : state.counts.upcoming,
        pending: state.activeTab == ViewingFilterTab.pending
            ? (state.counts.pending - 1).clamp(0, 9999)
            : state.counts.pending,
        cancelled: state.counts.cancelled + 1,
      );
      state = state.copyWith(
        items: updatedItems,
        counts: nextCounts,
        isMutating: false,
      );
      return true;
    } catch (_) {
      if (!mounted) return false;
      state = state.copyWith(isMutating: false);
      return false;
    }
  }

  Future<bool> submitReview({
    required String viewingId,
    required int rating,
    String? comment,
  }) async {
    state = state.copyWith(isMutating: true);
    try {
      await _ref.read(submitViewingReviewUseCaseProvider)(
        viewingId: viewingId,
        rating: rating,
        comment: comment,
      );
      if (!mounted) return false;
      final updated = state.items
          .map(
            (v) => v.id == viewingId ? v.copyWith(userRating: rating) : v,
          )
          .toList(growable: false);
      state = state.copyWith(items: updated, isMutating: false);
      return true;
    } catch (_) {
      if (!mounted) return false;
      state = state.copyWith(isMutating: false);
      return false;
    }
  }

  ViewingStatusCounts _mergeCounts(
    ViewingStatusCounts previous,
    ViewingStatusCounts incoming,
    ViewingFilterTab activeTab,
  ) {
    // If backend returned all counts, use them directly; otherwise update the active tab count.
    final hasAllCounts =
        incoming.upcoming > 0 ||
        incoming.pending > 0 ||
        incoming.completed > 0 ||
        incoming.cancelled > 0;
    if (!hasAllCounts) return previous;
    return ViewingStatusCounts(
      upcoming: activeTab == ViewingFilterTab.upcoming || incoming.upcoming > 0
          ? incoming.upcoming
          : previous.upcoming,
      pending: activeTab == ViewingFilterTab.pending || incoming.pending > 0
          ? incoming.pending
          : previous.pending,
      completed:
          activeTab == ViewingFilterTab.completed || incoming.completed > 0
          ? incoming.completed
          : previous.completed,
      cancelled:
          activeTab == ViewingFilterTab.cancelled || incoming.cancelled > 0
          ? incoming.cancelled
          : previous.cancelled,
    );
  }
}

final propertyViewingsProvider =
    StateNotifierProvider.autoDispose<
      PropertyViewingsController,
      PropertyViewingsState
    >((ref) => PropertyViewingsController(ref));
