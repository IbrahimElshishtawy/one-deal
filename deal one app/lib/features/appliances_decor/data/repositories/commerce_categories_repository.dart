import 'dart:convert';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/features/appliances_decor/domain/models/commerce_category_models.dart';

abstract class CommerceCategoriesRepository {
  Future<List<CommerceCategoryNode>> getCategoryTree({
    String? countryCode,
    bool forceRefresh = false,
  });

  Future<List<HomeShowcaseSection>> getHomeShowcaseSections({
    String? countryCode,
    bool forceRefresh = false,
  });

  Future<CategoryProductsPageResponse> getCategoryProducts(
    String categoryIdOrSlug, {
    required CategoryProductsFilterState filter,
    int page = 1,
    int limit = 20,
  });
}

class CommerceCategoriesRepositoryImpl implements CommerceCategoriesRepository {
  final ApiClient _api;
  List<CommerceCategoryNode>? _cachedTree;
  DateTime? _treeCachedAt;
  List<HomeShowcaseSection>? _cachedHomeSections;
  DateTime? _homeSectionsCachedAt;

  static const _cacheTtl = Duration(minutes: 5);

  CommerceCategoriesRepositoryImpl(this._api);

  dynamic _unwrap(dynamic raw) {
    if (raw is Map<String, dynamic> && raw.containsKey('data')) {
      return raw['data'];
    }
    return raw;
  }

  @override
  Future<List<CommerceCategoryNode>> getCategoryTree({
    String? countryCode,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh &&
        countryCode == null &&
        _cachedTree != null &&
        _treeCachedAt != null &&
        DateTime.now().difference(_treeCachedAt!) < _cacheTtl) {
      return _cachedTree!;
    }

    final res = await _api.get<dynamic>(
      ApiEndpoints.categoriesTree,
      queryParameters: countryCode != null ? {'countryCode': countryCode} : null,
    );
    final data = _unwrap(res.data);
    final list = (data is List ? data : const [])
        .whereType<Map<String, dynamic>>()
        .map(CommerceCategoryNode.fromJson)
        .toList();

    if (countryCode == null) {
      _cachedTree = list;
      _treeCachedAt = DateTime.now();
    }
    return list;
  }

  @override
  Future<List<HomeShowcaseSection>> getHomeShowcaseSections({
    String? countryCode,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh &&
        countryCode == null &&
        _cachedHomeSections != null &&
        _homeSectionsCachedAt != null &&
        DateTime.now().difference(_homeSectionsCachedAt!) < _cacheTtl) {
      return _cachedHomeSections!;
    }

    final res = await _api.get<dynamic>(
      ApiEndpoints.categoriesHomeSections,
      queryParameters: countryCode != null ? {'countryCode': countryCode} : null,
    );
    final data = _unwrap(res.data);
    final list = (data is List ? data : const [])
        .whereType<Map<String, dynamic>>()
        .map(HomeShowcaseSection.fromJson)
        .toList();

    if (countryCode == null) {
      _cachedHomeSections = list;
      _homeSectionsCachedAt = DateTime.now();
    }
    return list;
  }

  @override
  Future<CategoryProductsPageResponse> getCategoryProducts(
    String categoryIdOrSlug, {
    required CategoryProductsFilterState filter,
    int page = 1,
    int limit = 20,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'limit': limit,
      'sort': filter.sort,
      if (filter.searchQuery.trim().isNotEmpty) 'q': filter.searchQuery.trim(),
      if (filter.minPrice != null) 'minPrice': filter.minPrice,
      if (filter.maxPrice != null) 'maxPrice': filter.maxPrice,
      if (filter.condition != null && filter.condition!.isNotEmpty)
        'condition': filter.condition,
      if (filter.attributes.isNotEmpty)
        'attributes': jsonEncode(filter.attributes),
    };

    final res = await _api.get<dynamic>(
      ApiEndpoints.categoryProducts(categoryIdOrSlug),
      queryParameters: params,
    );
    final data = _unwrap(res.data);
    return CategoryProductsPageResponse.fromJson(
      data is Map<String, dynamic> ? data : const {},
    );
  }
}
