import 'package:market_space/features/main_hub/domain/entities/main_home_entities.dart';

/// Abstract repository contract for the Flagship Main Super-App Home Screen.
abstract class MainHomeRepository {
  Future<MainHomeFeed> getMainHomeFeed({
    int? governorateId,
    int? cityId,
    bool forceRefresh = false,
  });

  Future<GlobalListingsPage> getLatestGlobalListings({
    required GlobalFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
  });

  Future<GlobalListingsPage> searchGlobalListings({
    required String query,
    String? sectionSlug,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
  });
}
