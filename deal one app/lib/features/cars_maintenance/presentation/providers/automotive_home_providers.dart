import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/cars_maintenance/data/datasources/automotive_remote_datasource.dart';
import 'package:market_space/features/cars_maintenance/data/repositories/automotive_repository_impl.dart';
import 'package:market_space/features/cars_maintenance/domain/entities/automotive_home_entities.dart';
import 'package:market_space/features/cars_maintenance/domain/repositories/automotive_repository.dart';
import 'package:market_space/features/cars_maintenance/domain/usecases/automotive_usecases.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';

/// Remote DataSource provider.
final automotiveRemoteDataSourceProvider =
    Provider<AutomotiveRemoteDataSource>((ref) {
      return AutomotiveRemoteDataSource(ref.watch(apiClientProvider));
    });

/// Repository provider.
final automotiveRepositoryProvider = Provider<AutomotiveRepository>((ref) {
  return AutomotiveRepositoryImpl(
    ref.watch(automotiveRemoteDataSourceProvider),
  );
});

/// Single-responsibility UseCase providers.
final getAutomotiveHomeFeedUseCaseProvider =
    Provider<GetAutomotiveHomeFeedUseCase>((ref) {
      return GetAutomotiveHomeFeedUseCase(
        ref.watch(automotiveRepositoryProvider),
      );
    });

final getCarListingsUseCaseProvider = Provider<GetCarListingsUseCase>((ref) {
  return GetCarListingsUseCase(ref.watch(automotiveRepositoryProvider));
});

final getBrandsUseCaseProvider = Provider<GetBrandsUseCase>((ref) {
  return GetBrandsUseCase(ref.watch(automotiveRepositoryProvider));
});

final requestSosEmergencyUseCaseProvider =
    Provider<RequestSosEmergencyUseCase>((ref) {
      return RequestSosEmergencyUseCase(
        ref.watch(automotiveRepositoryProvider),
      );
    });

/// Active filter state for Cars & Maintenance Home.
class AutomotiveFilterNotifier extends Notifier<AutomotiveFilterState> {
  @override
  AutomotiveFilterState build() => const AutomotiveFilterState();

  void updateFilters(AutomotiveFilterState next) {
    state = next;
  }

  void setBrand(String? brandSlug) {
    if (brandSlug == null || state.brandSlug == brandSlug) {
      state = state.copyWith(clearBrand: true);
    } else {
      state = state.copyWith(brandSlug: brandSlug);
    }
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
    state = const AutomotiveFilterState();
  }
}

final automotiveFilterProvider =
    NotifierProvider<AutomotiveFilterNotifier, AutomotiveFilterState>(
      AutomotiveFilterNotifier.new,
    );

/// Core Home Feed provider (banners, SOS options, brands, categories, recent cars).
final automotiveHomeFeedProvider = FutureProvider<AutomotiveHomeFeed>((ref) {
  final gov = ref.watch(selectedGovernorateProvider);
  final city = ref.watch(selectedCityProvider);
  return ref.watch(getAutomotiveHomeFeedUseCaseProvider)(
    governorateId: gov?.id,
    cityId: city?.id,
  );
});

/// Paginated & filter-reactive state for "أحدث السيارات المعروضة".
class AutomotiveListingsState {
  final List<CarListing> items;
  final String? nextCursor;
  final bool hasMore;
  final bool isLoadingMore;

  const AutomotiveListingsState({
    required this.items,
    this.nextCursor,
    this.hasMore = false,
    this.isLoadingMore = false,
  });

  AutomotiveListingsState copyWith({
    List<CarListing>? items,
    String? nextCursor,
    bool? hasMore,
    bool? isLoadingMore,
  }) {
    return AutomotiveListingsState(
      items: items ?? this.items,
      nextCursor: nextCursor ?? this.nextCursor,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class AutomotiveListingsNotifier
    extends AsyncNotifier<AutomotiveListingsState> {
  @override
  FutureOr<AutomotiveListingsState> build() async {
    final filters = ref.watch(automotiveFilterProvider);
    final gov = ref.watch(selectedGovernorateProvider);
    final city = ref.watch(selectedCityProvider);

    if (!filters.hasActiveFilters) {
      final homeAsync = ref.watch(automotiveHomeFeedProvider);
      final recentCars = homeAsync.valueOrNull?.recentCars;
      if (recentCars != null && recentCars.isNotEmpty) {
        return AutomotiveListingsState(
          items: recentCars,
          hasMore: recentCars.length >= 12,
        );
      }
    }

    final page = await ref.watch(getCarListingsUseCaseProvider)(
      filters: filters,
      governorateId: gov?.id,
      cityId: city?.id,
      limit: 12,
    );
    return AutomotiveListingsState(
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
      final filters = ref.read(automotiveFilterProvider);
      final gov = ref.read(selectedGovernorateProvider);
      final city = ref.read(selectedCityProvider);
      final page = await ref.read(getCarListingsUseCaseProvider)(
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
        AutomotiveListingsState(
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

final automotiveListingsProvider =
    AsyncNotifierProvider<AutomotiveListingsNotifier, AutomotiveListingsState>(
      AutomotiveListingsNotifier.new,
    );
