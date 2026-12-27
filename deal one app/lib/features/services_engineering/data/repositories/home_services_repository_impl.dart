import 'package:market_space/core/errors/app_failure.dart';
import 'package:market_space/features/services_engineering/data/datasources/home_services_remote_datasource.dart';
import 'package:market_space/features/services_engineering/domain/entities/services_home_entities.dart';
import 'package:market_space/features/services_engineering/domain/repositories/home_services_repository.dart';

/// Repository implementation for Home Services & Maintenance with
/// in-memory stale-while-revalidate caching and standardized [AppFailure] mapping.
class HomeServicesRepositoryImpl implements HomeServicesRepository {
  final HomeServicesRemoteDataSource _remoteDataSource;

  final Map<String, _CacheEntry<ServicesHomeFeed>> _homeCache = {};
  static const Duration _homeTtl = Duration(minutes: 3);

  HomeServicesRepositoryImpl(this._remoteDataSource);

  String _locKey(int? governorateId, int? cityId) =>
      'g:${governorateId ?? 0}_c:${cityId ?? 0}';

  @override
  Future<ServicesHomeFeed> getHomeFeed({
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
        return ServicesHomeFeed(
          banners: cached.data.banners,
          urgentOptions: cached.data.urgentOptions,
          providers: cached.data.providers,
          categories: cached.data.categories,
          popularServices: cached.data.popularServices,
          isFromCache: true,
        );
      }
      throw e is AppFailure
          ? e
          : const ServerFailure(
              userFriendlyMessage:
                  'تعذر تحميل بيانات الخدمات والصيانة. يرجى المحاولة لاحقاً.',
            );
    }
  }

  @override
  Future<ServicesPageResult> getServicesList({
    required ServicesFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
  }) async {
    try {
      return await _remoteDataSource.fetchServicesList(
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
              userFriendlyMessage: 'تعذر تحميل قائمة الخدمات حالياً.',
            );
    }
  }

  @override
  Future<List<VerifiedServiceProvider>> getVerifiedProviders({
    int? governorateId,
    bool forceRefresh = false,
  }) async {
    final feed = await getHomeFeed(
      governorateId: governorateId,
      forceRefresh: forceRefresh,
    );
    return feed.providers;
  }

  @override
  Future<UrgentServiceBookingResult> requestUrgentService({
    required UrgentServiceType type,
    required String phoneNumber,
    String? addressNotes,
    int? governorateId,
  }) async {
    return _remoteDataSource.postUrgentService(
      type: type,
      phoneNumber: phoneNumber,
      addressNotes: addressNotes,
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
