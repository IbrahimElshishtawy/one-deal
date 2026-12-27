import 'package:market_space/features/construction_electrical/domain/entities/materials_home_entities.dart';
import 'package:market_space/features/construction_electrical/domain/repositories/building_materials_repository.dart';

/// Single-responsibility UseCase: Load Building Materials Home Feed.
class GetMaterialsHomeFeedUseCase {
  final BuildingMaterialsRepository _repository;

  const GetMaterialsHomeFeedUseCase(this._repository);

  Future<MaterialsHomeFeed> call({
    int? governorateId,
    int? cityId,
    bool forceRefresh = false,
  }) {
    return _repository.getHomeFeed(
      governorateId: governorateId,
      cityId: cityId,
      forceRefresh: forceRefresh,
    );
  }
}

/// Single-responsibility UseCase: Fetch filtered & paginated materials.
class GetMaterialsUseCase {
  final BuildingMaterialsRepository _repository;

  const GetMaterialsUseCase(this._repository);

  Future<MaterialsPageResult> call({
    required MaterialsFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
  }) {
    return _repository.getMaterials(
      filters: filters,
      governorateId: governorateId,
      cityId: cityId,
      cursor: cursor,
      limit: limit,
    );
  }
}

/// Single-responsibility UseCase: Fetch live daily market prices ticker.
class GetMarketPricesUseCase {
  final BuildingMaterialsRepository _repository;

  const GetMarketPricesUseCase(this._repository);

  Future<List<MarketPriceTickerItem>> call({
    int? governorateId,
    bool forceRefresh = false,
  }) {
    return _repository.getMarketPrices(
      governorateId: governorateId,
      forceRefresh: forceRefresh,
    );
  }
}

/// Single-responsibility UseCase: Fetch verified suppliers & warehouses.
class GetVerifiedSuppliersUseCase {
  final BuildingMaterialsRepository _repository;

  const GetVerifiedSuppliersUseCase(this._repository);

  Future<List<VerifiedSupplier>> call({
    int? governorateId,
    bool forceRefresh = false,
  }) {
    return _repository.getVerifiedSuppliers(
      governorateId: governorateId,
      forceRefresh: forceRefresh,
    );
  }
}
