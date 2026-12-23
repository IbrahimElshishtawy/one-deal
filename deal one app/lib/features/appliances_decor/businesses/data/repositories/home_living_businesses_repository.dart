import 'package:market_space/core/network/api_client.dart';
import '../../domain/models/home_living_business.dart';

class HomeLivingBusinessesRepository {
  final ApiClient _apiClient;

  HomeLivingBusinessesRepository(this._apiClient);

  Future<List<HomeLivingBusinessSummary>> listBusinesses({
    String? q,
    String? city,
    bool verifiedOnly = false,
    int page = 1,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      '/marketplace/electronics-decor/businesses',
      queryParameters: {
        if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
        if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
        if (verifiedOnly) 'verifiedOnly': 'true',
        'page': page,
        'limit': limit,
      },
    );
    final raw = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : const <String, dynamic>{};
    final data = raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : raw;
    final items = data['items'] as List? ?? const [];
    return items
        .whereType<Map>()
        .map((e) => HomeLivingBusinessSummary.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<HomeLivingBusinessDetail> getBusinessProfile(String businessId) async {
    final response = await _apiClient.get(
      '/marketplace/electronics-decor/businesses/$businessId',
    );
    final raw = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : const <String, dynamic>{};
    final data = raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : raw;
    return HomeLivingBusinessDetail.fromJson(data);
  }
}
