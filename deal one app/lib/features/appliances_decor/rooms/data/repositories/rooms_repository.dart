import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/features/appliances_decor/rooms/domain/models/room_category_model.dart';

class RoomsRepository {
  final ApiClient _apiClient;

  const RoomsRepository(this._apiClient);

  Future<List<RoomCategoryModel>> fetchActiveRooms({int limit = 12}) async {
    final response = await _apiClient.get<dynamic>(
      '/marketplace/electronics-decor/rooms',
      queryParameters: {'limit': limit},
    );
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map<String, dynamic> && raw['data'] is List
              ? raw['data'] as List
              : const <dynamic>[]);

    return list
        .whereType<Map<String, dynamic>>()
        .map(RoomCategoryModel.fromJson)
        .toList();
  }

  Future<RoomProductsPageModel> fetchRoomProducts(
    String slug, {
    int page = 1,
    int limit = 20,
    String sortBy = 'newest',
  }) async {
    final response = await _apiClient.get<dynamic>(
      '/marketplace/electronics-decor/rooms/$slug/products',
      queryParameters: {
        'page': page,
        'limit': limit,
        'sortBy': sortBy,
      },
    );
    final raw = response.data;
    final payload = raw is Map<String, dynamic>
        ? (raw['data'] is Map<String, dynamic>
              ? raw['data'] as Map<String, dynamic>
              : raw)
        : <String, dynamic>{};
    return RoomProductsPageModel.fromJson(payload);
  }
}
