import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/appliances_decor/discovery/data/repositories/appliances_discovery_repository.dart';
import 'package:market_space/features/appliances_decor/discovery/domain/models/appliances_discovery_models.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';

final appliancesDiscoveryRepositoryProvider =
    Provider<AppliancesDiscoveryRepository>((ref) {
  return AppliancesDiscoveryRepositoryImpl(ref.watch(apiClientProvider));
});

class AppliancesDiscoveryFilter {
  final String? subcategorySlug;
  final String searchQuery;
  final String? condition;
  final double? minPrice;
  final double? maxPrice;
  final bool hasDiscount;
  final bool hasWarranty;

  const AppliancesDiscoveryFilter({
    this.subcategorySlug,
    this.searchQuery = '',
    this.condition,
    this.minPrice,
    this.maxPrice,
    this.hasDiscount = false,
    this.hasWarranty = false,
  });

  bool get hasActiveFilters =>
      (subcategorySlug != null && subcategorySlug!.isNotEmpty) ||
      searchQuery.trim().isNotEmpty ||
      (condition != null && condition!.isNotEmpty) ||
      minPrice != null ||
      maxPrice != null ||
      hasDiscount ||
      hasWarranty;

  int get activeFilterCount {
    int count = 0;
    if (subcategorySlug != null && subcategorySlug!.isNotEmpty) count++;
    if (condition != null && condition!.isNotEmpty) count++;
    if (minPrice != null || maxPrice != null) count++;
    if (hasDiscount) count++;
    if (hasWarranty) count++;
    return count;
  }

  AppliancesDiscoveryFilter copyWith({
    String? subcategorySlug,
    bool clearSubcategory = false,
    String? searchQuery,
    String? condition,
    bool clearCondition = false,
    double? minPrice,
    bool clearMinPrice = false,
    double? maxPrice,
    bool clearMaxPrice = false,
    bool? hasDiscount,
    bool? hasWarranty,
  }) {
    return AppliancesDiscoveryFilter(
      subcategorySlug:
          clearSubcategory ? null : (subcategorySlug ?? this.subcategorySlug),
      searchQuery: searchQuery ?? this.searchQuery,
      condition: clearCondition ? null : (condition ?? this.condition),
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      hasDiscount: hasDiscount ?? this.hasDiscount,
      hasWarranty: hasWarranty ?? this.hasWarranty,
    );
  }
}

class AppliancesDiscoveryState {
  final List<DiscoveryProductItem> items;
  final String? nextCursor;
  final bool hasMore;
  final bool isInitialLoading;
  final bool isFiltering;
  final bool isLoadingMore;
  final Object? error;
  final Object? loadMoreError;
  final AppliancesDiscoveryFilter filter;

  const AppliancesDiscoveryState({
    this.items = const [],
    this.nextCursor,
    this.hasMore = false,
    this.isInitialLoading = true,
    this.isFiltering = false,
    this.isLoadingMore = false,
    this.error,
    this.loadMoreError,
    this.filter = const AppliancesDiscoveryFilter(),
  });

  AppliancesDiscoveryState copyWith({
    List<DiscoveryProductItem>? items,
    String? nextCursor,
    bool clearCursor = false,
    bool? hasMore,
    bool? isInitialLoading,
    bool? isFiltering,
    bool? isLoadingMore,
    Object? error,
    bool clearError = false,
    Object? loadMoreError,
    bool clearLoadMoreError = false,
    AppliancesDiscoveryFilter? filter,
  }) {
    return AppliancesDiscoveryState(
      items: items ?? this.items,
      nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
      hasMore: hasMore ?? this.hasMore,
      isInitialLoading: isInitialLoading ?? this.isInitialLoading,
      isFiltering: isFiltering ?? this.isFiltering,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
      loadMoreError:
          clearLoadMoreError ? null : (loadMoreError ?? this.loadMoreError),
      filter: filter ?? this.filter,
    );
  }
}

