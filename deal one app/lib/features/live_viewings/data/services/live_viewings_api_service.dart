import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/features/live_viewings/domain/models/property_viewing_models.dart';

class LiveViewingsApiService {
  final ApiClient _apiClient;

  LiveViewingsApiService(this._apiClient);

  Map<String, dynamic> _unwrap(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      final data = raw['data'];
      if (data is Map<String, dynamic>) return data;
      return raw;
    }
    return const {};
  }

  Future<PaginatedViewingsResponse> listViewings(
    ViewingFilterState filter, {
    int page = 1,
    int limit = 20,
  }) async {
    final res = await _apiClient.get<dynamic>(
      ApiEndpoints.viewings,
      queryParameters: filter.toQueryParameters(page: page, limit: limit),
    );
    return PaginatedViewingsResponse.fromJson(_unwrap(res.data));
  }

  Future<PropertyViewingEntity> getViewingById(String id) async {
    final res = await _apiClient.get<dynamic>(ApiEndpoints.viewingById(id));
    return PropertyViewingEntity.fromJson(_unwrap(res.data));
  }

  Future<PropertyViewingEntity> createViewing(
    CreateViewingRequest request,
  ) async {
    final res = await _apiClient.post<dynamic>(
      ApiEndpoints.viewings,
      data: request.toJson(),
    );
    return PropertyViewingEntity.fromJson(_unwrap(res.data));
  }

  Future<PropertyViewingEntity> updateViewing(
    String id,
    UpdateViewingRequest request,
  ) async {
    final res = await _apiClient.patch<dynamic>(
      ApiEndpoints.viewingById(id),
      data: request.toJson(),
    );
    return PropertyViewingEntity.fromJson(_unwrap(res.data));
  }

  Future<PropertyViewingEntity> cancelViewing(
    String id, {
    String? reason,
  }) async {
    final res = await _apiClient.delete<dynamic>(
      ApiEndpoints.viewingById(id),
      queryParameters: reason != null && reason.trim().isNotEmpty
          ? {'reason': reason.trim()}
          : null,
    );
    return PropertyViewingEntity.fromJson(_unwrap(res.data));
  }

  Future<Map<String, dynamic>> bookViewing(
    String id, {
    String? notes,
  }) async {
    final res = await _apiClient.post<dynamic>(
      ApiEndpoints.viewingBook(id),
      data: {
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
    return _unwrap(res.data);
  }

  Future<Map<String, dynamic>> cancelBooking(
    String id, {
    String? reason,
  }) async {
    final res = await _apiClient.delete<dynamic>(
      ApiEndpoints.viewingBook(id),
      data: {
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
    return _unwrap(res.data);
  }

  Future<ViewingBookingsListResponse> getViewingBookings(String id) async {
    final res = await _apiClient.get<dynamic>(ApiEndpoints.viewingBookings(id));
    return ViewingBookingsListResponse.fromJson(_unwrap(res.data));
  }

  Future<SellerViewingsResponse> getSellerViewings({
    int page = 1,
    int limit = 20,
    String? status,
    String? searchQuery,
  }) async {
    final res = await _apiClient.get<dynamic>(
      ApiEndpoints.sellerViewings,
      queryParameters: {
        'page': page,
        'limit': limit,
        if (status != null && status.isNotEmpty) 'status': status,
        if (searchQuery != null && searchQuery.trim().isNotEmpty)
          'q': searchQuery.trim(),
      },
    );
    return SellerViewingsResponse.fromJson(_unwrap(res.data));
  }

  Future<List<MyBookedViewingItem>> getMyBookedViewings({
    int page = 1,
    int limit = 20,
  }) async {
    final res = await _apiClient.get<dynamic>(
      ApiEndpoints.myViewings,
      queryParameters: {'page': page, 'limit': limit},
    );
    final data = _unwrap(res.data);
    final raw = data['items'] as List<dynamic>? ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(MyBookedViewingItem.fromJson)
        .toList();
  }

  Future<void> reportViewing(
    String id, {
    required String reason,
    String? details,
  }) async {
    await _apiClient.post<dynamic>(
      ApiEndpoints.viewingReport(id),
      data: {
        'reason': reason,
        if (details != null && details.trim().isNotEmpty)
          'details': details.trim(),
      },
    );
  }
}
