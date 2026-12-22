import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/features/appliances_decor/pre_owned/domain/models/pre_owned_product_model.dart';

class PreOwnedRepository {
  final ApiClient _apiClient;

  const PreOwnedRepository(this._apiClient);

  Future<List<PreOwnedProductModel>> fetchPreOwnedProducts({
    int limit = 8,
  }) async {
    final response = await _apiClient.get<dynamic>(
      '/marketplace/electronics-decor/pre-owned',
      queryParameters: {'limit': limit},
    );
    final raw = response.data;
    final payload = raw is Map<String, dynamic>
        ? (raw['data'] is Map<String, dynamic>
              ? raw['data'] as Map<String, dynamic>
              : raw)
        : const <String, dynamic>{};
    final items = (payload['items'] as List<dynamic>?) ?? const [];

    return items
        .whereType<Map<String, dynamic>>()
        .map(PreOwnedProductModel.fromJson)
        .toList();
  }
}