/// Persistent Riverpod controller for Appliances & Decor Pinterest-style Discovery.
/// Kept alive so scroll position and loaded pages are restored seamlessly on back navigation.
class AppliancesDiscoveryController
    extends StateNotifier<AppliancesDiscoveryState> {
  final AppliancesDiscoveryRepository repository;
  final int? governorateId;
  final int? cityId;
  final List<String> preferredCategories;
  CancelToken? _activeCancelToken;

  AppliancesDiscoveryController({
    required this.repository,
    this.governorateId,
    this.cityId,
    this.preferredCategories = const [],
  }) : super(const AppliancesDiscoveryState(isInitialLoading: true)) {
    loadInitial();
  }

  Future<void> loadInitial({bool forceRefresh = false}) async {
    _activeCancelToken?.cancel('Superseded by initial load');
    final token = CancelToken();
    _activeCancelToken = token;

    state = state.copyWith(
      isInitialLoading: state.items.isEmpty || forceRefresh,
      isFiltering: false,
      clearError: true,
      clearLoadMoreError: true,
    );

    try {
      final page = await repository.fetchDiscoveryFeed(
        subcategorySlug: state.filter.subcategorySlug,
        query: state.filter.searchQuery,
        condition: state.filter.condition,
        minPrice: state.filter.minPrice,
        maxPrice: state.filter.maxPrice,
        hasDiscount: state.filter.hasDiscount,
        hasWarranty: state.filter.hasWarranty,
        governorateId: governorateId,
        cityId: cityId,
        preferredCategories: preferredCategories,
        limit: 20,
        cancelToken: token,
      );
      if (!mounted || token.isCancelled) return;
      state = state.copyWith(
        items: _dedupe(page.items),
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
        hasMore: page.hasMore,
        isInitialLoading: false,
        clearError: true,
      );
    } catch (err) {
      if (!mounted || token.isCancelled) return;
      if (err is DioException && err.type == DioExceptionType.cancel) return;
      state = state.copyWith(
        isInitialLoading: false,
        error: err,
      );
    }
  }

  Future<void> applyFilter(AppliancesDiscoveryFilter nextFilter) async {
    _activeCancelToken?.cancel('Superseded by filter');
    final token = CancelToken();
    _activeCancelToken = token;

    state = state.copyWith(
      filter: nextFilter,
      isFiltering: true,
      clearCursor: true,
      clearError: true,
      clearLoadMoreError: true,
    );

    try {
      final page = await repository.fetchDiscoveryFeed(
        subcategorySlug: nextFilter.subcategorySlug,
        query: nextFilter.searchQuery,
        condition: nextFilter.condition,
        minPrice: nextFilter.minPrice,
        maxPrice: nextFilter.maxPrice,
        hasDiscount: nextFilter.hasDiscount,
        hasWarranty: nextFilter.hasWarranty,
        governorateId: governorateId,
        cityId: cityId,
        preferredCategories: preferredCategories,
        limit: 20,
        cancelToken: token,
      );
      if (!mounted || token.isCancelled) return;
      state = state.copyWith(
        items: _dedupe(page.items),
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
        hasMore: page.hasMore,
        isFiltering: false,
        isInitialLoading: false,
        clearError: true,
      );
    } catch (err) {
      if (!mounted || token.isCancelled) return;
      if (err is DioException && err.type == DioExceptionType.cancel) return;
      state = state.copyWith(
        isFiltering: false,
        error: err,
      );
    }
  }

  Future<void> clearFilters() => applyFilter(const AppliancesDiscoveryFilter());

  Future<void> loadMore() async {
    if (state.isLoadingMore ||
        state.isFiltering ||
        state.isInitialLoading ||
        !state.hasMore ||
        state.nextCursor == null) {
      return;
    }

    state = state.copyWith(isLoadingMore: true, clearLoadMoreError: true);
    try {
      final f = state.filter;
      final page = await repository.fetchDiscoveryFeed(
        subcategorySlug: f.subcategorySlug,
        query: f.searchQuery,
        condition: f.condition,
        minPrice: f.minPrice,
        maxPrice: f.maxPrice,
        hasDiscount: f.hasDiscount,
        hasWarranty: f.hasWarranty,
        governorateId: governorateId,
        cityId: cityId,
        cursor: state.nextCursor,
        limit: 20,
      );
      if (!mounted) return;
      final merged = _dedupe([...state.items, ...page.items]);
      state = state.copyWith(
        items: merged,
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
        hasMore: page.hasMore,
        isLoadingMore: false,
        clearLoadMoreError: true,
      );
    } catch (err) {
      if (!mounted) return;
      state = state.copyWith(
        isLoadingMore: false,
        loadMoreError: err,
      );
    }
  }

  List<DiscoveryProductItem> _dedupe(List<DiscoveryProductItem> raw) {
    final seen = <String>{};
    final result = <DiscoveryProductItem>[];
    for (final item in raw) {
      if (seen.add(item.id)) {
        result.add(item);
      }
    }
    return result;
  }

  @override
  void dispose() {
    _activeCancelToken?.cancel('Controller disposed');
    super.dispose();
  }
}

