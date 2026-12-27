import 'package:market_space/features/cars_maintenance/domain/entities/automotive_home_entities.dart';

/// Abstract repository contract for the Cars & Maintenance (`cars`) vertical.
abstract class AutomotiveRepository {
  static const String sectionSlug = 'cars';

  Future<AutomotiveHomeFeed> getHomeFeed({
    int? governorateId,
    int? cityId,
    bool forceRefresh = false,
  });

  Future<AutomotiveListingsPage> getCarListings({
    required AutomotiveFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
  });

  Future<List<CarBrand>> getBrands({bool forceRefresh = false});

  Future<SosDispatchResult> requestSosEmergency({
    required SosServiceType serviceType,
    required String phoneNumber,
    String? notes,
    double? latitude,
    double? longitude,
    int? governorateId,
  });
}
