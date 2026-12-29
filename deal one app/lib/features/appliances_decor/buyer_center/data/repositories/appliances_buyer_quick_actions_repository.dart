// ignore_for_file: use_null_aware_elements

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/appliances_decor/buyer_center/domain/models/saved_design_model.dart';

class AppliancesBuyerQuickActionsRepository {
  final ApiClient _apiClient;

  AppliancesBuyerQuickActionsRepository(this._apiClient);

  Map<String, dynamic> _unwrapMap(dynamic data) {
    final raw = data is Map
        ? Map<String, dynamic>.from(data)
        : const <String, dynamic>{};
    return raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : raw;
  }

  // --- Module 03: Saved Designs ---

  Future<List<SavedDesignModel>> listSavedDesigns({
    int page = 1,
    int limit = 20,
    String? roomSlug,
  }) async {
    final res = await _apiClient.get(
      '/home-appliances/saved-designs',
      queryParameters: {
        'page': page,
        'limit': limit,
        if (roomSlug != null && roomSlug.isNotEmpty) 'roomSlug': roomSlug,
      },
    );
    final map = _unwrapMap(res.data);
    final list = map['items'] is List ? map['items'] as List : const [];
    return list
        .whereType<Map>()
        .map((e) => SavedDesignModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<SavedDesignModel> createSavedDesign({
    required String title,
    String? sourceLookDesignId,
    String? roomSlug,
    String? description,
    String? imageUrl,
    String? notes,
  }) async {
    final res = await _apiClient.post(
      '/home-appliances/saved-designs',
      data: {
        'title': title,
        if (sourceLookDesignId != null)
          'sourceLookDesignId': sourceLookDesignId,
        if (roomSlug != null) 'roomSlug': roomSlug,
        if (description != null) 'description': description,
        if (imageUrl != null) 'imageUrl': imageUrl,
        if (notes != null) 'notes': notes,
      },
    );
    return SavedDesignModel.fromJson(_unwrapMap(res.data));
  }

  Future<void> deleteSavedDesign(String id) async {
    await _apiClient.delete('/home-appliances/saved-designs/$id');
  }

  Future<SavedDesignModel> duplicateSavedDesign(String id) async {
    final res = await _apiClient.post(
      '/home-appliances/saved-designs/$id/duplicate',
    );
    return SavedDesignModel.fromJson(_unwrapMap(res.data));
  }

  Future<Map<String, dynamic>> toggleShareDesign(
    String id,
    bool isPublic,
  ) async {
    final res = await _apiClient.post(
      '/home-appliances/saved-designs/$id/share',
      data: {'isPublic': isPublic},
    );
    return _unwrapMap(res.data);
  }

  Future<Map<String, dynamic>> addDesignItemsToCart(String id) async {
    final res = await _apiClient.post(
      '/home-appliances/saved-designs/$id/add-to-cart',
    );
    return _unwrapMap(res.data);
  }

  // --- Module 05: Invoices & Warranties ---

  Future<List<Map<String, dynamic>>> listInvoices({
    int page = 1,
    int limit = 20,
  }) async {
    final res = await _apiClient.get(
      '/home-appliances/invoices',
      queryParameters: {'page': page, 'limit': limit},
    );
    final map = _unwrapMap(res.data);
    final list = map['items'] is List ? map['items'] as List : const [];
    return list
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<List<Map<String, dynamic>>> listWarranties({
    int page = 1,
    int limit = 20,
  }) async {
    final res = await _apiClient.get(
      '/home-appliances/warranties',
      queryParameters: {'page': page, 'limit': limit},
    );
    final map = _unwrapMap(res.data);
    final list = map['items'] is List ? map['items'] as List : const [];
    return list
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<Map<String, dynamic>> claimWarranty(
    String warrantyId,
    String issueDescription,
  ) async {
    final res = await _apiClient.post(
      '/home-appliances/warranties/$warrantyId/claim',
      data: {'issueDescription': issueDescription},
    );
    return _unwrapMap(res.data);
  }

  // --- Module 06: Returns & Refunds ---

  Future<List<Map<String, dynamic>>> listReturns({
    int page = 1,
    int limit = 20,
  }) async {
    final res = await _apiClient.get(
      '/home-appliances/returns',
      queryParameters: {'page': page, 'limit': limit},
    );
    final map = _unwrapMap(res.data);
    final list = map['items'] is List ? map['items'] as List : const [];
    return list
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<Map<String, dynamic>> cancelReturn(String returnId) async {
    final res = await _apiClient.post(
      '/home-appliances/returns/$returnId/cancel',
    );
    return _unwrapMap(res.data);
  }

  // --- Module 07: Recently Viewed ---

  Future<void> trackRecentlyViewed(String listingId) async {
    await _apiClient.post(
      '/home-appliances/recently-viewed',
      data: {'listingId': listingId},
    );
  }

  Future<List<Map<String, dynamic>>> listRecentlyViewed({
    int page = 1,
    int limit = 20,
  }) async {
    final res = await _apiClient.get(
      '/home-appliances/recently-viewed',
      queryParameters: {'page': page, 'limit': limit},
    );
    final map = _unwrapMap(res.data);
    final list = map['items'] is List ? map['items'] as List : const [];
    return list
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<void> deleteRecentlyViewedItem(String listingId) async {
    await _apiClient.delete('/home-appliances/recently-viewed/$listingId');
  }

  Future<void> clearRecentlyViewed() async {
    await _apiClient.delete('/home-appliances/recently-viewed');
  }

  // --- Module 08: Technical Support ---

  Future<List<Map<String, dynamic>>> listSupportTickets({
    int page = 1,
    int limit = 20,
  }) async {
    final res = await _apiClient.get(
      '/home-appliances/support/tickets',
      queryParameters: {'page': page, 'limit': limit},
    );
    final map = _unwrapMap(res.data);
    final list = map['items'] is List ? map['items'] as List : const [];
    return list
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<Map<String, dynamic>> createSupportTicket({
    required String subject,
    required String description,
    required String issueType,
    String? relatedOrderId,
    String? relatedListingId,
    String? relatedWarrantyId,
  }) async {
    final res = await _apiClient.post(
      '/home-appliances/support/tickets',
      data: {
        'subject': subject,
        'description': description,
        'issueType': issueType,
        if (relatedOrderId != null && relatedOrderId.isNotEmpty)
          'relatedOrderId': relatedOrderId,
        if (relatedListingId != null && relatedListingId.isNotEmpty)
          'relatedListingId': relatedListingId,
        if (relatedWarrantyId != null && relatedWarrantyId.isNotEmpty)
          'relatedWarrantyId': relatedWarrantyId,
      },
    );
    return _unwrapMap(res.data);
  }

  Future<Map<String, dynamic>> replySupportTicket(
    String ticketId,
    String message,
  ) async {
    final res = await _apiClient.post(
      '/home-appliances/support/tickets/$ticketId/reply',
      data: {'message': message},
    );
    return _unwrapMap(res.data);
  }

  Future<Map<String, dynamic>> closeSupportTicket(String ticketId) async {
    final res = await _apiClient.post(
      '/home-appliances/support/tickets/$ticketId/close',
    );
    return _unwrapMap(res.data);
  }
}

final appliancesBuyerQuickActionsRepositoryProvider =
    Provider<AppliancesBuyerQuickActionsRepository>((ref) {
      return AppliancesBuyerQuickActionsRepository(ref.read(apiClientProvider));
    });
