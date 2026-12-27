import 'package:market_space/core/errors/app_failure.dart';
import 'package:market_space/features/fashion_accessories/data/datasources/fashion_remote_datasource.dart';
import 'package:market_space/features/fashion_accessories/domain/entities/fashion_home_entities.dart';
import 'package:market_space/features/fashion_accessories/domain/repositories/fashion_repository.dart';

/// Repository implementation for Fashion & Accessories with in-memory
/// stale-while-revalidate caching and standardized [AppFailure] error mapping.
class FashionRepositoryImpl implements FashionRepository {
  final FashionRemoteDataSource _remoteDataSource;

  final Map<String, _CacheEntry<FashionHomeFeed>> _homeCache = {};
  static const Duration _homeTtl = Duration(minutes: 3);

  FashionRepositoryImpl(this._remoteDataSource);

  String _locKey(int? governorateId, int? cityId) =>
      'g:${governorateId ?? 0}_c:${cityId ?? 0}';

  @override
  Future<FashionHomeFeed> getHomeFeed({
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
        return FashionHomeFeed(
          banners: cached.data.banners,
          quickFilters: cached.data.quickFilters,
          brands: cached.data.brands,
          categories: cached.data.categories,
          bestSellers: cached.data.bestSellers,
          isFromCache: true,
        );
      }
      throw e is AppFailure
          ? e
          : const ServerFailure(
              userFriendlyMessage:
                  'تعذر تحميل بيانات الأزياء والإكسسوارات. يرجى المحاولة لاحقاً.',
            );
    }
  }

  @override
  Future<FashionProductsPage> getFashionProducts({
    required FashionFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
  }) async {
    try {
      return await _remoteDataSource.fetchFashionProducts(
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
              userFriendlyMessage: 'تعذر تحميل قائمة المنتجات حالياً.',
            );
    }
  }

  @override
  Future<List<VerifiedFashionBrand>> getVerifiedBrands({
    int? governorateId,
    bool forceRefresh = false,
  }) async {
    final feed = await getHomeFeed(
      governorateId: governorateId,
      forceRefresh: forceRefresh,
    );
    return feed.brands;
  }

  @override
  Future<bool> addProductToCart({
    required String listingId,
    int quantity = 1,
    String? selectedSize,
    String? selectedColor,
  }) {
    return _remoteDataSource.addToCart(
      listingId: listingId,
      quantity: quantity,
      selectedSize: selectedSize,
      selectedColor: selectedColor,
    );
  }
}

class _CacheEntry<T> {
  final T data;
  final DateTime savedAt;

  const _CacheEntry(this.data, this.savedAt);

  bool isExpired(Duration ttl) => DateTime.now().difference(savedAt) > ttl;
}
