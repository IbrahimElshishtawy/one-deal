import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';

/// Unified remote datasource for all Automotive & Maintenance Ecosystem endpoints
/// under `/api/v1/automotive/*`.
class AutomotiveEcosystemDatasource {
  AutomotiveEcosystemDatasource(this._api);

  final ApiClient _api;

  Map<String, dynamic> _unwrapMap(Response<dynamic> res) {
    final body = res.data;
    if (body is Map<String, dynamic>) {
      final data = body['data'];
      if (data is Map<String, dynamic>) return data;
      return body;
    }
    return const <String, dynamic>{};
  }

  // ── Phase 2: My Automotive Activity ───────────────────────────────────────

  Future<Map<String, dynamic>> getFavorites({
    String? itemType,
    String? collectionId,
    int page = 1,
    int limit = 20,
  }) async {
    final res = await _api.get(
      '/automotive/activity/favorites',
      queryParameters: {
        if (itemType != null && itemType != 'all') 'itemType': itemType,
        if (collectionId != null) 'collectionId': collectionId,
        'page': page,
        'limit': limit,
      },
    );
    return _unwrapMap(res);
  }

  Future<void> removeFavorite(String listingId) async {
    await _api.delete('/automotive/activity/favorites/$listingId');
  }

  Future<void> moveFavoriteToCollection(String listingId, String collectionId) async {
    await _api.post(
      '/automotive/activity/favorites/$listingId/move-to-collection',
      data: {'collectionId': collectionId},
    );
  }

  Future<Map<String, dynamic>> getComparison() async {
    final res = await _api.get('/automotive/activity/comparisons');
    return _unwrapMap(res);
  }

  Future<Map<String, dynamic>> addOrReplaceComparisonCar(
    String listingId, {
    String? replaceListingId,
  }) async {
    final res = await _api.post(
      '/automotive/activity/comparisons/items',
      data: {
        'listingId': listingId,
        if (replaceListingId != null) 'replaceListingId': replaceListingId,
      },
    );
    return _unwrapMap(res);
  }

  Future<Map<String, dynamic>> removeComparisonCar(String listingId) async {
    final res = await _api.delete('/automotive/activity/comparisons/items/$listingId');
    return _unwrapMap(res);
  }

  Future<Map<String, dynamic>> getSearchHistory({int page = 1, int limit = 20}) async {
    final res = await _api.get(
      '/automotive/activity/search-history',
      queryParameters: {'page': page, 'limit': limit},
    );
    return _unwrapMap(res);
  }

  Future<void> deleteSearchHistoryItem(String id) async {
    await _api.delete('/automotive/activity/search-history/$id');
  }

  Future<void> clearSearchHistory() async {
    await _api.delete('/automotive/activity/search-history');
  }

  Future<Map<String, dynamic>> getViewHistory({int page = 1, int limit = 20}) async {
    final res = await _api.get(
      '/automotive/activity/view-history',
      queryParameters: {'page': page, 'limit': limit},
    );
    return _unwrapMap(res);
  }

  Future<void> deleteViewHistoryItem(String listingId) async {
    await _api.delete('/automotive/activity/view-history/$listingId');
  }

  Future<void> clearViewHistory() async {
    await _api.delete('/automotive/activity/view-history');
  }

  Future<Map<String, dynamic>> getAutomotiveConversations({
    String? contextType,
    int page = 1,
    int limit = 20,
  }) async {
    final res = await _api.get(
      '/automotive/activity/conversations',
      queryParameters: {
        if (contextType != null && contextType != 'all') 'contextType': contextType,
        'page': page,
        'limit': limit,
      },
    );
    return _unwrapMap(res);
  }

  // ── Phase 3: Car Purchase Journey ─────────────────────────────────────────

  Future<Map<String, dynamic>> getInquiries({String? status, int page = 1}) async {
    final res = await _api.get(
      '/automotive/inquiries',
      queryParameters: {
        if (status != null) 'status': status,
        'page': page,
      },
    );
    return _unwrapMap(res);
  }

  Future<Map<String, dynamic>> createInquiry({
    required String listingId,
    required String subject,
    required String question,
    double? offeredPrice,
  }) async {
    final res = await _api.post(
      '/automotive/inquiries',
      data: {
        'listingId': listingId,
        'subject': subject,
        'question': question,
        if (offeredPrice != null) 'offeredPrice': offeredPrice,
      },
    );
    return _unwrapMap(res);
  }

  Future<Map<String, dynamic>> updateInquiryStatus(
    String id, {
    required String status,
    String? cancellationReason,
  }) async {
    final res = await _api.patch(
      '/automotive/inquiries/$id/status',
      data: {
        'status': status,
        if (cancellationReason != null) 'cancellationReason': cancellationReason,
      },
    );
    return _unwrapMap(res);
  }

  Future<Map<String, dynamic>> convertInquiryToTransaction(String id) async {
    final res = await _api.post('/automotive/inquiries/$id/convert');
    return _unwrapMap(res);
  }

  Future<Map<String, dynamic>> getInspections({String? status, int page = 1}) async {
    final res = await _api.get(
      '/automotive/inspections',
      queryParameters: {
        if (status != null) 'status': status,
        'page': page,
      },
    );
    return _unwrapMap(res);
  }

