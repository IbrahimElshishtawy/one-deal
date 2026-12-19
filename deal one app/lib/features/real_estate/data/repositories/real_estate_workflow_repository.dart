import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/providers/core_providers.dart';

class RealEstateWorkflowRepository {
  final ApiClient _apiClient;

  const RealEstateWorkflowRepository(this._apiClient);

  Future<Map<String, dynamic>> submitOffer({
    required String listingId,
    required double proposedPrice,
    required String paymentMethod,
    String currency = 'EGP',
    String? notes,
    String? idempotencyKey,
  }) async {
    final response = await _apiClient.post(
      '/real-estate/workflows/offers',
      data: {
        'listingId': listingId,
        'proposedPrice': proposedPrice,
        'paymentMethod': paymentMethod,
        'currency': currency,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
        if (idempotencyKey != null && idempotencyKey.isNotEmpty)
          'idempotencyKey': idempotencyKey,
      },
    );
    final data = response.data;
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> createRentalRequest({
    required String listingId,
    required DateTime moveInDate,
    required int leaseDurationMonths,
    double? rentalAmount,
    double? securityDeposit,
    String? paymentTerms,
    String? notes,
    String? idempotencyKey,
  }) async {
    final response = await _apiClient.post(
      '/real-estate/workflows/rentals',
      data: {
        'listingId': listingId,
        'moveInDate': moveInDate.toIso8601String().split('T').first,
        'leaseDurationMonths': leaseDurationMonths,
        'rentalAmount': ?rentalAmount,
        'securityDeposit': ?securityDeposit,
        if (paymentTerms != null && paymentTerms.isNotEmpty)
          'paymentTerms': paymentTerms,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
        if (idempotencyKey != null && idempotencyKey.isNotEmpty)
          'idempotencyKey': idempotencyKey,
      },
    );
    final data = response.data;
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> createProjectInquiry({
    required String listingId,
    required String inquiryType,
    String? projectId,
    String? unitCode,
    String? preferredPlan,
    String? notes,
    String? idempotencyKey,
  }) async {
    final response = await _apiClient.post(
      '/real-estate/workflows/project-inquiries',
      data: {
        'listingId': listingId,
        'inquiryType': inquiryType,
        'projectId': ?projectId,
        if (unitCode != null && unitCode.isNotEmpty) 'unitCode': unitCode,
        if (preferredPlan != null && preferredPlan.isNotEmpty)
          'preferredPlan': preferredPlan,
        if (notes != null && notes.isNotEmpty) 'notes': notes,
        if (idempotencyKey != null && idempotencyKey.isNotEmpty)
          'idempotencyKey': idempotencyKey,
      },
    );
    final data = response.data;
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> getWorkflowById(String workflowId) async {
    final response = await _apiClient.get(
      '/real-estate/workflows/$workflowId',
    );
    final data = response.data;
    return data is Map<String, dynamic> ? data : <String, dynamic>{};
  }
}

final realEstateWorkflowRepositoryProvider =
    Provider<RealEstateWorkflowRepository>((ref) {
      final apiClient = ref.watch(apiClientProvider);
      return RealEstateWorkflowRepository(apiClient);
    });
