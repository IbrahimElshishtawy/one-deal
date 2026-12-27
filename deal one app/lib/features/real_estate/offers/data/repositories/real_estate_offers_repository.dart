import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/real_estate/offers/domain/models/real_estate_offer_models.dart';

class RealEstateOffersRepository {
  final ApiClient _apiClient;

  const RealEstateOffersRepository(this._apiClient);

  Future<RealEstateOfferWorkflow> submitPurchaseOffer(
    Map<String, dynamic> payload,
  ) async {
    final response = await _apiClient.post(
      '/real-estate/offers/purchase',
      data: payload,
    );
    return RealEstateOfferWorkflow.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<RealEstateOfferWorkflow> submitRentalOffer(
    Map<String, dynamic> payload,
  ) async {
    final response = await _apiClient.post(
      '/real-estate/offers/rental',
      data: payload,
    );
    return RealEstateOfferWorkflow.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<RealEstateOfferWorkflow> counterPurchaseOffer(
    String workflowId,
    Map<String, dynamic> payload,
  ) async {
    final response = await _apiClient.post(
      '/real-estate/offers/$workflowId/counter/purchase',
      data: payload,
    );
    return RealEstateOfferWorkflow.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<RealEstateOfferWorkflow> counterRentalOffer(
    String workflowId,
    Map<String, dynamic> payload,
  ) async {
    final response = await _apiClient.post(
      '/real-estate/offers/$workflowId/counter/rental',
      data: payload,
    );
    return RealEstateOfferWorkflow.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<RealEstateOfferWorkflow> acceptOffer(String workflowId) async {
    final response = await _apiClient.post(
      '/real-estate/offers/$workflowId/accept',
    );
    return RealEstateOfferWorkflow.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<RealEstateOfferWorkflow> rejectOffer(
    String workflowId, {
    String? reason,
  }) async {
    final response = await _apiClient.post(
      '/real-estate/offers/$workflowId/reject',
      data: {if (reason != null && reason.isNotEmpty) 'reason': reason},
    );
    return RealEstateOfferWorkflow.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<RealEstateOfferWorkflow> withdrawOffer(
    String workflowId, {
    String? reason,
  }) async {
    final response = await _apiClient.post(
      '/real-estate/offers/$workflowId/withdraw',
      data: {if (reason != null && reason.isNotEmpty) 'reason': reason},
    );
    return RealEstateOfferWorkflow.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<Map<String, dynamic>> convertToTransaction(String workflowId) async {
    final response = await _apiClient.post(
      '/real-estate/offers/$workflowId/convert-transaction',
    );
    return response.data is Map<String, dynamic>
        ? response.data as Map<String, dynamic>
        : <String, dynamic>{};
  }

  Future<List<RealEstateOfferWorkflow>> listMyOffers({
    String? offerType,
    String? status,
  }) async {
    final response = await _apiClient.get(
      '/real-estate/offers/my',
      queryParameters: {
        if (offerType != null) 'offerType': offerType,
        if (status != null) 'status': status,
      },
    );
    final items = (response.data as Map<String, dynamic>)['items'] as List? ?? [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(RealEstateOfferWorkflow.fromJson)
        .toList();
  }

  Future<List<RealEstateOfferWorkflow>> listIncomingOffers({
    String? offerType,
    String? status,
  }) async {
    final response = await _apiClient.get(
      '/real-estate/offers/incoming',
      queryParameters: {
        if (offerType != null) 'offerType': offerType,
        if (status != null) 'status': status,
      },
    );
    final items = (response.data as Map<String, dynamic>)['items'] as List? ?? [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(RealEstateOfferWorkflow.fromJson)
        .toList();
  }

  Future<RealEstateOfferWorkflow> getOfferDetail(String workflowId) async {
    final response = await _apiClient.get('/real-estate/offers/$workflowId');
    return RealEstateOfferWorkflow.fromJson(
      response.data as Map<String, dynamic>,
    );
  }
}

final realEstateOffersRepositoryProvider =
    Provider<RealEstateOffersRepository>((ref) {
      final apiClient = ref.watch(apiClientProvider);
      return RealEstateOffersRepository(apiClient);
    });
