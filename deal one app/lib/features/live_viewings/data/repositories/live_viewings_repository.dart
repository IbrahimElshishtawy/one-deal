import 'package:market_space/features/live_viewings/data/services/live_viewings_api_service.dart';
import 'package:market_space/features/live_viewings/domain/models/property_viewing_models.dart';

abstract class LiveViewingsRepository {
  Future<PaginatedViewingsResponse> listViewings(
    ViewingFilterState filter, {
    int page = 1,
    int limit = 20,
  });

  Future<PropertyViewingEntity> getViewingById(String id);

  Future<PropertyViewingEntity> createViewing(CreateViewingRequest request);

  Future<PropertyViewingEntity> updateViewing(
    String id,
    UpdateViewingRequest request,
  );

  Future<PropertyViewingEntity> cancelViewing(String id, {String? reason});

  Future<Map<String, dynamic>> bookViewing(String id, {String? notes});

  Future<Map<String, dynamic>> cancelBooking(String id, {String? reason});

  Future<ViewingBookingsListResponse> getViewingBookings(String id);

  Future<SellerViewingsResponse> getSellerViewings({
    int page = 1,
    int limit = 20,
    String? status,
    String? searchQuery,
  });

  Future<List<MyBookedViewingItem>> getMyBookedViewings({
    int page = 1,
    int limit = 20,
  });

  Future<void> reportViewing(
    String id, {
    required String reason,
    String? details,
  });
}

class LiveViewingsRepositoryImpl implements LiveViewingsRepository {
  final LiveViewingsApiService _api;

  LiveViewingsRepositoryImpl(this._api);

  @override
  Future<PaginatedViewingsResponse> listViewings(
    ViewingFilterState filter, {
    int page = 1,
    int limit = 20,
  }) =>
      _api.listViewings(filter, page: page, limit: limit);

  @override
  Future<PropertyViewingEntity> getViewingById(String id) =>
      _api.getViewingById(id);

  @override
  Future<PropertyViewingEntity> createViewing(CreateViewingRequest request) =>
      _api.createViewing(request);

  @override
  Future<PropertyViewingEntity> updateViewing(
    String id,
    UpdateViewingRequest request,
  ) =>
      _api.updateViewing(id, request);

  @override
  Future<PropertyViewingEntity> cancelViewing(String id, {String? reason}) =>
      _api.cancelViewing(id, reason: reason);

  @override
  Future<Map<String, dynamic>> bookViewing(String id, {String? notes}) =>
      _api.bookViewing(id, notes: notes);

  @override
  Future<Map<String, dynamic>> cancelBooking(String id, {String? reason}) =>
      _api.cancelBooking(id, reason: reason);

  @override
  Future<ViewingBookingsListResponse> getViewingBookings(String id) =>
      _api.getViewingBookings(id);

  @override
  Future<SellerViewingsResponse> getSellerViewings({
    int page = 1,
    int limit = 20,
    String? status,
    String? searchQuery,
  }) =>
      _api.getSellerViewings(
        page: page,
        limit: limit,
        status: status,
        searchQuery: searchQuery,
      );

  @override
  Future<List<MyBookedViewingItem>> getMyBookedViewings({
    int page = 1,
    int limit = 20,
  }) =>
      _api.getMyBookedViewings(page: page, limit: limit);

  @override
  Future<void> reportViewing(
    String id, {
    required String reason,
    String? details,
  }) =>
      _api.reportViewing(id, reason: reason, details: details);
}
