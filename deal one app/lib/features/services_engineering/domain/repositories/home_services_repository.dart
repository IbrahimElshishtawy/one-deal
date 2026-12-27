import 'package:market_space/features/services_engineering/domain/entities/services_home_entities.dart';

/// Abstract repository contract for Home Services & Maintenance (`services`).
abstract class HomeServicesRepository {
  static const String sectionSlug = 'services';

  Future<ServicesHomeFeed> getHomeFeed({
    int? governorateId,
    int? cityId,
    bool forceRefresh = false,
  });

  Future<ServicesPageResult> getServicesList({
    required ServicesFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
  });

  Future<List<VerifiedServiceProvider>> getVerifiedProviders({
    int? governorateId,
    bool forceRefresh = false,
  });

  Future<UrgentServiceBookingResult> requestUrgentService({
    required UrgentServiceType type,
    required String phoneNumber,
    String? addressNotes,
    int? governorateId,
  });
}
