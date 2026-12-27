import 'package:market_space/core/errors/app_failure.dart';
import 'package:market_space/features/main_hub/data/datasources/main_home_remote_datasource.dart';
import 'package:market_space/features/main_hub/domain/entities/main_home_entities.dart';
import 'package:market_space/features/main_hub/domain/repositories/main_home_repository.dart';

/// Repository implementation for the Flagship Main Home Screen with
/// in-memory stale-while-revalidate caching and standardized [AppFailure] mapping.
class MainHomeRepositoryImpl implements MainHomeRepository {
  final MainHomeRemoteDataSource _remoteDataSource;

  final Map<String, _CacheEntry<MainHomeFeed>> _homeCache = {};
  static const Duration _homeTtl = Duration(minutes: 3);

  MainHomeRepositoryImpl(this._remoteDataSource);

  String _locKey(int? governorateId, int? cityId) =>
      'g:${governorateId ?? 0}_c:${cityId ?? 0}';

  @override
  Future<MainHomeFeed> getMainHomeFeed({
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
      final fresh = await _remoteDataSource.fetchMainHomeFeed(
        governorateId: governorateId,
        cityId: cityId,
      );
      _homeCache[key] = _CacheEntry(fresh, DateTime.now());
      return fresh;
    } catch (e) {
      if (cached != null) {
        return MainHomeFeed(
          banners: cached.data.banners,
          sections: cached.data.sections,
          verificationBanner: cached.data.verificationBanner,
          latestListings: cached.data.latestListings,
          isFromCache: true,
        );
      }
      throw e is AppFailure
          ? e
          : const ServerFailure(
              userFriendlyMessage:
                  'تعذر تحميل الصفحة الرئيسية. يرجى المحاولة لاحقاً.',
            );
    }
  }

  @override
  Future<GlobalListingsPage> getLatestGlobalListings({
    required GlobalFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
  }) async {
    try {
      return await _remoteDataSource.fetchGlobalListings(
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
              userFriendlyMessage: 'تعذر تحميل أحدث الإعلانات حالياً.',
            );
    }
  }

  @override
  Future<GlobalListingsPage> searchGlobalListings({
    required String query,
    String? sectionSlug,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
  }) {
    return getLatestGlobalListings(
      filters: GlobalFilterState(
        searchQuery: query,
        sectionSlug: sectionSlug,
      ),
      governorateId: governorateId,
      cityId: cityId,
      cursor: cursor,
      limit: limit,
    );
  }
}

class _CacheEntry<T> {
  final T data;
  final DateTime savedAt;

  const _CacheEntry(this.data, this.savedAt);

  bool isExpired(Duration ttl) => DateTime.now().difference(savedAt) > ttl;
}
