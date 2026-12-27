import 'package:market_space/core/errors/app_failure.dart';
import 'package:market_space/features/cars_maintenance/data/datasources/automotive_remote_datasource.dart';
import 'package:market_space/features/cars_maintenance/domain/entities/automotive_home_entities.dart';
import 'package:market_space/features/cars_maintenance/domain/repositories/automotive_repository.dart';

/// Repository implementation for Cars & Maintenance with in-memory
/// stale-while-revalidate caching and standardized [AppFailure] error mapping.
class AutomotiveRepositoryImpl implements AutomotiveRepository {
  final AutomotiveRemoteDataSource _remoteDataSource;

  final Map<String, _CacheEntry<AutomotiveHomeFeed>> _homeCache = {};
  static const Duration _homeTtl = Duration(minutes: 3);

  AutomotiveRepositoryImpl(this._remoteDataSource);

  String _locKey(int? governorateId, int? cityId) =>
      'g:${governorateId ?? 0}_c:${cityId ?? 0}';

  @override
  Future<AutomotiveHomeFeed> getHomeFeed({
    int? governorateId,
    int? cityId,
    bool forceRefresh = false,
  }) async {
    final key = _locKey(governorateId, cityId);
    final cached = _homeCache[key];

    if (!forceRefresh && cached != null && !cached.isExpired(_homeTtl)) {
      return cached.data;
    }

    try {
      final fresh = await _remoteDataSource.fetchHomeFeed(
        governorateId: governorateId,
        cityId: cityId,
      );
      _homeCache[key] = _CacheEntry(fresh, DateTime.now());
      return fresh;
    } catch (e) {
      if (cached != null) {
        return AutomotiveHomeFeed(
          banners: cached.data.banners,
          sosOptions: cached.data.sosOptions,
          brands: cached.data.brands,
          categories: cached.data.categories,
          recentCars: cached.data.recentCars,
          isFromCache: true,
        );
      }
      throw e is AppFailure
          ? e
          : const ServerFailure(
              userFriendlyMessage:
                  'تعذر تحميل بيانات السيارات والصيانة. يرجى المحاولة لاحقاً.',
            );
    }
  }

  @override
  Future<AutomotiveListingsPage> getCarListings({
    required AutomotiveFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
  }) async {
    try {
      return await _remoteDataSource.fetchCarListings(
        filters: filters,
        governorateId: governorateId,
        cityId: cityId,
        cursor: cursor,
        limit: limit,
      );
    } catch (e) {
      throw e is AppFailure
          ? e
          : const ServerFailure(
              userFriendlyMessage: 'تعذر تحميل قائمة السيارات حالياً.',
            );
    }
  }

  @override
  Future<List<CarBrand>> getBrands({bool forceRefresh = false}) async {
    return AutomotiveRemoteDataSource.defaultBrands;
  }

  @override
  Future<SosDispatchResult> requestSosEmergency({
    required SosServiceType serviceType,
    required String phoneNumber,
    String? notes,
    double? latitude,
    double? longitude,
    int? governorateId,
  }) async {
    return _remoteDataSource.postSosEmergency(
      serviceType: serviceType,
      phoneNumber: phoneNumber,
      notes: notes,
      latitude: latitude,
      longitude: longitude,
      governorateId: governorateId,
    );
  }
}

class _CacheEntry<T> {
  final T data;
  final DateTime savedAt;

  const _CacheEntry(this.data, this.savedAt);

  bool isExpired(Duration ttl) => DateTime.now().difference(savedAt) > ttl;
}
