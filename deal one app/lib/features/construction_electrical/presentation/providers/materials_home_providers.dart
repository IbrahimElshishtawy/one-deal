import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/construction_electrical/data/datasources/building_materials_remote_datasource.dart';
import 'package:market_space/features/construction_electrical/data/repositories/building_materials_repository_impl.dart';
import 'package:market_space/features/construction_electrical/domain/entities/materials_home_entities.dart';
import 'package:market_space/features/construction_electrical/domain/repositories/building_materials_repository.dart';
import 'package:market_space/features/construction_electrical/domain/usecases/building_materials_usecases.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';

/// Remote DataSource provider.
final buildingMaterialsRemoteDataSourceProvider =
    Provider<BuildingMaterialsRemoteDataSource>((ref) {
      final apiClient = ref.watch(apiClientProvider);
      return BuildingMaterialsRemoteDataSource(apiClient);
    });

/// Repository provider.
final buildingMaterialsRepositoryProvider =
    Provider<BuildingMaterialsRepository>((ref) {
      final ds = ref.watch(buildingMaterialsRemoteDataSourceProvider);
      return BuildingMaterialsRepositoryImpl(ds);
    });

/// UseCase providers (Single Responsibility).
final getMaterialsHomeFeedUseCaseProvider =
    Provider<GetMaterialsHomeFeedUseCase>((ref) {
      return GetMaterialsHomeFeedUseCase(
        ref.watch(buildingMaterialsRepositoryProvider),
      );
    });

final getMaterialsUseCaseProvider = Provider<GetMaterialsUseCase>((ref) {
  return GetMaterialsUseCase(ref.watch(buildingMaterialsRepositoryProvider));
});

final getMarketPricesUseCaseProvider = Provider<GetMarketPricesUseCase>((ref) {
  return GetMarketPricesUseCase(ref.watch(buildingMaterialsRepositoryProvider));
});

final getVerifiedSuppliersUseCaseProvider =
    Provider<GetVerifiedSuppliersUseCase>((ref) {
      return GetVerifiedSuppliersUseCase(
        ref.watch(buildingMaterialsRepositoryProvider),
      );
    });

/// Active filter state for Building Materials Home.
class MaterialsFilterNotifier extends Notifier<MaterialsFilterState> {
  @override
  MaterialsFilterState build() => const MaterialsFilterState();

  void updateFilters(MaterialsFilterState next) {
    state = next;
  }

  void setCategory(String? categorySlug) {
    if (state.categorySlug == categorySlug) {
      state = state.copyWith(clearCategory: true);
    } else {
      state = state.copyWith(categorySlug: categorySlug);
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void clearAll() {
    state = const MaterialsFilterState();
  }
}

final materialsFilterProvider =
    NotifierProvider<MaterialsFilterNotifier, MaterialsFilterState>(
      MaterialsFilterNotifier.new,
    );

/// Core Home Feed provider (banners, categories, suppliers, initial most-requested).
/// Automatically refreshes when the user's selected governorate or city changes.
final materialsHomeFeedProvider = FutureProvider<MaterialsHomeFeed>((ref) async {
  final gov = ref.watch(selectedGovernorateProvider);
  final city = ref.watch(selectedCityProvider);
  final useCase = ref.watch(getMaterialsHomeFeedUseCaseProvider);
  return useCase(governorateId: gov?.id, cityId: city?.id);
});

/// Independent Market Price Ticker provider — never blocks or crashes the Home feed.
final marketPriceTickerProvider =
    FutureProvider<List<MarketPriceTickerItem>>((ref) async {
      final gov = ref.watch(selectedGovernorateProvider);
      final useCase = ref.watch(getMarketPricesUseCaseProvider);
      return useCase(governorateId: gov?.id);
    });

/// Paginated & filter-reactive state for the "Most Requested Materials" grid.
class MaterialsProductsState {
  final List<MaterialProduct> items;
  final String? nextCursor;
  final bool hasMore;
  final bool isLoadingMore;

  const MaterialsProductsState({
    required this.items,
    this.nextCursor,
    this.hasMore = false,
    this.isLoadingMore = false,
  });

  MaterialsProductsState copyWith({
    List<MaterialProduct>? items,
    String? nextCursor,
    bool? hasMore,
    bool? isLoadingMore,
  }) {
    return MaterialsProductsState(
      items: items ?? this.items,
      nextCursor: nextCursor ?? this.nextCursor,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class MaterialsProductsNotifier extends AsyncNotifier<MaterialsProductsState> {
  @override
  FutureOr<MaterialsProductsState> build() async {
    final filters = ref.watch(materialsFilterProvider);
    final gov = ref.watch(selectedGovernorateProvider);
    final city = ref.watch(selectedCityProvider);

    // If no filters are active and the core home feed already loaded products,
    // hydrate immediately and still allow pagination via `loadMore()`.
    if (!filters.hasActiveFilters) {
      final homeFeedAsync = ref.watch(materialsHomeFeedProvider);
      final feedProducts = homeFeedAsync.valueOrNull?.mostRequested;
      if (feedProducts != null && feedProducts.isNotEmpty) {
        return MaterialsProductsState(
          items: feedProducts,
          hasMore: feedProducts.length >= 12,
        );
      }
    }

    final useCase = ref.watch(getMaterialsUseCaseProvider);
    final page = await useCase(
      filters: filters,
      governorateId: gov?.id,
      cityId: city?.id,
      limit: 12,
    );
    return MaterialsProductsState(
      items: page.items,
      nextCursor: page.nextCursor,
      hasMore: page.hasMore,
    );
  }

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || current.isLoadingMore || !current.hasMore) return;

    state = AsyncData(current.copyWith(isLoadingMore: true));
    try {
      final filters = ref.read(materialsFilterProvider);
      final gov = ref.read(selectedGovernorateProvider);
      final city = ref.read(selectedCityProvider);
      final useCase = ref.read(getMaterialsUseCaseProvider);

      final page = await useCase(
        filters: filters,
        governorateId: gov?.id,
        cityId: city?.id,
        cursor: current.nextCursor,
        limit: 12,
      );

      final existingIds = current.items.map((e) => e.id).toSet();
      final merged = [
        ...current.items,
        ...page.items.where((e) => !existingIds.contains(e.id)),
      ];

      state = AsyncData(
        MaterialsProductsState(
          items: merged,
          nextCursor: page.nextCursor,
          hasMore: page.hasMore && page.items.isNotEmpty,
          isLoadingMore: false,
        ),
      );
    } catch (_) {
      state = AsyncData(current.copyWith(isLoadingMore: false));
    }
  }
}

final materialsProductsProvider =
    AsyncNotifierProvider<MaterialsProductsNotifier, MaterialsProductsState>(
      MaterialsProductsNotifier.new,
    );

/// Tracks quick-add quantities per product ID for instant visual feedback on cards.
class MaterialsQuickAddNotifier extends Notifier<Map<String, int>> {
  @override
  Map<String, int> build() => const {};

  void increment(String productId) {
    final current = state[productId] ?? 0;
    state = {...state, productId: current + 1};
  }

  void decrement(String productId) {
    final current = state[productId] ?? 0;
    if (current <= 1) {
      final next = Map<String, int>.from(state)..remove(productId);
      state = next;
    } else {
      state = {...state, productId: current - 1};
    }
  }
}

final materialsQuickAddProvider =
    NotifierProvider<MaterialsQuickAddNotifier, Map<String, int>>(
      MaterialsQuickAddNotifier.new,
    );