final appliancesDiscoveryControllerProvider = StateNotifierProvider<
    AppliancesDiscoveryController, AppliancesDiscoveryState>((ref) {
  final repo = ref.watch(appliancesDiscoveryRepositoryProvider);
  final gov = ref.watch(selectedGovernorateProvider);
  final city = ref.watch(selectedCityProvider);
  final prefs = ref.watch(discoveryPreferencesProvider);
  return AppliancesDiscoveryController(
    repository: repo,
    governorateId: gov?.id,
    cityId: city?.id,
    preferredCategories: prefs.personalizationEnabled
        ? prefs.recentCategorySlugs
        : const [],
  );
});

/// Privacy-respecting local interest state for Personalized Discovery.
class DiscoveryPreferencesState {
  final bool personalizationEnabled;
  final List<String> recentCategorySlugs;

  const DiscoveryPreferencesState({
    this.personalizationEnabled = true,
    this.recentCategorySlugs = const [],
  });

  DiscoveryPreferencesState copyWith({
    bool? personalizationEnabled,
    List<String>? recentCategorySlugs,
  }) {
    return DiscoveryPreferencesState(
      personalizationEnabled:
          personalizationEnabled ?? this.personalizationEnabled,
      recentCategorySlugs: recentCategorySlugs ?? this.recentCategorySlugs,
    );
  }
}

class DiscoveryPreferencesController
    extends StateNotifier<DiscoveryPreferencesState> {
  static const _kEnabledKey = 'appliances_discovery_personalization_enabled';
  static const _kSlugsKey = 'appliances_discovery_recent_categories';

  DiscoveryPreferencesController() : super(const DiscoveryPreferencesState()) {
    _load();
  }

  Future<void> _load() async {
    try {
      final sp = await SharedPreferences.getInstance();
      final enabled = sp.getBool(_kEnabledKey) ?? true;
      final slugs = sp.getStringList(_kSlugsKey) ?? const [];
      if (!mounted) return;
      state = DiscoveryPreferencesState(
        personalizationEnabled: enabled,
        recentCategorySlugs: slugs,
      );
    } catch (_) {
      // Ignore storage errors in test/restricted environments
    }
  }

  Future<void> recordCategoryInterest(String slug) async {
    final normalized = slug.trim().toLowerCase();
    if (normalized.isEmpty ||
        normalized == 'all' ||
        normalized == 'home-appliances' ||
        !state.personalizationEnabled) {
      return;
    }
    final next = [
      normalized,
      ...state.recentCategorySlugs.where((s) => s != normalized),
    ].take(6).toList();
    state = state.copyWith(recentCategorySlugs: next);
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setStringList(_kSlugsKey, next);
    } catch (_) {}
  }

  Future<void> setPersonalizationEnabled(bool enabled) async {
    state = state.copyWith(personalizationEnabled: enabled);
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.setBool(_kEnabledKey, enabled);
    } catch (_) {}
  }

  Future<void> clearInterests() async {
    state = state.copyWith(recentCategorySlugs: const []);
    try {
      final sp = await SharedPreferences.getInstance();
      await sp.remove(_kSlugsKey);
    } catch (_) {}
  }
}

