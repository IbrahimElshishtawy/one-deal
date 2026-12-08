import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/appliances_decor/data/repositories/commerce_categories_repository.dart';
import 'package:market_space/features/appliances_decor/domain/models/commerce_category_models.dart';

final commerceCategoriesRepositoryProvider =
    Provider<CommerceCategoriesRepository>((ref) {
  return CommerceCategoriesRepositoryImpl(ref.watch(apiClientProvider));
});

final homeShowcaseSectionsProvider =
    FutureProvider.autoDispose<List<HomeShowcaseSection>>((ref) {
  return ref
      .watch(commerceCategoriesRepositoryProvider)
      .getHomeShowcaseSections();
});

final homeAppliancesTaxonomyProvider =
    FutureProvider.autoDispose<CommerceCategoryNode?>((ref) async {
  final tree =
      await ref.watch(commerceCategoriesRepositoryProvider).getCategoryTree();
  for (final root in tree) {
    if (root.slug == 'home-appliances') return root;
  }
  return tree.isNotEmpty ? tree.first : null;
});

enum CategoryLandingStatus { initial, loading, success, empty, error, refreshing }

class CategoryLandingState {
  final CategoryLandingStatus status;
  final CommerceCategoryNode? category;
  final List<CommerceCategoryField> filtersSchema;
  final List<CommerceProductItem> featured;
  final List<CommerceProductItem> items;
  final CategoryProductsPagination pagination;
  final CategoryProductsFilterState filter;
  final bool isLoadingMore;
  final Object? error;

  const CategoryLandingState({
    this.status = CategoryLandingStatus.initial,
    this.category,
    this.filtersSchema = const [],
    this.featured = const [],
    this.items = const [],
    this.pagination = const CategoryProductsPagination(),
    this.filter = const CategoryProductsFilterState(),
    this.isLoadingMore = false,
    this.error,
  });

  CategoryLandingState copyWith({
    CategoryLandingStatus? status,
    CommerceCategoryNode? category,
    List<CommerceCategoryField>? filtersSchema,
    List<CommerceProductItem>? featured,
    List<CommerceProductItem>? items,
    CategoryProductsPagination? pagination,
    CategoryProductsFilterState? filter,
    bool? isLoadingMore,
    Object? error,
    bool clearError = false,
  }) {
    return CategoryLandingState(
      status: status ?? this.status,
      category: category ?? this.category,
      filtersSchema: filtersSchema ?? this.filtersSchema,
      featured: featured ?? this.featured,
      items: items ?? this.items,
      pagination: pagination ?? this.pagination,
      filter: filter ?? this.filter,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class CategoryLandingController extends StateNotifier<CategoryLandingState> {
  final CommerceCategoriesRepository _repo;
  final String categoryIdOrSlug;
  Timer? _searchDebounce;

  CategoryLandingController(this._repo, this.categoryIdOrSlug)
      : super(const CategoryLandingState());

  @override
  void dispose() {
    _searchDebounce?.cancel();
    super.dispose();
  }

  Future<void> loadInitial() async {
    state = state.copyWith(
      status: CategoryLandingStatus.loading,
      clearError: true,
    );
    await _fetchPage(page: 1, replace: true);
  }

  Future<void> refresh() async {
    state = state.copyWith(
      status: state.items.isEmpty
          ? CategoryLandingStatus.loading
          : CategoryLandingStatus.refreshing,
      clearError: true,
    );
    await _fetchPage(page: 1, replace: true);
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.pagination.hasMore) return;
    state = state.copyWith(isLoadingMore: true);
    await _fetchPage(page: state.pagination.page + 1, replace: false);
  }

  void setSearchDebounced(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      state = state.copyWith(
        filter: state.filter.copyWith(searchQuery: query),
        status: CategoryLandingStatus.loading,
        clearError: true,
      );
      _fetchPage(page: 1, replace: true);
    });
  }

  Future<void> setSort(String sort) async {
    if (state.filter.sort == sort) return;
    state = state.copyWith(
      filter: state.filter.copyWith(sort: sort),
      status: CategoryLandingStatus.loading,
      clearError: true,
    );
    await _fetchPage(page: 1, replace: true);
  }

  Future<void> applyFilters(CategoryProductsFilterState nextFilter) async {
    state = state.copyWith(
      filter: nextFilter,
      status: CategoryLandingStatus.loading,
      clearError: true,
    );
    await _fetchPage(page: 1, replace: true);
  }

  Future<void> resetFilters() async {
    state = state.copyWith(
      filter: CategoryProductsFilterState(
        searchQuery: state.filter.searchQuery,
        sort: state.filter.sort,
      ),
      status: CategoryLandingStatus.loading,
      clearError: true,
    );
    await _fetchPage(page: 1, replace: true);
  }

  Future<void> _fetchPage({required int page, required bool replace}) async {
    try {
      final res = await _repo.getCategoryProducts(
        categoryIdOrSlug,
        filter: state.filter,
        page: page,
      );
      final nextItems = replace ? res.items : [...state.items, ...res.items];
      state = state.copyWith(
        category: res.category,
        filtersSchema: res.filters,
        featured: page == 1 ? res.featured : state.featured,
        items: nextItems,
        pagination: res.pagination,
        status: nextItems.isEmpty
            ? CategoryLandingStatus.empty
            : CategoryLandingStatus.success,
        isLoadingMore: false,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        status: CategoryLandingStatus.error,
        error: e,
        isLoadingMore: false,
      );
    }
  }
}

final categoryLandingControllerProvider = StateNotifierProvider.autoDispose
    .family<CategoryLandingController, CategoryLandingState, String>(
  (ref, categoryIdOrSlug) {
    final ctrl = CategoryLandingController(
      ref.watch(commerceCategoriesRepositoryProvider),
      categoryIdOrSlug,
    );
    ctrl.loadInitial();
    return ctrl;
  },
);
