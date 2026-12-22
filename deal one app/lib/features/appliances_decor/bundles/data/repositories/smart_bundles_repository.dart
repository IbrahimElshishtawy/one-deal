import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/features/appliances_decor/bundles/domain/models/smart_bundle_model.dart';

class SmartBundlesRepository {
  final ApiClient _apiClient;

  const SmartBundlesRepository(this._apiClient);

  Future<List<SmartBundleModel>> fetchPublishedBundles({
    String? roomSlug,
    double? maxBudget,
    int limit = 6,
  }) async {
    final response = await _apiClient.get<dynamic>(
      '/marketplace/electronics-decor/bundles',
      queryParameters: {
        'limit': limit,
        if (roomSlug != null && roomSlug.isNotEmpty) 'roomSlug': roomSlug,
        'maxBudget': ?maxBudget,
      },
    );
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map<String, dynamic> && raw['data'] is List
              ? raw['data'] as List
              : const <dynamic>[]);

    return list
        .whereType<Map<String, dynamic>>()
        .map(SmartBundleModel.fromJson)
        .toList();
  }
}
