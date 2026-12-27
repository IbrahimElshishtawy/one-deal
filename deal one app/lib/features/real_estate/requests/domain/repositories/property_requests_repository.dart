import 'package:market_space/features/real_estate/requests/domain/entities/property_request.dart';

abstract class PropertyRequestsRepository {
  Future<PropertyRequestsPageResult> getMyRequests({
    required PropertyRequestFilterTab tab,
    int page = 1,
    int limit = 20,
  });

  Future<PropertyRequest> createCustomRequest(
    CreateCustomSearchRequestParams params,
  );

  Future<PropertyRequest> updateCustomRequest(
    UpdateCustomSearchRequestParams params,
  );

  Future<void> cancelRequest({
    required String requestId,
    required bool isCustomSearch,
    String? reason,
  });

  Future<List<MatchedOffer>> getMatchedOffers(String requestId);
}
