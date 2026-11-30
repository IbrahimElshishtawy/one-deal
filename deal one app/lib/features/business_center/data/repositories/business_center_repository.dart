import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/features/business_center/domain/entities/business_center_entities.dart';
import 'package:market_space/features/membership/domain/entities/membership_entities.dart';

abstract class BusinessCenterRepository {
  Future<BusinessCenterOverviewEntity> getOverview();
  Future<List<BusinessActivityEntity>> getActivities();
  Future<BusinessActivityEntity> getActivityDetails(String activityId);
  Future<BusinessListingsSummaryEntity> getListings({
    String? sectionSlug,
    String status = 'all',
    String? search,
    int page = 1,
  });
  Future<BusinessInquiriesSummaryEntity> getInquiries({
    String? sectionSlug,
    String status = 'all',
    int page = 1,
  });
  Future<BusinessConversationsSummaryEntity> getConversations({
    String? sectionSlug,
    int limit = 6,
  });
  Future<BusinessAnalyticsEntity> getAnalytics({
    String dateRange = '30d',
    String? sectionSlug,
  });
  Future<List<MembershipApplicationEntity>> getApplications();
}

class BusinessCenterRepositoryImpl implements BusinessCenterRepository {
  final ApiClient _api;

  BusinessCenterRepositoryImpl(this._api);

  Map<String, dynamic> _extractMap(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      if (raw['data'] is Map) {
        return Map<String, dynamic>.from(raw['data'] as Map);
      }
      return raw;
    }
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    return const {};
  }

  @override
  Future<BusinessCenterOverviewEntity> getOverview() async {
    final res = await _api.get('/business-center/overview');
    return BusinessCenterOverviewEntity.fromJson(_extractMap(res.data));
  }

  @override
  Future<List<BusinessActivityEntity>> getActivities() async {
    final res = await _api.get('/business-center/activities');
    final map = _extractMap(res.data);
    return (map['items'] as List? ?? const [])
        .whereType<Map>()
        .map((e) => BusinessActivityEntity.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  Future<BusinessActivityEntity> getActivityDetails(String activityId) async {
    final res = await _api.get('/business-center/activities/$activityId');
    return BusinessActivityEntity.fromJson(_extractMap(res.data));
  }

  @override
  Future<BusinessListingsSummaryEntity> getListings({
    String? sectionSlug,
    String status = 'all',
    String? search,
    int page = 1,
  }) async {
    final res = await _api.get(
      '/business-center/listings',
      queryParameters: {
        'sectionSlug': ?sectionSlug,
        'status': status,
        'search': ?search,
        'page': page,
      },
    );
    return BusinessListingsSummaryEntity.fromJson(_extractMap(res.data));
  }

  @override
  Future<BusinessInquiriesSummaryEntity> getInquiries({
    String? sectionSlug,
    String status = 'all',
    int page = 1,
  }) async {
    final res = await _api.get(
      '/business-center/inquiries',
      queryParameters: {
        'sectionSlug': ?sectionSlug,
        'status': status,
        'page': page,
      },
    );
    return BusinessInquiriesSummaryEntity.fromJson(_extractMap(res.data));
  }

  @override
  Future<BusinessConversationsSummaryEntity> getConversations({
    String? sectionSlug,
    int limit = 6,
  }) async {
    final res = await _api.get(
      '/business-center/conversations',
      queryParameters: {
        'sectionSlug': ?sectionSlug,
        'limit': limit,
      },
    );
    return BusinessConversationsSummaryEntity.fromJson(_extractMap(res.data));
  }

  @override
  Future<BusinessAnalyticsEntity> getAnalytics({
    String dateRange = '30d',
    String? sectionSlug,
  }) async {
    final res = await _api.get(
      '/business-center/analytics',
      queryParameters: {
        'dateRange': dateRange,
        'sectionSlug': ?sectionSlug,
      },
    );
    return BusinessAnalyticsEntity.fromJson(_extractMap(res.data));
  }

  @override
  Future<List<MembershipApplicationEntity>> getApplications() async {
    final res = await _api.get('/business-center/applications');
    final map = _extractMap(res.data);
    return (map['items'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (e) =>
              MembershipApplicationEntity.fromJson(Map<String, dynamic>.from(e)),
        )
        .toList();
  }
}
