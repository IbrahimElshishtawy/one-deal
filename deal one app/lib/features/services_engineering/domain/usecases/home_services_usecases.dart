import 'package:market_space/features/services_engineering/domain/entities/services_home_entities.dart';
import 'package:market_space/features/services_engineering/domain/repositories/home_services_repository.dart';

/// Single-responsibility UseCase: Load Home Services & Maintenance Home Feed.
class GetServicesHomeFeedUseCase {
  final HomeServicesRepository _repository;

  const GetServicesHomeFeedUseCase(this._repository);

  Future<ServicesHomeFeed> call({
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

/// Single-responsibility UseCase: Fetch filtered & paginated services list.
class GetServicesListUseCase {
  final HomeServicesRepository _repository;

  const GetServicesListUseCase(this._repository);

  Future<ServicesPageResult> call({
    required ServicesFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
  }) {
    return _repository.getServicesList(
      filters: filters,
      governorateId: governorateId,
      cityId: cityId,
      cursor: cursor,
      limit: limit,
    );
  }
}

/// Single-responsibility UseCase: Fetch verified technicians & companies.
class GetVerifiedProvidersUseCase {
  final HomeServicesRepository _repository;

  const GetVerifiedProvidersUseCase(this._repository);

  Future<List<VerifiedServiceProvider>> call({
    int? governorateId,
    bool forceRefresh = false,
  }) {
    return _repository.getVerifiedProviders(
      governorateId: governorateId,
      forceRefresh: forceRefresh,
    );
  }
}

/// Single-responsibility UseCase: Request an Urgent Home Service visit.
class RequestUrgentServiceUseCase {
  final HomeServicesRepository _repository;

  const RequestUrgentServiceUseCase(this._repository);

  Future<UrgentServiceBookingResult> call({
    required UrgentServiceType type,
    required String phoneNumber,
    String? addressNotes,
    int? governorateId,
  }) {
    return _repository.requestUrgentService(
      type: type,
      phoneNumber: phoneNumber,
      addressNotes: addressNotes,
      governorateId: governorateId,
    );
  }
}
