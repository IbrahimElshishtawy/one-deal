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
    final res = await _apiClient.get('/users/me/building-materials-workspace');
    return _unwrapMap(res.data);
  }

  Future<void> patchUserSettings(Map<String, dynamic> patch) async {
    await _apiClient.patch(
      '/users/me/building-materials-workspace',
      data: patch,
    );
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
    try {
      final res = await _apiClient.get('/market-prices/building-materials');
      final list = _unwrapList(res.data)
          .map(BmMarketPriceEntry.fromJson)
          .toList();
      if (list.isNotEmpty) return list;
    } catch (_) {
      // Fallback to home section market-prices endpoint if not yet deployed
    }

    try {
      final res = await _apiClient.get(
        '/home/sections/building-materials/market-prices',
      );
      final list = _unwrapList(res.data)
          .map(BmMarketPriceEntry.fromJson)
          .toList();
      if (list.isNotEmpty) return list;
    } catch (_) {
      // Fallback to live published building-materials listings
    }

    final listingsRes = await _apiClient.get(
      '/listings',
      queryParameters: const {
        'categorySlug': 'building-materials',
        'limit': 20,
      },
    );
    final nowIso = DateTime.now().toIso8601String();
    return _unwrapList(listingsRes.data).map((raw) {
      final id = '${raw['id'] ?? ''}';
      final title = '${raw['titleAr'] ?? raw['title'] ?? 'مادة بناء'}';
      final price = (raw['price'] is num)
          ? (raw['price'] as num).toDouble()
          : double.tryParse('${raw['price'] ?? 0}') ?? 0;
      return BmMarketPriceEntry(
        key: id,
        nameAr: title,
        nameEn: '${raw['titleEn'] ?? title}',
        price: price,
        unitAr: '${raw['unitAr'] ?? 'ج.م'}',
        unitEn: '${raw['unitEn'] ?? 'EGP'}',
        currency: '${raw['currency'] ?? 'EGP'}',
        changePercent: 0,
        trend: 'stable',
        updatedAt: '${raw['updatedAt'] ?? nowIso}',
      );
    }).toList();
  }

  Future<List<BmPriceHistorySnapshot>> fetchPriceHistory({
    String? materialKey,
  }) async {
    try {
      final res = await _apiClient.get(
        '/market-prices/building-materials/history',
        queryParameters: {
          if (materialKey != null && materialKey.isNotEmpty) 'key': materialKey,
        },
      );
      final list = _unwrapList(res.data)
          .map(BmPriceHistorySnapshot.fromJson)
          .toList();
      if (list.isNotEmpty) return list;
    } catch (_) {
      // Fallback to current live market prices snapshot if /history is not yet deployed
    }

    final current = await fetchMarketPrices();
    final filtered = (materialKey == null || materialKey.isEmpty)
        ? current
        : current.where((e) => e.key == materialKey).toList();
    if (filtered.isEmpty) return const [];
    return [
      BmPriceHistorySnapshot(
        recordedAt:
            filtered.first.updatedAt.isNotEmpty
                ? filtered.first.updatedAt
                : DateTime.now().toIso8601String(),
        items: filtered,
      ),
    ];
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
    String category = 'general',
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
