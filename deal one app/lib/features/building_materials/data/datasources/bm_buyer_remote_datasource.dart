import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/features/building_materials/domain/entities/bm_buyer_entities.dart';

class BmBuyerRemoteDataSource {
  final ApiClient _apiClient;

  const BmBuyerRemoteDataSource(this._apiClient);

  Map<String, dynamic> _unwrapMap(dynamic raw) {
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      if (map['data'] is Map) {
        return Map<String, dynamic>.from(map['data'] as Map);
      }
      return map;
    }
    return const <String, dynamic>{};
  }

  List<Map<String, dynamic>> _unwrapList(dynamic raw) {
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      final candidate = map['data'] ?? map['items'] ?? map['results'];
      if (candidate is List) {
        return candidate
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      if (candidate is Map && candidate['items'] is List) {
        return (candidate['items'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    }
    return const [];
  }

  Future<Map<String, dynamic>> fetchUserSettings() async {
    final res = await _apiClient.get('/users/me/settings');
    return _unwrapMap(res.data);
  }

  Future<void> patchUserSettings(Map<String, dynamic> patch) async {
    await _apiClient.patch('/users/me/settings', data: patch);
  }

  Future<BmNotificationPrefs> fetchNotificationPrefs() async {
    final res = await _apiClient.get('/users/me/notifications/preferences');
    return BmNotificationPrefs.fromJson(_unwrapMap(res.data));
  }

  Future<void> patchNotificationPrefs(BmNotificationPrefs prefs) async {
    await _apiClient.patch(
      '/users/me/notifications/preferences',
      data: prefs.toJson(),
    );
  }

  Future<List<BmMarketPriceEntry>> fetchMarketPrices() async {
    final res = await _apiClient.get('/market-prices/building-materials');
    return _unwrapList(res.data).map(BmMarketPriceEntry.fromJson).toList();
  }

  Future<List<BmPriceHistorySnapshot>> fetchPriceHistory({
    String? materialKey,
  }) async {
    final res = await _apiClient.get(
      '/market-prices/building-materials/history',
      queryParameters: {
        if (materialKey != null && materialKey.isNotEmpty) 'key': materialKey,
      },
    );
    return _unwrapList(res.data).map(BmPriceHistorySnapshot.fromJson).toList();
  }

  Future<List<BmPurchaseRequestItem>> fetchMyPurchaseRequests() async {
    final res = await _apiClient.get('/purchase-requests/my');
    return _unwrapList(res.data).map(BmPurchaseRequestItem.fromJson).toList();
  }

  Future<void> cancelPurchaseRequest(String id) async {
    await _apiClient.patch('/purchase-requests/$id/cancel');
  }

  Future<List<BmSupportFaq>> fetchSupportFaqs() async {
    final res = await _apiClient.get('/support/faq');
    return _unwrapList(res.data).map(BmSupportFaq.fromJson).toList();
  }

  Future<List<BmSupportTicketItem>> fetchSupportTickets() async {
    final res = await _apiClient.get('/support/tickets');
    return _unwrapList(res.data).map(BmSupportTicketItem.fromJson).toList();
  }

  Future<void> createSupportTicket({
    required String subject,
    required String message,
    String category = 'BUILDING_MATERIALS',
  }) async {
    await _apiClient.post(
      '/support/tickets',
      data: {
        'subject': subject,
        'description': message,
        'category': category,
      },
    );
  }
}
