import 'package:market_space/features/cars_maintenance/domain/entities/automotive_home_entities.dart';
import 'package:market_space/features/cars_maintenance/domain/repositories/automotive_repository.dart';

/// Single-responsibility UseCase: Load Cars & Maintenance Home Feed.
class GetAutomotiveHomeFeedUseCase {
  final AutomotiveRepository _repository;

  const GetAutomotiveHomeFeedUseCase(this._repository);

  Future<AutomotiveHomeFeed> call({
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

/// Single-responsibility UseCase: Fetch filtered & paginated car listings.
class GetCarListingsUseCase {
  final AutomotiveRepository _repository;

  const GetCarListingsUseCase(this._repository);

  Future<AutomotiveListingsPage> call({
    required AutomotiveFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
  }) {
    return _repository.getCarListings(
      filters: filters,
      governorateId: governorateId,
      cityId: cityId,
      cursor: cursor,
      limit: limit,
    );
  }
}

/// Single-responsibility UseCase: Fetch available car brands.
class GetBrandsUseCase {
  final AutomotiveRepository _repository;

  const GetBrandsUseCase(this._repository);

  Future<List<CarBrand>> call({bool forceRefresh = false}) {
    return _repository.getBrands(forceRefresh: forceRefresh);
  }
}

/// Single-responsibility UseCase: Dispatch an Emergency Roadside SOS request.
class RequestSosEmergencyUseCase {
  final AutomotiveRepository _repository;

  const RequestSosEmergencyUseCase(this._repository);

  Future<SosDispatchResult> call({
    required SosServiceType serviceType,
    required String phoneNumber,
    String? notes,
    double? latitude,
    double? longitude,
    int? governorateId,
  }) {
    return _repository.requestSosEmergency(
      serviceType: serviceType,
      phoneNumber: phoneNumber,
      notes: notes,
      latitude: latitude,
      longitude: longitude,
      governorateId: governorateId,
    );
  }
}
