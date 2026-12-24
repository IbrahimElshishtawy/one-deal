import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/providers/core_providers.dart';

class HomeLivingCentersRepository {
  final ApiClient _apiClient;

  HomeLivingCentersRepository(this._apiClient);

  Future<Map<String, dynamic>> getBuyerSummary() async {
    final res = await _apiClient.get(
      '/marketplace/electronics-decor/buyer-center/summary',
    );
    final raw = res.data is Map
        ? Map<String, dynamic>.from(res.data as Map)
        : const <String, dynamic>{};
    return raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : raw;
  }

  Future<Map<String, dynamic>> getSellerBusinessSummary(
    String businessId,
  ) async {
    final res = await _apiClient.get(
      '/marketplace/electronics-decor/seller-center/summary',
      queryParameters: {'businessId': businessId},
    );
    final raw = res.data is Map
        ? Map<String, dynamic>.from(res.data as Map)
        : const <String, dynamic>{};
    return raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : raw;
  }
}

final homeLivingCentersRepositoryProvider =
    Provider<HomeLivingCentersRepository>((ref) {
  return HomeLivingCentersRepository(ref.read(apiClientProvider));
});

final homeLivingBuyerSummaryProvider =
    FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  return ref.read(homeLivingCentersRepositoryProvider).getBuyerSummary();
});
