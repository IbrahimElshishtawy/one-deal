import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/features/filters/domain/models/filter_models.dart';

class _CacheEntry {
  final PublishedFilterConfigModel config;
  final DateTime fetchedAt;

  const _CacheEntry(this.config, this.fetchedAt);
}

class FiltersRepository {
  final ApiClient apiClient;
  final Map<String, _CacheEntry> _cache = {};
  static const Duration _ttl = Duration(minutes: 5);

  FiltersRepository({required this.apiClient});

  void clearCache() => _cache.clear();

  Future<PublishedFilterConfigModel> getPublishedConfig({
    String? categoryId,
    String? categorySlug,
    String? subcategoryId,
    String? subcategorySlug,
    bool forceRefresh = false,
  }) async {
    final cacheKey =
        '${categoryId ?? ''}|${categorySlug ?? ''}|${subcategoryId ?? ''}|${subcategorySlug ?? ''}';
    if (!forceRefresh) {
      final cached = _cache[cacheKey];
      if (cached != null && DateTime.now().difference(cached.fetchedAt) < _ttl) {
        return cached.config;
      }
    }

    final queryParams = <String, dynamic>{};
    if (categoryId != null && categoryId.isNotEmpty) {
      queryParams['categoryId'] = categoryId;
    }
    if (categorySlug != null && categorySlug.isNotEmpty) {
      queryParams['categorySlug'] = categorySlug;
    }
    if (subcategoryId != null && subcategoryId.isNotEmpty) {
      queryParams['subcategoryId'] = subcategoryId;
    }
    if (subcategorySlug != null && subcategorySlug.isNotEmpty) {
      queryParams['subcategorySlug'] = subcategorySlug;
    }

    final response = await apiClient.get(
      ApiEndpoints.filtersConfig,
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );

    final raw = response.data;
    final map = raw is Map<String, dynamic>
        ? (raw['data'] is Map<String, dynamic>
            ? raw['data'] as Map<String, dynamic>
            : raw)
        : <String, dynamic>{};

    final parsed = PublishedFilterConfigModel.fromJson(map);
    _cache[cacheKey] = _CacheEntry(parsed, DateTime.now());
    return parsed;
  }

  Future<List<SavedSearchModel>> listSavedSearches() async {
    final response = await apiClient.get(ApiEndpoints.savedSearches);
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map<String, dynamic> && raw['data'] is List
            ? raw['data'] as List
            : const []);
    return list
        .whereType<Map<String, dynamic>>()
        .map(SavedSearchModel.fromJson)
        .toList();
  }

  Future<SavedSearchModel> createSavedSearch({
    required String name,
    String? categoryId,
    String? subcategoryId,
    String? queryText,
    Map<String, dynamic>? filters,
    String? sortBy,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.savedSearches,
      data: {
        'name': name,
        'categoryId': ?categoryId,
        'subcategoryId': ?subcategoryId,
        if (queryText != null && queryText.isNotEmpty) 'queryText': queryText,
        'filters': filters ?? const {},
        'sortBy': ?sortBy,
      },
    );
    final raw = response.data;
    final map = raw is Map<String, dynamic>
        ? (raw['data'] is Map<String, dynamic>
            ? raw['data'] as Map<String, dynamic>
            : raw)
        : <String, dynamic>{};
    return SavedSearchModel.fromJson(map);
  }

  Future<void> deleteSavedSearch(String id) async {
    await apiClient.delete(ApiEndpoints.savedSearchById(id));
  }
}