final discoveryPreferencesProvider = StateNotifierProvider<
    DiscoveryPreferencesController, DiscoveryPreferencesState>(
  (ref) => DiscoveryPreferencesController(),
);

final dailyHighlightsProvider = FutureProvider<DailyHighlightsModel>((ref) {
  return ref
      .watch(appliancesDiscoveryRepositoryProvider)
      .fetchDailyHighlights(limit: 6);
});

final editorialCollectionsProvider =
    FutureProvider<List<EditorialCollectionModel>>((ref) {
  return ref
      .watch(appliancesDiscoveryRepositoryProvider)
      .fetchEditorialCollections(limit: 10);
});

final similarAppliancesProductsProvider = FutureProvider.autoDispose
    .family<List<DiscoveryProductItem>, String>((ref, productId) {
  return ref
      .watch(appliancesDiscoveryRepositoryProvider)
      .fetchSimilarProducts(productId, limit: 12);
});

class CollectionDetailsState {
  final EditorialCollectionModel? collection;
  final List<DiscoveryProductItem> items;
  final String? nextCursor;
  final bool hasMore;
  final bool isLoading;
  final bool isLoadingMore;
  final Object? error;

  const CollectionDetailsState({
    this.collection,
    this.items = const [],
    this.nextCursor,
    this.hasMore = false,
    this.isLoading = true,
    this.isLoadingMore = false,
    this.error,
  });

  CollectionDetailsState copyWith({
    EditorialCollectionModel? collection,
    List<DiscoveryProductItem>? items,
    String? nextCursor,
    bool clearCursor = false,
    bool? hasMore,
    bool? isLoading,
    bool? isLoadingMore,
    Object? error,
    bool clearError = false,
  }) {
    return CollectionDetailsState(
      collection: collection ?? this.collection,
      items: items ?? this.items,
      nextCursor: clearCursor ? null : (nextCursor ?? this.nextCursor),
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class CollectionDetailsController
    extends StateNotifier<CollectionDetailsState> {
  final AppliancesDiscoveryRepository _repository;
  final String slug;

  CollectionDetailsController(this._repository, this.slug)
      : super(const CollectionDetailsState(isLoading: true)) {
    loadInitial();
  }

  Future<void> loadInitial() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res = await _repository.fetchCollectionDetails(slug, limit: 20);
      if (!mounted) return;
      state = state.copyWith(
        collection: res.collection,
        items: res.items,
        nextCursor: res.nextCursor,
        clearCursor: res.nextCursor == null,
        hasMore: res.hasMore,
        isLoading: false,
      );
    } catch (err) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false, error: err);
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore || state.nextCursor == null) {
      return;
    }
    state = state.copyWith(isLoadingMore: true);
    try {
      final res = await _repository.fetchCollectionDetails(
        slug,
        cursor: state.nextCursor,
        limit: 20,
      );
      if (!mounted) return;
      final seen = state.items.map((e) => e.id).toSet();
      final merged = [
        ...state.items,
        ...res.items.where((i) => seen.add(i.id)),
      ];
      state = state.copyWith(
        items: merged,
        nextCursor: res.nextCursor,
        clearCursor: res.nextCursor == null,
        hasMore: res.hasMore,
        isLoadingMore: false,
      );
    } catch (err) {
      if (!mounted) return;
      state = state.copyWith(isLoadingMore: false, error: err);
    }
  }
}

final collectionDetailsControllerProvider = StateNotifierProvider.autoDispose
    .family<CollectionDetailsController, CollectionDetailsState, String>(
  (ref, slug) => CollectionDetailsController(
    ref.watch(appliancesDiscoveryRepositoryProvider),
    slug,
  ),
);
