import 'package:market_space/features/construction_electrical/domain/entities/materials_home_entities.dart';

/// Abstract repository contract for the Building Materials & Infrastructure vertical.
abstract class BuildingMaterialsRepository {
  static const String sectionSlug = 'building-materials';

  /// Fetches the core Building Materials home feed (banners, categories, suppliers, featured products).
  Future<MaterialsHomeFeed> getHomeFeed({
    int? governorateId,
    int? cityId,
    bool forceRefresh = false,
  });

  /// Fetches filtered and cursor-paginated Building Materials products.
  Future<MaterialsPageResult> getMaterials({
    required MaterialsFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
  });

  /// Fetches daily live market prices for the ticker strip.
  /// Isolated from the core home feed so ticker failures never break the screen.
  Future<List<MarketPriceTickerItem>> getMarketPrices({
    int? governorateId,
    bool forceRefresh = false,
  });

  /// Fetches verified suppliers & warehouses for the horizontal rail.
  Future<List<VerifiedSupplier>> getVerifiedSuppliers({
    int? governorateId,
    bool forceRefresh = false,
  });
}
