import 'package:market_space/core/network/api_client.dart';

/// Remote datasource for Deal One Fashion & Accessories production workflows:
/// Dynamic Buyer/Seller Drawer, Wishlists, Viewed History, Following Stores,
/// My Sizes & Preferences, Coupons, and Returns & Exchanges.
class FashionWorkspaceDataSource {
  final ApiClient _apiClient;

  const FashionWorkspaceDataSource(this._apiClient);

  Map<String, dynamic> _asMap(dynamic raw) {
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      if (map['data'] is Map) {
        return Map<String, dynamic>.from(map['data'] as Map);
      }
      return map;
    }
    return const <String, dynamic>{};
  }

  List<Map<String, dynamic>> _asList(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (raw is Map && raw['data'] is List) {
      return (raw['data'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  Future<Map<String, dynamic>> fetchWorkspaceDrawer() async {
    final res = await _apiClient.get('/fashion/workspace/drawer');
    return _asMap(res.data);
  }

  Future<List<Map<String, dynamic>>> fetchWishlists() async {
    final res = await _apiClient.get('/fashion/wishlists');
    return _asList(res.data);
  }

  Future<Map<String, dynamic>> createWishlist(Map<String, dynamic> payload) async {
    final res = await _apiClient.post('/fashion/wishlists', data: payload);
    return _asMap(res.data);
  }

  Future<List<Map<String, dynamic>>> fetchViewedHistory() async {
    final res = await _apiClient.get('/fashion/viewed-history');
    return _asList(res.data);
  }

  Future<void> clearViewedHistory() async {
    await _apiClient.delete('/fashion/viewed-history');
  }

  Future<List<Map<String, dynamic>>> fetchFollowedStores() async {
    final res = await _apiClient.get('/fashion/following');
    return _asList(res.data);
  }

  Future<void> unfollowStore(String storeAccountId) async {
    await _apiClient.delete('/fashion/following/$storeAccountId');
  }

  Future<List<Map<String, dynamic>>> fetchMySizes() async {
    final res = await _apiClient.get('/fashion/sizes');
    return _asList(res.data);
  }

  Future<Map<String, dynamic>> addSizeProfile(Map<String, dynamic> payload) async {
    final res = await _apiClient.post('/fashion/sizes', data: payload);
    return _asMap(res.data);
  }

  Future<void> deleteSizeProfile(String sizeId) async {
    await _apiClient.delete('/fashion/sizes/$sizeId');
  }

  Future<Map<String, dynamic>> fetchPreferences() async {
    final res = await _apiClient.get('/fashion/preferences');
    return _asMap(res.data);
  }

  Future<Map<String, dynamic>> updatePreferences(Map<String, dynamic> payload) async {
    final res = await _apiClient.patch('/fashion/preferences', data: payload);
    return _asMap(res.data);
  }

  Future<List<Map<String, dynamic>>> fetchAvailableCoupons() async {
    final res = await _apiClient.get('/fashion/coupons');
    return _asList(res.data);
  }

  Future<List<Map<String, dynamic>>> fetchBuyerReturns() async {
    final res = await _apiClient.get('/fashion/returns/my');
    return _asList(res.data);
  }
}
