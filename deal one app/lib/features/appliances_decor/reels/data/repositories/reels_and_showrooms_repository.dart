import 'package:market_space/core/network/api_client.dart';

class ReelsAndShowroomsRepository {
  final ApiClient _apiClient;

  ReelsAndShowroomsRepository(this._apiClient);

  Future<List<Map<String, dynamic>>> listPublishedReels({
    String? businessId,
    int limit = 20,
  }) async {
    final res = await _apiClient.get(
      '/marketplace/electronics-decor/reels',
      queryParameters: {
        if (businessId != null && businessId.isNotEmpty) 'businessId': businessId,
        'limit': limit,
      },
    );
    final raw = res.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['data'] is List ? raw['data'] as List : const []);
    return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<Map<String, dynamic>> bookShowroomAppointment({
    required String businessId,
    required String branchId,
    required DateTime scheduledAt,
    String? notes,
  }) async {
    final res = await _apiClient.post(
      '/marketplace/electronics-decor/appointments',
      data: {
        'businessId': businessId,
        'branchId': branchId,
        'scheduledAt': scheduledAt.toUtc().toIso8601String(),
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

  Future<List<Map<String, dynamic>>> listMyAppointments() async {
    final res = await _apiClient.get('/marketplace/electronics-decor/appointments');
    final raw = res.data;
    final list = raw is List
        ? raw
        : (raw is Map && raw['data'] is List ? raw['data'] as List : const []);
    return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> cancelAppointment(String appointmentId, {String? reason}) async {
    await _apiClient.patch(
      '/marketplace/electronics-decor/appointments/$appointmentId/cancel',
      data: {'reason': ?reason},
    );
  }
}
