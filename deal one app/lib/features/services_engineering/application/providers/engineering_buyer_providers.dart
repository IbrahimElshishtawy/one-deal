import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/services_engineering/data/datasources/engineering_buyer_remote_datasource.dart';
import 'package:market_space/features/services_engineering/data/repositories/engineering_buyer_repository_impl.dart';
import 'package:market_space/features/services_engineering/domain/entities/engineering_buyer_entities.dart';
import 'package:market_space/features/services_engineering/domain/repositories/engineering_buyer_repository.dart';

final engineeringBuyerRemoteDataSourceProvider =
    Provider<EngineeringBuyerRemoteDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return EngineeringBuyerRemoteDataSource(apiClient);
});

final engineeringBuyerRepositoryProvider =
    Provider<EngineeringBuyerRepository>((ref) {
  final remote = ref.watch(engineeringBuyerRemoteDataSourceProvider);
  return EngineeringBuyerRepositoryImpl(remote);
});

final engineeringSavedLocationsProvider =
    FutureProvider.autoDispose<List<EngineeringSavedLocationEntity>>((ref) {
  return ref.watch(engineeringBuyerRepositoryProvider).listSavedLocations();
});

final engineeringFavoritesProvider = FutureProvider.autoDispose
    .family<List<EngineeringFavoriteItemEntity>, EngineeringFavoritesTab>(
  (ref, tab) {
    return ref.watch(engineeringBuyerRepositoryProvider).listFavorites(
          tab: tab,
        );
  },
);
