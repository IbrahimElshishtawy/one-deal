import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/real_estate/requests/data/datasources/property_requests_remote_datasource.dart';
import 'package:market_space/features/real_estate/requests/data/repositories/property_requests_repository_impl.dart';
import 'package:market_space/features/real_estate/requests/domain/entities/property_request.dart';
import 'package:market_space/features/real_estate/requests/domain/repositories/property_requests_repository.dart';
import 'package:market_space/features/real_estate/requests/domain/usecases/property_requests_usecases.dart';

final propertyRequestsRemoteDataSourceProvider =
    Provider<PropertyRequestsRemoteDataSource>(
      (ref) => PropertyRequestsRemoteDataSource(
        apiClient: ref.watch(apiClientProvider),
      ),
    );

final propertyRequestsRepositoryProvider = Provider<PropertyRequestsRepository>(
  (ref) => PropertyRequestsRepositoryImpl(
    remoteDataSource: ref.watch(propertyRequestsRemoteDataSourceProvider),
  ),
);

final getMyPropertyRequestsUseCaseProvider =
    Provider<GetMyPropertyRequestsUseCase>(
      (ref) => GetMyPropertyRequestsUseCase(
        ref.watch(propertyRequestsRepositoryProvider),
      ),
    );

final createCustomPropertyRequestUseCaseProvider =
    Provider<CreateCustomPropertyRequestUseCase>(
      (ref) => CreateCustomPropertyRequestUseCase(
        ref.watch(propertyRequestsRepositoryProvider),
      ),
    );

final updateCustomPropertyRequestUseCaseProvider =
    Provider<UpdateCustomPropertyRequestUseCase>(
      (ref) => UpdateCustomPropertyRequestUseCase(
        ref.watch(propertyRequestsRepositoryProvider),
      ),
    );

final cancelPropertyRequestUseCaseProvider =
    Provider<CancelPropertyRequestUseCase>(
      (ref) => CancelPropertyRequestUseCase(
        ref.watch(propertyRequestsRepositoryProvider),
      ),
    );

final getMatchedOffersForRequestUseCaseProvider =
    Provider<GetMatchedOffersForRequestUseCase>(
      (ref) => GetMatchedOffersForRequestUseCase(
        ref.watch(propertyRequestsRepositoryProvider),
      ),
    );

@immutable
class PropertyRequestsState {
  final PropertyRequestFilterTab activeTab;
  final List<PropertyRequest> items;
  final PropertyRequestCounts counts;
  final int page;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final bool isMutating;
  final Object? error;

  const PropertyRequestsState({
    this.activeTab = PropertyRequestFilterTab.all,
    this.items = const [],
    this.counts = const PropertyRequestCounts(),
    this.page = 1,
    this.hasMore = false,
    this.isLoading = false,
    this.isLoadingMore = false,
    this.isMutating = false,
    this.error,
  });

  PropertyRequestsState copyWith({
    PropertyRequestFilterTab? activeTab,
    List<PropertyRequest>? items,
    PropertyRequestCounts? counts,
    int? page,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    bool? isMutating,
    Object? error,
    bool clearError = false,
  }) {
    return PropertyRequestsState(
      activeTab: activeTab ?? this.activeTab,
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

class PropertyRequestsController extends StateNotifier<PropertyRequestsState> {
  final Ref _ref;

  PropertyRequestsController(this._ref) : super(const PropertyRequestsState()) {
    loadInitial();
  }

  Future<void> loadInitial() async {
    state = state.copyWith(isLoading: true, page: 1, clearError: true);
    try {
      final result = await _ref.read(getMyPropertyRequestsUseCaseProvider)(
        tab: state.activeTab,
        page: 1,
        limit: 20,
      );
      if (!mounted) return;
      state = state.copyWith(
        items: result.items,
        counts: result.counts,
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
      final result = await _ref.read(getMyPropertyRequestsUseCaseProvider)(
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

  void selectTab(PropertyRequestFilterTab tab) {
    if (state.activeTab == tab) return;
    state = state.copyWith(activeTab: tab);
    loadInitial();
  }

  Future<bool> createCustomRequest(
    CreateCustomSearchRequestParams params,
  ) async {
    state = state.copyWith(isMutating: true);
    try {
      await _ref.read(createCustomPropertyRequestUseCaseProvider)(params);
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

  Future<bool> updateCustomRequest(
    UpdateCustomSearchRequestParams params,
  ) async {
    state = state.copyWith(isMutating: true);
    try {
      await _ref.read(updateCustomPropertyRequestUseCaseProvider)(params);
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

  Future<bool> cancelRequest(PropertyRequest request, {String? reason}) async {
    state = state.copyWith(isMutating: true);
    try {
      await _ref.read(cancelPropertyRequestUseCaseProvider)(
        requestId: request.id,
        isCustomSearch: request.isCustomSearch,
        reason: reason,
      );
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
}

final propertyRequestsProvider =
    StateNotifierProvider.autoDispose<
      PropertyRequestsController,
      PropertyRequestsState
    >((ref) => PropertyRequestsController(ref));

final matchedOffersProvider = FutureProvider.autoDispose
    .family<List<MatchedOffer>, String>((ref, requestId) {
      return ref.watch(getMatchedOffersForRequestUseCaseProvider)(requestId);
    });
