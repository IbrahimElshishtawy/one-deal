import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/main_hub/data/datasources/main_home_remote_datasource.dart';
import 'package:market_space/features/main_hub/data/repositories/main_home_repository_impl.dart';
import 'package:market_space/features/main_hub/domain/entities/main_home_entities.dart';
import 'package:market_space/features/main_hub/domain/repositories/main_home_repository.dart';
import 'package:market_space/features/main_hub/domain/usecases/main_home_usecases.dart';

/// Remote DataSource provider.
final mainHomeRemoteDataSourceProvider = Provider<MainHomeRemoteDataSource>((
  ref,
) {
  return MainHomeRemoteDataSource(ref.watch(apiClientProvider));
});

/// Repository provider.
final mainHomeRepositoryProvider = Provider<MainHomeRepository>((ref) {
  return MainHomeRepositoryImpl(ref.watch(mainHomeRemoteDataSourceProvider));
});

/// Single-responsibility UseCase providers.
final getMainHomeFeedUseCaseProvider = Provider<GetMainHomeFeedUseCase>((ref) {
  return GetMainHomeFeedUseCase(ref.watch(mainHomeRepositoryProvider));
});

final getLatestGlobalListingsUseCaseProvider =
    Provider<GetLatestGlobalListingsUseCase>((ref) {
      return GetLatestGlobalListingsUseCase(
        ref.watch(mainHomeRepositoryProvider),
      );
    });

final searchGlobalListingsUseCaseProvider =
    Provider<SearchGlobalListingsUseCase>((ref) {
      return SearchGlobalListingsUseCase(ref.watch(mainHomeRepositoryProvider));
    });

/// Active global filter state for the Flagship Main Home.
class GlobalFilterNotifier extends Notifier<GlobalFilterState> {
  @override
  GlobalFilterState build() => const GlobalFilterState();

  void updateFilters(GlobalFilterState next) {
    state = next;
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void clearAll() {
    state = const GlobalFilterState();
  }
}

final globalFilterProvider =
    NotifierProvider<GlobalFilterNotifier, GlobalFilterState>(
      GlobalFilterNotifier.new,
    );

/// Core Main Home Feed provider (banners, 6 sections, verification banner, initial latest listings).
final mainHomeFeedProvider = FutureProvider<MainHomeFeed>((ref) {
  final gov = ref.watch(selectedGovernorateProvider);
  final city = ref.watch(selectedCityProvider);
  return ref.watch(getMainHomeFeedUseCaseProvider)(
    governorateId: gov?.id,
    cityId: city?.id,
  );
});

/// Paginated & filter-reactive state for "أحدث الإعلانات".
class GlobalListingsState {
  final List<GlobalListingItem> items;
  final String? nextCursor;
  final bool hasMore;
  final bool isLoadingMore;

  const GlobalListingsState({
    required this.items,
    this.nextCursor,
    this.hasMore = false,
    this.isLoadingMore = false,
  });

  GlobalListingsState copyWith({
    List<GlobalListingItem>? items,
    String? nextCursor,
    bool? hasMore,
    bool? isLoadingMore,
  }) {
    return GlobalListingsState(
      items: items ?? this.items,
      nextCursor: nextCursor ?? this.nextCursor,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class GlobalListingsNotifier extends AsyncNotifier<GlobalListingsState> {
  @override
  FutureOr<GlobalListingsState> build() async {
    final filters = ref.watch(globalFilterProvider);
    final gov = ref.watch(selectedGovernorateProvider);
    final city = ref.watch(selectedCityProvider);

    if (!filters.hasActiveFilters) {
      final homeAsync = ref.watch(mainHomeFeedProvider);
      final latest = homeAsync.valueOrNull?.latestListings;
      if (latest != null && latest.isNotEmpty) {
        return GlobalListingsState(
          items: latest,
          hasMore: latest.length >= 12,
        );
      }
    }

    final page = await ref.watch(getLatestGlobalListingsUseCaseProvider)(
      filters: filters,
      governorateId: gov?.id,
      cityId: city?.id,
      limit: 12,
    );
    return GlobalListingsState(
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
      final filters = ref.read(globalFilterProvider);
      final gov = ref.read(selectedGovernorateProvider);
      final city = ref.read(selectedCityProvider);
      final page = await ref.read(getLatestGlobalListingsUseCaseProvider)(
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
        GlobalListingsState(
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

final globalListingsProvider =
    AsyncNotifierProvider<GlobalListingsNotifier, GlobalListingsState>(
      GlobalListingsNotifier.new,
    );
