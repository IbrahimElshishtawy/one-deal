import 'package:market_space/core/errors/app_failure.dart';
import 'package:market_space/features/construction_electrical/data/datasources/building_materials_remote_datasource.dart';
import 'package:market_space/features/construction_electrical/domain/entities/materials_home_entities.dart';
import 'package:market_space/features/construction_electrical/domain/repositories/building_materials_repository.dart';

/// Repository implementation with in-memory stale-while-revalidate cache
/// and standardized [AppFailure] error mapping.
class BuildingMaterialsRepositoryImpl implements BuildingMaterialsRepository {
  final BuildingMaterialsRemoteDataSource _remoteDataSource;

  final Map<String, _CacheEntry<MaterialsHomeFeed>> _homeFeedCache = {};
  final Map<String, _CacheEntry<List<MarketPriceTickerItem>>> _pricesCache = {};

  static const Duration _homeTtl = Duration(minutes: 3);
  static const Duration _pricesTtl = Duration(minutes: 5);

  BuildingMaterialsRepositoryImpl(this._remoteDataSource);

  String _locKey(int? governorateId, int? cityId) =>
      'g:${governorateId ?? 0}_c:${cityId ?? 0}';

  @override
  Future<MaterialsHomeFeed> getHomeFeed({
    int? governorateId,
    int? cityId,
    bool forceRefresh = false,
  }) async {
    final key = _locKey(governorateId, cityId);
    final cached = _homeFeedCache[key];

    if (!forceRefresh && cached != null && !cached.isExpired(_homeTtl)) {
      return cached.data;
    }

    try {
      final fresh = await _remoteDataSource.fetchHomeFeed(
        governorateId: governorateId,
        cityId: cityId,
      );
      _homeFeedCache[key] = _CacheEntry(fresh, DateTime.now());
      return fresh;
    } catch (e) {
      if (cached != null) {
        return MaterialsHomeFeed(
          banners: cached.data.banners,
          categories: cached.data.categories,
          suppliers: cached.data.suppliers,
          mostRequested: cached.data.mostRequested,
          isFromCache: true,
        );
      }
      throw e is AppFailure
          ? e
          : const ServerFailure(
              userFriendlyMessage: 'تعذر تحميل بيانات مواد البناء. يرجى المحاولة لاحقاً.',
            );
    }
  }

  @override
  Future<MaterialsPageResult> getMaterials({
    required MaterialsFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
  }) async {
    try {
      return await _remoteDataSource.fetchMaterials(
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
              userFriendlyMessage: 'تعذر تحميل بيانات مواد البناء. يرجى المحاولة لاحقاً.',
            );
    }
  }

  @override
  Future<List<MarketPriceTickerItem>> getMarketPrices({
    int? governorateId,
    bool forceRefresh = false,
  }) async {
    final key = 'g:${governorateId ?? 0}';
    final cached = _pricesCache[key];
    if (!forceRefresh && cached != null && !cached.isExpired(_pricesTtl)) {
      return cached.data;
    }

    final fresh = await _remoteDataSource.fetchMarketPrices(
      governorateId: governorateId,
    );
    _pricesCache[key] = _CacheEntry(fresh, DateTime.now());
    return fresh;
  }

  @override
  Future<List<VerifiedSupplier>> getVerifiedSuppliers({
    int? governorateId,
    bool forceRefresh = false,
  }) async {
    final feed = await getHomeFeed(
      governorateId: governorateId,
      forceRefresh: forceRefresh,
    );
    return feed.suppliers;
  }
}

class _CacheEntry<T> {
  final T data;
  final DateTime savedAt;

  const _CacheEntry(this.data, this.savedAt);

  bool isExpired(Duration ttl) => DateTime.now().difference(savedAt) > ttl;
}
