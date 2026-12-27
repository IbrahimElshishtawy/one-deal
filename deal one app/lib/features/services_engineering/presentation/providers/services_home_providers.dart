import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/services_engineering/data/datasources/home_services_remote_datasource.dart';
import 'package:market_space/features/services_engineering/data/repositories/home_services_repository_impl.dart';
import 'package:market_space/features/services_engineering/domain/entities/services_home_entities.dart';
import 'package:market_space/features/services_engineering/domain/repositories/home_services_repository.dart';
import 'package:market_space/features/services_engineering/domain/usecases/home_services_usecases.dart';

/// Remote DataSource provider.
final homeServicesRemoteDataSourceProvider =
    Provider<HomeServicesRemoteDataSource>((ref) {
      return HomeServicesRemoteDataSource(ref.watch(apiClientProvider));
    });

/// Repository provider.
final homeServicesRepositoryProvider = Provider<HomeServicesRepository>((ref) {
  return HomeServicesRepositoryImpl(
    ref.watch(homeServicesRemoteDataSourceProvider),
  );
});

/// Single-responsibility UseCase providers.
final getServicesHomeFeedUseCaseProvider =
    Provider<GetServicesHomeFeedUseCase>((ref) {
      return GetServicesHomeFeedUseCase(
        ref.watch(homeServicesRepositoryProvider),
      );
    });

final getServicesListUseCaseProvider = Provider<GetServicesListUseCase>((ref) {
  return GetServicesListUseCase(ref.watch(homeServicesRepositoryProvider));
});

final getVerifiedProvidersUseCaseProvider =
    Provider<GetVerifiedProvidersUseCase>((ref) {
      return GetVerifiedProvidersUseCase(
        ref.watch(homeServicesRepositoryProvider),
      );
    });

final requestUrgentServiceUseCaseProvider =
    Provider<RequestUrgentServiceUseCase>((ref) {
      return RequestUrgentServiceUseCase(
        ref.watch(homeServicesRepositoryProvider),
      );
    });

/// Active filter state for Home Services discovery.
class ServicesFilterNotifier extends Notifier<ServicesFilterState> {
  @override
  ServicesFilterState build() => const ServicesFilterState();

  void updateFilters(ServicesFilterState next) {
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
    state = const ServicesFilterState();
  }
}

final servicesFilterProvider =
    NotifierProvider<ServicesFilterNotifier, ServicesFilterState>(
      ServicesFilterNotifier.new,
    );

/// Core Home Feed provider (banners, urgent options, providers, categories, popular services).
final servicesHomeFeedProvider = FutureProvider<ServicesHomeFeed>((ref) {
  final gov = ref.watch(selectedGovernorateProvider);
  final city = ref.watch(selectedCityProvider);
  return ref.watch(getServicesHomeFeedUseCaseProvider)(
    governorateId: gov?.id,
    cityId: city?.id,
  );
});

/// Paginated & filter-reactive state for "الخدمات الأكثر طلباً".
class ServicesListState {
  final List<ServiceItem> items;
  final String? nextCursor;
  final bool hasMore;
  final bool isLoadingMore;

  const ServicesListState({
    required this.items,
    this.nextCursor,
    this.hasMore = false,
    this.isLoadingMore = false,
  });

  ServicesListState copyWith({
    List<ServiceItem>? items,
    String? nextCursor,
    bool? hasMore,
    bool? isLoadingMore,
  }) {
    return ServicesListState(
      items: items ?? this.items,
      nextCursor: nextCursor ?? this.nextCursor,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

class ServicesListNotifier extends AsyncNotifier<ServicesListState> {
  @override
  FutureOr<ServicesListState> build() async {
    final filters = ref.watch(servicesFilterProvider);
    final gov = ref.watch(selectedGovernorateProvider);
    final city = ref.watch(selectedCityProvider);

    if (!filters.hasActiveFilters) {
      final homeAsync = ref.watch(servicesHomeFeedProvider);
      final popular = homeAsync.valueOrNull?.popularServices;
      if (popular != null && popular.isNotEmpty) {
        return ServicesListState(
          items: popular,
          hasMore: popular.length >= 12,
        );
      }
    }

    final page = await ref.watch(getServicesListUseCaseProvider)(
      filters: filters,
      governorateId: gov?.id,
      cityId: city?.id,
      limit: 12,
    );
    return ServicesListState(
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
      final filters = ref.read(servicesFilterProvider);
      final gov = ref.read(selectedGovernorateProvider);
      final city = ref.read(selectedCityProvider);
      final page = await ref.read(getServicesListUseCaseProvider)(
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
        ServicesListState(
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

final servicesListProvider =
    AsyncNotifierProvider<ServicesListNotifier, ServicesListState>(
      ServicesListNotifier.new,
    );
