import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/features/membership/domain/entities/membership_entities.dart';

abstract class MembershipRepository {
  Future<MySectionMembershipsSnapshot> getMySectionMemberships();
  Future<SectionOnboardingConfigEntity> getSectionOnboardingConfig(
    String sectionSlug,
  );
  Future<MembershipApplicationEntity> createApplication({
    required String sectionSlug,
    required String activityTypeId,
    required Map<String, dynamic> applicationData,
    String? idempotencyKey,
  });
  Future<MembershipApplicationEntity> updateApplication({
    required String applicationId,
    String? activityTypeId,
    required Map<String, dynamic> applicationData,
  });
  Future<MembershipDocumentEntity> uploadDocument({
    required String applicationId,
    required String documentType,
    required String originalFileName,
    required String mimeType,
    required int fileSizeBytes,
    required String fileUrl,
  });
  Future<MembershipApplicationEntity> submitApplication(String applicationId);
  Future<MembershipApplicationEntity> resubmitApplication({
    required String applicationId,
    required Map<String, dynamic> applicationData,
  });
}

class MembershipRepositoryImpl implements MembershipRepository {
  final ApiClient _api;

  MembershipRepositoryImpl(this._api);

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
  Future<MySectionMembershipsSnapshot> getMySectionMemberships() async {
    final res = await _api.get('/me/section-memberships');
    return MySectionMembershipsSnapshot.fromJson(_extractMap(res.data));
  }

  @override
  Future<SectionOnboardingConfigEntity> getSectionOnboardingConfig(
    String sectionSlug,
  ) async {
    final res = await _api.get('/sections/$sectionSlug/onboarding-config');
    return SectionOnboardingConfigEntity.fromJson(_extractMap(res.data));
  }

  @override
  Future<MembershipApplicationEntity> createApplication({
    required String sectionSlug,
    required String activityTypeId,
    required Map<String, dynamic> applicationData,
    String? idempotencyKey,
  }) async {
    final res = await _api.post(
      '/sections/$sectionSlug/applications',
      data: {
        'activityTypeId': activityTypeId,
        'applicationData': applicationData,
        'idempotencyKey': ?idempotencyKey,
      },
    );
    return MembershipApplicationEntity.fromJson(_extractMap(res.data));
  }

  @override
  Future<MembershipApplicationEntity> updateApplication({
    required String applicationId,
    String? activityTypeId,
    required Map<String, dynamic> applicationData,
  }) async {
    final res = await _api.patch(
      '/membership-applications/$applicationId',
      data: {
        'activityTypeId': ?activityTypeId,
        'applicationData': applicationData,
      },
    );
    return MembershipApplicationEntity.fromJson(_extractMap(res.data));
  }

  @override
  Future<MembershipDocumentEntity> uploadDocument({
    required String applicationId,
    required String documentType,
    required String originalFileName,
    required String mimeType,
    required int fileSizeBytes,
    required String fileUrl,
  }) async {
    final res = await _api.post(
      '/membership-applications/$applicationId/documents',
      data: {
        'documentType': documentType,
        'originalFileName': originalFileName,
        'mimeType': mimeType,
        'fileSizeBytes': fileSizeBytes,
        'fileUrl': fileUrl,
      },
    );
    return MembershipDocumentEntity.fromJson(_extractMap(res.data));
  }

  @override
  Future<MembershipApplicationEntity> submitApplication(
    String applicationId,
  ) async {
    final res = await _api.post('/membership-applications/$applicationId/submit');
    return MembershipApplicationEntity.fromJson(_extractMap(res.data));
  }

  @override
  Future<MembershipApplicationEntity> resubmitApplication({
    required String applicationId,
    required Map<String, dynamic> applicationData,
  }) async {
    final res = await _api.post(
      '/membership-applications/$applicationId/resubmit',
      data: {'applicationData': applicationData},
    );
    return MembershipApplicationEntity.fromJson(_extractMap(res.data));
  }
}
