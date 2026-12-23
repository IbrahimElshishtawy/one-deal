import 'package:market_space/core/network/api_client.dart';

class HomeLivingFinancingRepository {
  final ApiClient _apiClient;

  HomeLivingFinancingRepository(this._apiClient);

  Future<Map<String, dynamic>> createRequest({
    required String contextType,
    required String contextId,
    String? businessId,
    required double requestedAmount,
    int tenorMonths = 12,
    required bool consentAccepted,
    bool submitImmediately = true,
    String? notes,
  }) async {
    final res = await _apiClient.post(
      '/marketplace/electronics-decor/financing',
      data: {
        'contextType': contextType,
        'contextId': contextId,
        'businessId': ?businessId,
        'requestedAmount': requestedAmount,
        'tenorMonths': tenorMonths,
        'consentAccepted': consentAccepted,
        'submitImmediately': submitImmediately,
        'notes': ?notes,
      },
    );
    final raw = res.data is Map
        ? Map<String, dynamic>.from(res.data as Map)
        : const <String, dynamic>{};
    return raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : raw;
  }

  Future<List<Map<String, dynamic>>> listMyRequests() async {
    final res = await _apiClient.get('/marketplace/electronics-decor/financing');
    final raw = res.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['data'] is List ? raw['data'] as List : const []);
    return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> cancelRequest(String requestId, {String? reason}) async {
    await _apiClient.patch(
      '/marketplace/electronics-decor/financing/$requestId/cancel',
      data: {'reason': ?reason},
    );
  }
}
