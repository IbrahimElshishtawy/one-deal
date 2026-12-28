import 'package:market_space/core/network/api_client.dart';

/// Remote datasource for Deal One Cars & Maintenance production workflows:
/// - Dynamic Buyer/Seller Workspace Drawer
/// - My Garage (vehicles, private documents, explicit provider access grants)
/// - Vehicle History Timeline (with Data Trust & Audit Logs)
/// - Maintenance Requests, Quotations & Negotiation
/// - Repair Work Orders & Change Order Approvals
class AutomotiveGarageMaintenanceDataSource {
  final ApiClient _apiClient;

  const AutomotiveGarageMaintenanceDataSource(this._apiClient);

  Map<String, dynamic> _asMap(dynamic raw) {
    if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      if (map['data'] is Map) {
        return Map<String, dynamic>.from(map['data'] as Map);
      }
      return map;
    }
    return const <String, dynamic>{};
  }

  List<Map<String, dynamic>> _asList(dynamic raw) {
    if (raw is List) {
      return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (raw is Map && raw['data'] is List) {
      return (raw['data'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return const [];
  }

  // ---- Dynamic Workspace & Drawer ----

  Future<Map<String, dynamic>> fetchWorkspaceDrawer() async {
    final res = await _apiClient.get('/automotive/workspace/drawer');
    return _asMap(res.data);
  }

  // ---- My Garage ----

  Future<Map<String, dynamic>> fetchMyGarage({bool includeArchived = false}) async {
    final res = await _apiClient.get(
      '/automotive/garage/vehicles',
      queryParameters: {'includeArchived': includeArchived.toString()},
    );
    return _asMap(res.data);
  }

  Future<Map<String, dynamic>> createVehicle(Map<String, dynamic> payload) async {
    final res = await _apiClient.post('/automotive/garage/vehicles', data: payload);
    return _asMap(res.data);
  }

  Future<Map<String, dynamic>> fetchVehicleProfile(String vehicleId) async {
    final res = await _apiClient.get('/automotive/garage/vehicles/$vehicleId');
    return _asMap(res.data);
  }

  Future<Map<String, dynamic>> archiveVehicle(String vehicleId) async {
    final res = await _apiClient.patch('/automotive/garage/vehicles/$vehicleId/archive');
    return _asMap(res.data);
  }

  Future<Map<String, dynamic>> addVehicleDocument(
    String vehicleId,
    Map<String, dynamic> payload,
  ) async {
    final res = await _apiClient.post(
      '/automotive/garage/vehicles/$vehicleId/documents',
      data: payload,
    );
    return _asMap(res.data);
  }

  Future<Map<String, dynamic>> grantProviderAccess(
    String vehicleId,
    Map<String, dynamic> payload,
  ) async {
    final res = await _apiClient.post(
      '/automotive/garage/vehicles/$vehicleId/access-grants',
      data: payload,
    );
    return _asMap(res.data);
  }

  // ---- Vehicle History ----

  Future<Map<String, dynamic>> fetchVehicleHistory(String vehicleId) async {
    final res = await _apiClient.get('/automotive/vehicles/$vehicleId/history');
    return _asMap(res.data);
  }

  Future<Map<String, dynamic>> addHistoryRecord(
    String vehicleId,
    Map<String, dynamic> payload,
  ) async {
    final res = await _apiClient.post(
      '/automotive/vehicles/$vehicleId/history',
      data: payload,
    );
    return _asMap(res.data);
  }

  // ---- Maintenance Requests & Quotations ----

  Future<List<Map<String, dynamic>>> fetchBuyerMaintenanceRequests() async {
    final res = await _apiClient.get('/automotive/maintenance-requests/my');
    return _asList(res.data);
  }

  Future<Map<String, dynamic>> createMaintenanceRequest(
    Map<String, dynamic> payload,
  ) async {
    final res = await _apiClient.post('/automotive/maintenance-requests', data: payload);
    return _asMap(res.data);
  }

  Future<Map<String, dynamic>> acceptQuotation(String quotationId) async {
    final res = await _apiClient.post('/automotive/quotations/$quotationId/accept');
    return _asMap(res.data);
  }

  Future<Map<String, dynamic>> rejectQuotation(
    String quotationId, {
    String? reason,
  }) async {
    final res = await _apiClient.post(
      '/automotive/quotations/$quotationId/reject',
      data: {'reason': reason},
    );
    return _asMap(res.data);
  }

  Future<Map<String, dynamic>> sendBuyerCounterOffer(
    String quotationId, {
    required double proposedTotal,
    required String notes,
  }) async {
    final res = await _apiClient.post(
      '/automotive/quotations/$quotationId/buyer-counter',
      data: {'proposedTotal': proposedTotal, 'notes': notes},
    );
    return _asMap(res.data);
  }

  // ---- Repair Approval & Work Authorization ----

  Future<List<Map<String, dynamic>>> fetchBuyerWorkOrders() async {
    final res = await _apiClient.get('/automotive/work-orders/my');
    return _asList(res.data);
  }

  Future<Map<String, dynamic>> authorizeWorkOrder(String workOrderId) async {
    final res = await _apiClient.post('/automotive/work-orders/$workOrderId/authorize');
    return _asMap(res.data);
  }

  Future<Map<String, dynamic>> decideChangeOrder(
    String workOrderId,
    String changeOrderId, {
    required bool approve,
    String? decisionNotes,
  }) async {
    final res = await _apiClient.post(
      '/automotive/work-orders/$workOrderId/change-orders/$changeOrderId/decide',
      data: {'approve': approve, 'decisionNotes': decisionNotes},
    );
    return _asMap(res.data);
  }

  Future<Map<String, dynamic>> confirmWorkOrderDelivery(String workOrderId) async {
    final res = await _apiClient.post(
      '/automotive/work-orders/$workOrderId/confirm-delivery',
    );
    return _asMap(res.data);
  }
}
