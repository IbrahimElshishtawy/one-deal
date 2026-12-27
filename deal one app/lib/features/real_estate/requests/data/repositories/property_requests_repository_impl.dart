import 'package:market_space/features/real_estate/requests/data/datasources/property_requests_remote_datasource.dart';
import 'package:market_space/features/real_estate/requests/domain/entities/property_request.dart';
import 'package:market_space/features/real_estate/requests/domain/repositories/property_requests_repository.dart';

class PropertyRequestsRepositoryImpl implements PropertyRequestsRepository {
  final PropertyRequestsRemoteDataSource remoteDataSource;

  const PropertyRequestsRepositoryImpl({required this.remoteDataSource});

  @override
  Future<PropertyRequestsPageResult> getMyRequests({
    required PropertyRequestFilterTab tab,
    int page = 1,
    int limit = 20,
  }) {
    return remoteDataSource.getMyRequests(tab: tab, page: page, limit: limit);
  }

  @override
  Future<PropertyRequest> createCustomRequest(
    CreateCustomSearchRequestParams params,
  ) {
    return remoteDataSource.createCustomRequest(params);
  }

  @override
  Future<PropertyRequest> updateCustomRequest(
    UpdateCustomSearchRequestParams params,
  ) {
    return remoteDataSource.updateCustomRequest(params);
  }

  @override
  Future<void> cancelRequest({
    required String requestId,
    required bool isCustomSearch,
    String? reason,
  }) {
    return remoteDataSource.cancelRequest(
      requestId: requestId,
      isCustomSearch: isCustomSearch,
      reason: reason,
    );
  }

  @override
  Future<List<MatchedOffer>> getMatchedOffers(String requestId) {
    return remoteDataSource.getMatchedOffers(requestId);
  }
}
