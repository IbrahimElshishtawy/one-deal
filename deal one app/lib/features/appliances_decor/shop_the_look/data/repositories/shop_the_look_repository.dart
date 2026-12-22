import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/features/appliances_decor/shop_the_look/domain/models/look_design_model.dart';

class ShopTheLookRepository {
  final ApiClient _apiClient;

  const ShopTheLookRepository(this._apiClient);

  Future<List<LookDesignModel>> fetchPublishedLooks({
    String? roomSlug,
    int limit = 6,
  }) async {
    final response = await _apiClient.get<dynamic>(
      '/marketplace/electronics-decor/looks',
      queryParameters: {
        'limit': limit,
        if (roomSlug != null && roomSlug.isNotEmpty) 'roomSlug': roomSlug,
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
        .map(LookDesignModel.fromJson)
        .toList();
  }
}
