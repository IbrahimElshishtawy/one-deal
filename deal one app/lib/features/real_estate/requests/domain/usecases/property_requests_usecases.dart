import 'package:market_space/features/real_estate/requests/domain/entities/property_request.dart';
import 'package:market_space/features/real_estate/requests/domain/repositories/property_requests_repository.dart';

class GetMyPropertyRequestsUseCase {
  final PropertyRequestsRepository _repository;
  const GetMyPropertyRequestsUseCase(this._repository);

  Future<PropertyRequestsPageResult> call({
    required PropertyRequestFilterTab tab,
    int page = 1,
    int limit = 20,
  }) {
    return _repository.getMyRequests(tab: tab, page: page, limit: limit);
  }
}

class CreateCustomPropertyRequestUseCase {
  final PropertyRequestsRepository _repository;
  const CreateCustomPropertyRequestUseCase(this._repository);

  Future<PropertyRequest> call(CreateCustomSearchRequestParams params) {
    return _repository.createCustomRequest(params);
  }
}

class UpdateCustomPropertyRequestUseCase {
  final PropertyRequestsRepository _repository;
  const UpdateCustomPropertyRequestUseCase(this._repository);

  Future<PropertyRequest> call(UpdateCustomSearchRequestParams params) {
    return _repository.updateCustomRequest(params);
  }
}

class CancelPropertyRequestUseCase {
  final PropertyRequestsRepository _repository;
  const CancelPropertyRequestUseCase(this._repository);

  Future<void> call({
    required String requestId,
    required bool isCustomSearch,
    String? reason,
  }) {
    return _repository.cancelRequest(
      requestId: requestId,
      isCustomSearch: isCustomSearch,
      reason: reason,
    );
  }
}

class GetMatchedOffersForRequestUseCase {
  final PropertyRequestsRepository _repository;
  const GetMatchedOffersForRequestUseCase(this._repository);

  Future<List<MatchedOffer>> call(String requestId) {
    return _repository.getMatchedOffers(requestId);
  }
}
