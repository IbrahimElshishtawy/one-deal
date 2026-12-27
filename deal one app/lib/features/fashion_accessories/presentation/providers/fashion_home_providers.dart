import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/fashion_accessories/data/datasources/fashion_remote_datasource.dart';
import 'package:market_space/features/fashion_accessories/data/repositories/fashion_repository_impl.dart';
import 'package:market_space/features/fashion_accessories/domain/entities/fashion_home_entities.dart';
import 'package:market_space/features/fashion_accessories/domain/repositories/fashion_repository.dart';
import 'package:market_space/features/fashion_accessories/domain/usecases/fashion_usecases.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';

/// Remote DataSource provider.
final fashionRemoteDataSourceProvider = Provider<FashionRemoteDataSource>((
  ref,
) {
  return FashionRemoteDataSource(ref.watch(apiClientProvider));
});

/// Repository provider.
final fashionRepositoryProvider = Provider<FashionRepository>((ref) {
  return FashionRepositoryImpl(ref.watch(fashionRemoteDataSourceProvider));
});

/// Single-responsibility UseCase providers.
final getFashionHomeFeedUseCaseProvider = Provider<GetFashionHomeFeedUseCase>((
  ref,
) {
  return GetFashionHomeFeedUseCase(ref.watch(fashionRepositoryProvider));
});

final getFashionProductsUseCaseProvider = Provider<GetFashionProductsUseCase>((
  ref,
) {
  return GetFashionProductsUseCase(ref.watch(fashionRepositoryProvider));
});

final getVerifiedFashionBrandsUseCaseProvider =
    Provider<GetVerifiedFashionBrandsUseCase>((ref) {
      return GetVerifiedFashionBrandsUseCase(
        ref.watch(fashionRepositoryProvider),
      );
    });

final addFashionProductToCartUseCaseProvider =
    Provider<AddFashionProductToCartUseCase>((ref) {
      return AddFashionProductToCartUseCase(
        ref.watch(fashionRepositoryProvider),
      );
    });

/// Active filter state for Fashion & Accessories Home.
class FashionFilterNotifier extends Notifier<FashionFilterState> {
  @override
  FashionFilterState build() => const FashionFilterState();

  void updateFilters(FashionFilterState next) {
    state = next;
  }

  void setQuickFilter(FashionQuickFilterId id) {
    state = state.copyWith(quickFilter: id);
  }

  void setCategory(String? categorySlug) {
    if (state.categorySlug == categorySlug) {
      state = state.copyWith(clearCategory: true);
    } else {
      state = state.copyWith(categorySlug: categorySlug);
    }
  }

  void setBrand(String? brandSlug) {
    if (brandSlug == null || state.brandSlug == brandSlug) {
      state = state.copyWith(clearBrand: true);
    } else {
      state = state.copyWith(brandSlug: brandSlug);
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void clearAll() {
    state = const FashionFilterState();
  }
}

final fashionFilterProvider =
    NotifierProvider<FashionFilterNotifier, FashionFilterState>(
      FashionFilterNotifier.new,
    );

/// Core Home Feed provider (banners, quick filters, brands, categories, best sellers).
final fashionHomeFeedProvider = FutureProvider<FashionHomeFeed>((ref) {
  final gov = ref.watch(selectedGovernorateProvider);
  final city = ref.watch(selectedCityProvider);
  return ref.watch(getFashionHomeFeedUseCaseProvider)(
    governorateId: gov?.id,
    cityId: city?.id,
  );
});

/// Paginated & filter-reactive state for "الأكثر مبيعاً من أشهر الماركات".
class FashionProductsState {
  final List<FashionProduct> items;
  final String? nextCursor;
  final bool hasMore;
  final bool isLoadingMore;

  const FashionProductsState({
    required this.items,
    this.nextCursor,
    this.hasMore = false,
    this.isLoadingMore = false,
  });

  FashionProductsState copyWith({
    List<FashionProduct>? items,
    String? nextCursor,
    bool? hasMore,
    bool? isLoadingMore,
  }) {
    return FashionProductsState(
      items: items ?? this.items,
      nextCursor: nextCursor ?? this.nextCursor,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class FashionProductsNotifier extends AsyncNotifier<FashionProductsState> {
  @override
  FutureOr<FashionProductsState> build() async {
    final filters = ref.watch(fashionFilterProvider);
    final gov = ref.watch(selectedGovernorateProvider);
    final city = ref.watch(selectedCityProvider);

    if (!filters.hasActiveFilters) {
      final homeAsync = ref.watch(fashionHomeFeedProvider);
      final bestSellers = homeAsync.valueOrNull?.bestSellers;
      if (bestSellers != null && bestSellers.isNotEmpty) {
        return FashionProductsState(
          items: bestSellers,
          hasMore: bestSellers.length >= 12,
        );
      }
    }

    final page = await ref.watch(getFashionProductsUseCaseProvider)(
      filters: filters,
      governorateId: gov?.id,
      cityId: city?.id,
      limit: 12,
    );
    return FashionProductsState(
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
      final filters = ref.read(fashionFilterProvider);
      final gov = ref.read(selectedGovernorateProvider);
      final city = ref.read(selectedCityProvider);
      final page = await ref.read(getFashionProductsUseCaseProvider)(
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
        FashionProductsState(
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

final fashionProductsProvider =
    AsyncNotifierProvider<FashionProductsNotifier, FashionProductsState>(
      FashionProductsNotifier.new,
    );
