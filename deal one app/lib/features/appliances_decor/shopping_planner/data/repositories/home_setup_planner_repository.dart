import 'package:market_space/core/network/api_client.dart';

class HomeSetupPlannerRepository {
  final ApiClient _apiClient;

  HomeSetupPlannerRepository(this._apiClient);

  Future<Map<String, dynamic>> createPlan({
    required String title,
    String planType = 'CUSTOMER_PACKAGE',
    double? budgetAmount,
    String? notes,
  }) async {
    final res = await _apiClient.post(
      '/marketplace/electronics-decor/plans',
      data: {
        'title': title,
        'planType': planType,
        'budgetAmount': ?budgetAmount,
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

  Future<List<Map<String, dynamic>>> listMyPlans({String? planType}) async {
    final res = await _apiClient.get(
      '/marketplace/electronics-decor/plans',
      queryParameters: {
        if (planType != null && planType.isNotEmpty) 'planType': planType,
      },
    );
    final raw = res.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['data'] is List ? raw['data'] as List : const []);
    return list
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<Map<String, dynamic>> getPlanDetails(String planId) async {
    final res = await _apiClient.get(
      '/marketplace/electronics-decor/plans/$planId',
    );
    final raw = res.data is Map
        ? Map<String, dynamic>.from(res.data as Map)
        : const <String, dynamic>{};
    return raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : raw;
  }

  Future<Map<String, dynamic>> addItem({
    required String planId,
    required String itemType,
    String? roomName,
    String? listingId,
    String? bundleId,
    int quantity = 1,
    Map<String, dynamic>? selectedOptions,
    String? requirementTitle,
  }) async {
    final res = await _apiClient.post(
      '/marketplace/electronics-decor/plans/$planId/items',
      data: {
        'itemType': itemType,
        'quantity': quantity,
        'roomName': ?roomName,
        'listingId': ?listingId,
        'bundleId': ?bundleId,
        'selectedOptions': ?selectedOptions,
        'requirementTitle': ?requirementTitle,
      },
    );
    final raw = res.data is Map
        ? Map<String, dynamic>.from(res.data as Map)
        : const <String, dynamic>{};
    return raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : raw;
  }

  Future<void> removeItem({
    required String planId,
    required String itemId,
  }) async {
    await _apiClient.delete(
      '/marketplace/electronics-decor/plans/$planId/items/$itemId',
    );
  }

  Future<Map<String, dynamic>> requestMultiStoreQuotes({
    required String planId,
    required String deliveryLocation,
  }) async {
    final res = await _apiClient.post(
      '/marketplace/electronics-decor/plans/$planId/request-quotes',
      data: {'deliveryLocation': deliveryLocation},
    );
    final raw = res.data is Map
        ? Map<String, dynamic>.from(res.data as Map)
        : const <String, dynamic>{};
    return raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : raw;
  }

  Future<Map<String, dynamic>> duplicatePlan(String planId) async {
    final res = await _apiClient.post(
      '/marketplace/electronics-decor/plans/$planId/duplicate',
    );
    final raw = res.data is Map
        ? Map<String, dynamic>.from(res.data as Map)
        : const <String, dynamic>{};
    return raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : raw;
  }

  Future<void> archivePlan(String planId) async {
    await _apiClient.patch(
      '/marketplace/electronics-decor/plans/$planId/archive',
    );
  }

  Future<String> generateShareToken(String planId) async {
    final res = await _apiClient.post(
      '/marketplace/electronics-decor/plans/$planId/share',
    );
    final raw = res.data is Map
        ? Map<String, dynamic>.from(res.data as Map)
        : const <String, dynamic>{};
    final data = raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : raw;
    return data['shareToken']?.toString() ?? '';
  }
}
