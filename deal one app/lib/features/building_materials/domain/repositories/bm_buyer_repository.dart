import 'package:market_space/features/building_materials/domain/entities/bm_buyer_entities.dart';

abstract class BmBuyerRepository {
  Future<Map<String, dynamic>> getUserSettings();
  Future<void> updateUserSettings(Map<String, dynamic> patch);

  Future<List<BmProjectLocation>> getProjectLocations();
  Future<void> saveProjectLocations(List<BmProjectLocation> locations);

  Future<Set<String>> getSavedSupplierIds();
  Future<void> saveSupplierIds(Set<String> ids);

  Future<List<BmBoqLineItem>> getBoqItems();
  Future<void> saveBoqItems(List<BmBoqLineItem> items);

  Future<List<BmProjectBudgetTarget>> getBudgetTargets();
  Future<void> saveBudgetTargets(List<BmProjectBudgetTarget> targets);

  Future<BmSectionSettings> getSectionSettings();
  Future<void> saveSectionSettings(BmSectionSettings settings);

  Future<BmNotificationPrefs> getNotificationPrefs();
  Future<void> saveNotificationPrefs(BmNotificationPrefs prefs);

  Future<List<BmMarketPriceEntry>> getMarketPrices();
  Future<List<BmPriceHistorySnapshot>> getPriceHistory({String? materialKey});

  Future<List<BmPurchaseRequestItem>> getMyPurchaseRequests();
  Future<void> cancelPurchaseRequest(String id);

  Future<List<BmSupportFaq>> getSupportFaqs();
  Future<List<BmSupportTicketItem>> getSupportTickets();
  Future<void> createSupportTicket({
    required String subject,
    required String message,
    String category = 'BUILDING_MATERIALS',
  });
}
