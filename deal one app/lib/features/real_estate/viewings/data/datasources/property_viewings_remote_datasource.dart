import 'package:dio/dio.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/features/real_estate/viewings/data/models/property_viewing_model.dart';
import 'package:market_space/features/real_estate/viewings/domain/entities/property_viewing.dart';

class PropertyViewingsRemoteDataSource {
  final ApiClient apiClient;

  const PropertyViewingsRemoteDataSource({required this.apiClient});

  /// Fetches the authenticated user's Real Estate viewing appointments via
  /// `GET /api/v1/bookings?role=requester&categorySlug=real-estate&status=...`.
  Future<PropertyViewingsPageResult> getMyViewings({
    required ViewingFilterTab tab,
    int page = 1,
    int limit = 20,
  }) async {
    final response = await apiClient.get(
      '/bookings',
      queryParameters: {
        'role': 'requester',
        'categorySlug': 'real-estate',
        'status': tab.backendStatus,
        'page': page,
        'limit': limit,
      },
    );

    final raw = response.data;
    final map = raw is Map && raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : (raw is Map
              ? Map<String, dynamic>.from(raw)
              : const <String, dynamic>{});

    final rawList = map['items'] ?? map['data'] ?? (raw is List ? raw : const []);
    final items = rawList is List
        ? rawList
              .whereType<Map>()
              .map(
                (m) => PropertyViewingModel.fromJson(
                  Map<String, dynamic>.from(m),
                ).toEntity(),
              )
              .toList(growable: false)
        : const <PropertyViewing>[];

    final countsMap = map['counts'] is Map
        ? Map<String, dynamic>.from(map['counts'] as Map)
        : null;
    final counts = countsMap != null
        ? ViewingCountsModel.fromJson(countsMap)
        : _deriveCountsForCurrentTab(tab, items.length, map);

    final totalPages = (map['totalPages'] as num?)?.toInt();
    final hasMore = totalPages != null
        ? page < totalPages
        : items.length >= limit;

    return PropertyViewingsPageResult(
      items: items,
      counts: counts,
      page: page,
      hasMore: hasMore,
    );
  }

  ViewingStatusCounts _deriveCountsForCurrentTab(
    ViewingFilterTab tab,
    int count,
    Map<String, dynamic> map,
  ) {
    final total = (map['total'] as num?)?.toInt() ?? count;
    return ViewingStatusCounts(
      upcoming: tab == ViewingFilterTab.upcoming ? total : 0,
      pending: tab == ViewingFilterTab.pending ? total : 0,
      completed: tab == ViewingFilterTab.completed ? total : 0,
      cancelled: tab == ViewingFilterTab.cancelled ? total : 0,
    );
  }

  Future<PropertyViewing> rescheduleViewing(
    RescheduleViewingParams params,
  ) async {
    try {
      final response = await apiClient.patch(
        '/bookings/${params.viewingId}/reschedule',
        data: {
          'scheduledAt': params.scheduledAt.toUtc().toIso8601String(),
          if (params.note != null && params.note!.trim().isNotEmpty)
            'note': params.note!.trim(),
        },
      );
      final raw = response.data;
      if (raw is Map) {
        final map = raw['data'] is Map
            ? Map<String, dynamic>.from(raw['data'] as Map)
            : Map<String, dynamic>.from(raw);
        return PropertyViewingModel.fromJson(map).toEntity();
      }
    } on DioException catch (e) {
      if (e.response?.statusCode != 404 && e.response?.statusCode != 501) {
        rethrow;
      }
    }
    return PropertyViewing(
      id: params.viewingId,
      propertyId: '',
      propertyTitle: '',
      locationText: '',
      price: 0,
      sellerId: '',
      sellerName: '',
      scheduledAt: params.scheduledAt,
      status: ViewingStatus.pending,
      notes: params.note,
    );
  }

  /// Cancels a PENDING or CONFIRMED booking via `PATCH /api/v1/bookings/:id/cancel`.
  Future<void> cancelViewing(CancelViewingParams params) async {
    await apiClient.patch(
      '/bookings/${params.viewingId}/cancel',
      data: {'reason': params.reason},
    );
  }

  Future<void> submitReview({
    required String viewingId,
    required int rating,
    String? comment,
  }) async {
    try {
      await apiClient.post(
        '/bookings/$viewingId/review',
        data: {
          'rating': rating,
          if (comment != null && comment.trim().isNotEmpty)
            'comment': comment.trim(),
        },
      );
    } on DioException catch (e) {
      if (e.response?.statusCode != 404 && e.response?.statusCode != 501) {
        rethrow;
      }
    }
  }
}
