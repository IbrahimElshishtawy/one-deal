import 'package:market_space/features/building_materials/data/datasources/bm_buyer_remote_datasource.dart';
import 'package:market_space/features/building_materials/domain/entities/bm_buyer_entities.dart';
import 'package:market_space/features/building_materials/domain/repositories/bm_buyer_repository.dart';

class BmBuyerRepositoryImpl implements BmBuyerRepository {
  final BmBuyerRemoteDataSource _remote;

  const BmBuyerRepositoryImpl(this._remote);

  @override
  Future<Map<String, dynamic>> getUserSettings() => _remote.fetchUserSettings();

  @override
  Future<void> updateUserSettings(Map<String, dynamic> patch) =>
      _remote.patchUserSettings(patch);

  @override
  Future<List<BmProjectLocation>> getProjectLocations() async {
    final settings = await _remote.fetchUserSettings();
    final raw = settings['bmProjectLocations'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => BmProjectLocation.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return const [];
  }

  @override
  Future<void> saveProjectLocations(List<BmProjectLocation> locations) {
    return _remote.patchUserSettings({
      'bmProjectLocations': locations.map((e) => e.toJson()).toList(),
    });
  }

  @override
  Future<Set<String>> getSavedSupplierIds() async {
    final settings = await _remote.fetchUserSettings();
    final raw = settings['bmSavedSupplierIds'];
    if (raw is List) {
      return raw.map((e) => '$e').where((e) => e.isNotEmpty).toSet();
    }
    return const <String>{};
  }

  @override
  Future<void> saveSupplierIds(Set<String> ids) {
    return _remote.patchUserSettings({'bmSavedSupplierIds': ids.toList()});
  }

  @override
  Future<List<BmBoqLineItem>> getBoqItems() async {
    final settings = await _remote.fetchUserSettings();
    final raw = settings['bmBoqItems'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => BmBoqLineItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return const [];
  }

  @override
  Future<void> saveBoqItems(List<BmBoqLineItem> items) {
    return _remote.patchUserSettings({
      'bmBoqItems': items.map((e) => e.toJson()).toList(),
    });
  }

  @override
  Future<List<BmProjectBudgetTarget>> getBudgetTargets() async {
    final settings = await _remote.fetchUserSettings();
    final raw = settings['bmBudgetTargets'];
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map(
            (e) =>
                BmProjectBudgetTarget.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList();
    }
    return const [];
  }

  @override
  Future<void> saveBudgetTargets(List<BmProjectBudgetTarget> targets) {
    return _remote.patchUserSettings({
      'bmBudgetTargets': targets.map((e) => e.toJson()).toList(),
    });
  }

  @override
  Future<BmSectionSettings> getSectionSettings() async {
    final settings = await _remote.fetchUserSettings();
    final raw = settings['bmSectionSettings'];
    if (raw is Map) {
      return BmSectionSettings.fromJson(Map<String, dynamic>.from(raw));
    }
    return const BmSectionSettings();
  }

  @override
  Future<void> saveSectionSettings(BmSectionSettings settings) {
    return _remote.patchUserSettings({'bmSectionSettings': settings.toJson()});
  }

  @override
  Future<BmNotificationPrefs> getNotificationPrefs() =>
      _remote.fetchNotificationPrefs();

  @override
  Future<void> saveNotificationPrefs(BmNotificationPrefs prefs) =>
      _remote.patchNotificationPrefs(prefs);

  @override
  Future<List<BmMarketPriceEntry>> getMarketPrices() =>
      _remote.fetchMarketPrices();

  @override
  Future<List<BmPriceHistorySnapshot>> getPriceHistory({
    String? materialKey,
  }) => _remote.fetchPriceHistory(materialKey: materialKey);

  @override
  Future<List<BmPurchaseRequestItem>> getMyPurchaseRequests() =>
      _remote.fetchMyPurchaseRequests();

  @override
  Future<void> cancelPurchaseRequest(String id) =>
      _remote.cancelPurchaseRequest(id);

  @override
  Future<List<BmSupportFaq>> getSupportFaqs() => _remote.fetchSupportFaqs();

  @override
  Future<List<BmSupportTicketItem>> getSupportTickets() =>
      _remote.fetchSupportTickets();

  @override
  Future<void> createSupportTicket({
    required String subject,
    required String message,
    String category = 'BUILDING_MATERIALS',
  }) => _remote.createSupportTicket(
    subject: subject,
    message: message,
    category: category,
  );
}