  Future<Map<String, dynamic>> createInspection({
    String? listingId,
    String? vehicleId,
    String? centerName,
    String inspectionType = 'COMPREHENSIVE',
    String? scheduledAt,
    String? notes,
  }) async {
    final res = await _api.post(
      '/automotive/inspections',
      data: {
        if (listingId != null) 'listingId': listingId,
        if (vehicleId != null) 'vehicleId': vehicleId,
        if (centerName != null) 'centerName': centerName,
        'inspectionType': inspectionType,
        if (scheduledAt != null) 'scheduledAt': scheduledAt,
        if (notes != null) 'notes': notes,
      },
    );
    return _unwrapMap(res);
  }

  Future<void> cancelInspection(String id, {String? reason}) async {
    await _api.patch(
      '/automotive/inspections/$id/cancel',
      data: {if (reason != null) 'reason': reason},
    );
  }

  Future<Map<String, dynamic>> getAppointments({String? status, int page = 1}) async {
    final res = await _api.get(
      '/automotive/appointments',
      queryParameters: {
        if (status != null) 'status': status,
        'page': page,
      },
    );
    return _unwrapMap(res);
  }

  Future<Map<String, dynamic>> createAppointment({
    required String listingId,
    required String scheduledAt,
    String? locationAddress,
    String? buyerNotes,
  }) async {
    final res = await _api.post(
      '/automotive/appointments',
      data: {
        'listingId': listingId,
        'scheduledAt': scheduledAt,
        if (locationAddress != null) 'locationAddress': locationAddress,
        if (buyerNotes != null) 'buyerNotes': buyerNotes,
      },
    );
    return _unwrapMap(res);
  }

  Future<void> rescheduleAppointment(String id, String scheduledAt) async {
    await _api.patch(
      '/automotive/appointments/$id/reschedule',
      data: {'scheduledAt': scheduledAt},
    );
  }

  Future<void> cancelAppointment(String id, {String? reason}) async {
    await _api.patch(
      '/automotive/appointments/$id/cancel',
      data: {if (reason != null) 'reason': reason},
    );
  }

  Future<void> completeAppointment(
    String id, {
    String? postViewingNotes,
    int? experienceRating,
  }) async {
    await _api.patch(
      '/automotive/appointments/$id/complete',
      data: {
        if (postViewingNotes != null) 'postViewingNotes': postViewingNotes,
        if (experienceRating != null) 'experienceRating': experienceRating,
      },
    );
  }

  Future<Map<String, dynamic>> getVaultDocuments({
    String? vehicleId,
    String? documentType,
  }) async {
    final res = await _api.get(
      '/automotive/documents',
      queryParameters: {
        if (vehicleId != null) 'vehicleId': vehicleId,
        if (documentType != null) 'documentType': documentType,
      },
    );
    return _unwrapMap(res);
  }

  Future<Map<String, dynamic>> issueSignedDocumentUrl(String documentId) async {
    final res = await _api.post('/automotive/documents/$documentId/signed-url');
    return _unwrapMap(res);
  }

  Future<void> toggleDocumentShareable(String documentId, bool isShareable) async {
    await _api.patch(
      '/automotive/documents/$documentId/share',
      data: {'isShareable': isShareable},
    );
  }

  // ── Phase 4: Maintenance Ecosystem (Invoices, Warranties, Claims, Repairs) ─

  Future<Map<String, dynamic>> getInvoices({String? vehicleId, String? status}) async {
    final res = await _api.get(
      '/automotive/invoices',
      queryParameters: {
        if (vehicleId != null) 'vehicleId': vehicleId,
        if (status != null) 'status': status,
      },
    );
    return _unwrapMap(res);
  }

  Future<Map<String, dynamic>> getWarranties({String? vehicleId}) async {
    final res = await _api.get(
      '/automotive/warranties',
      queryParameters: {if (vehicleId != null) 'vehicleId': vehicleId},
    );
    return _unwrapMap(res);
  }

  Future<Map<String, dynamic>> createWarranty(Map<String, dynamic> payload) async {
    final res = await _api.post('/automotive/warranties', data: payload);
    return _unwrapMap(res);
  }

  Future<Map<String, dynamic>> getWarrantyClaims({String? status}) async {
    final res = await _api.get(
      '/automotive/warranty-claims',
      queryParameters: {if (status != null) 'status': status},
    );
    return _unwrapMap(res);
  }

  Future<Map<String, dynamic>> createWarrantyClaim({
    required String warrantyId,
    required String issueSummary,
    required String issueDescription,
    double? claimedAmount,
  }) async {
    final res = await _api.post(
      '/automotive/warranty-claims',
      data: {
        'warrantyId': warrantyId,
        'issueSummary': issueSummary,
        'issueDescription': issueDescription,
        if (claimedAmount != null) 'claimedAmount': claimedAmount,
      },
    );
    return _unwrapMap(res);
  }

  Future<Map<String, dynamic>> getRepairHistory({String? vehicleId}) async {
    final res = await _api.get(
      '/automotive/repair-history',
      queryParameters: {if (vehicleId != null) 'vehicleId': vehicleId},
    );
    return _unwrapMap(res);
  }
}
