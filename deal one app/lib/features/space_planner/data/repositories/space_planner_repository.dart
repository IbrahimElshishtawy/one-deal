import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/space_planner/domain/models/space_planner_models.dart';

class SpacePlannerRepository {
  final ApiClient _apiClient;

  SpacePlannerRepository(this._apiClient);

  Map<String, dynamic> _unwrapMap(dynamic data) {
    final raw = data is Map
        ? Map<String, dynamic>.from(data)
        : const <String, dynamic>{};
    return raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : raw;
  }

  Future<List<SpaceProjectModel>> listProjects() async {
    final res = await _apiClient.get('/space-planner/projects');
    final map = _unwrapMap(res.data);
    final list = map['items'] is List ? map['items'] as List : const [];
    return list
        .whereType<Map>()
        .map((e) => SpaceProjectModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<SpaceProjectModel> createProject(Map<String, dynamic> payload) async {
    final res = await _apiClient.post('/space-planner/projects', data: payload);
    return SpaceProjectModel.fromJson(_unwrapMap(res.data));
  }

  Future<SpaceProjectModel> getProject(String projectId) async {
    final res = await _apiClient.get('/space-planner/projects/$projectId');
    return SpaceProjectModel.fromJson(_unwrapMap(res.data));
  }

  Future<void> deleteProject(String projectId) async {
    await _apiClient.delete('/space-planner/projects/$projectId');
  }

  Future<RoomLayoutModel> saveRoomLayout({
    required String roomId,
    required int expectedVersion,
    required List<RoomElementModel> elements,
    int gridSizeCm = 10,
  }) async {
    final res = await _apiClient.put(
      '/space-planner/rooms/$roomId/layout',
      data: {
        'expectedVersion': expectedVersion,
        'gridSizeCm': gridSizeCm,
        'elements': elements.map((e) => e.toJson()).toList(),
      },
    );
    return RoomLayoutModel.fromJson(_unwrapMap(res.data));
  }

  Future<Map<String, dynamic>> getShoppingList(String projectId) async {
    final res = await _apiClient.get(
      '/space-planner/projects/$projectId/shopping-list',
    );
    return _unwrapMap(res.data);
  }

  Future<List<Map<String, dynamic>>> searchCatalogProducts({
    String? query,
    int limit = 20,
  }) async {
    final trimmed = query?.trim() ?? '';
    if (trimmed.isNotEmpty) {
      final res = await _apiClient.get(
        '/listings',
        queryParameters: {'limit': limit, 'q': trimmed},
      );
      final raw = res.data;
      final data = raw is Map && raw['data'] != null ? raw['data'] : raw;
      final list = data is List
          ? data
          : (data is Map && data['items'] is List ? data['items'] as List : const []);
      final matched = list
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (matched.isNotEmpty) return matched;
    }

    // Default / fallback: real Home Appliances & Decor discovery catalog
    final discRes = await _apiClient.get(
      '/marketplace/electronics-decor/discovery',
      queryParameters: {'limit': limit},
    );
    final discData = _unwrapMap(discRes.data);
    final items = discData['items'] is List ? discData['items'] as List : const [];
    return items
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<Map<String, dynamic>> addShoppingItem({
    required String projectId,
    required String listingId,
    int quantity = 1,
  }) async {
    final res = await _apiClient.post(
      '/space-planner/projects/$projectId/shopping-list/items',
      data: {'listingId': listingId, 'quantity': quantity},
    );
    return _unwrapMap(res.data);
  }

  Future<Map<String, dynamic>> addProjectItemsToCart(String projectId) async {
    final res = await _apiClient.post(
      '/space-planner/projects/$projectId/shopping-list/add-to-cart',
      data: const <String, dynamic>{},
    );
    return _unwrapMap(res.data);
  }

  Future<Map<String, dynamic>> createMultiStoreQuotes({
    required String projectId,
    required List<String> itemIds,
    required String idempotencyKey,
    String? notes,
  }) async {
    final res = await _apiClient.post(
      '/space-planner/projects/$projectId/quotations',
      data: {
        'itemIds': itemIds,
        'idempotencyKey': idempotencyKey,
        'notes': ?notes,
      },
    );
    return _unwrapMap(res.data);
  }

  Future<List<Map<String, dynamic>>> getProjectActivity(String projectId) async {
    final res = await _apiClient.get(
      '/space-planner/projects/$projectId/activity',
    );
    final raw = res.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['data'] is List ? raw['data'] as List : const []);
    return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }
}

final spacePlannerRepositoryProvider = Provider<SpacePlannerRepository>((ref) {
  return SpacePlannerRepository(ref.read(apiClientProvider));
});
