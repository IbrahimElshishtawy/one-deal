import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/building_materials/application/providers/bm_buyer_providers.dart';
import 'package:market_space/features/building_materials/domain/entities/bm_buyer_entities.dart';
import 'package:market_space/features/building_materials/domain/repositories/bm_buyer_repository.dart';
import 'package:market_space/features/building_materials/presentation/pages/buyer/bm_buyer_pages.dart';

class _FakeBmBuyerRepository implements BmBuyerRepository {
  List<BmProjectLocation> locations = const [
    BmProjectLocation(
      id: 'loc-1',
      title: 'موقع التجمع الخامس',
      governorate: 'القاهرة',
      city: 'القاهرة الجديدة',
      address: 'شارع التسعين الجنوبي',
      isDefault: true,
    ),
  ];
  Set<String> savedSuppliers = {'sup-1'};
  List<BmBoqLineItem> boqItems = const [
    BmBoqLineItem(
      id: 'boq-1',
      name: 'حديد تسليح 16 مم',
      category: 'حديد وأسمنت',
      unit: 'طن',
      quantity: 10,
      estimatedUnitPrice: 38500,
    ),
  ];
  List<BmProjectBudgetTarget> budgets = const [
    BmProjectBudgetTarget(
      projectId: 'p-1',
      projectTitle: 'مشروع فيلا التجمع',
      allocatedBudget: 500000,
    ),
  ];
  BmSectionSettings sectionSettings = const BmSectionSettings();
  BmNotificationPrefs notificationPrefs = const BmNotificationPrefs();

  @override
  Future<Map<String, dynamic>> getUserSettings() async => const {};
  @override
  Future<void> updateUserSettings(Map<String, dynamic> patch) async {}
  @override
  Future<List<BmProjectLocation>> getProjectLocations() async => locations;
  @override
  Future<void> saveProjectLocations(List<BmProjectLocation> next) async {
    locations = next;
  }

  @override
  Future<Set<String>> getSavedSupplierIds() async => savedSuppliers;
  @override
  Future<void> saveSupplierIds(Set<String> ids) async {
    savedSuppliers = ids;
  }

  @override
  Future<List<BmBoqLineItem>> getBoqItems() async => boqItems;
  @override
  Future<void> saveBoqItems(List<BmBoqLineItem> items) async {
    boqItems = items;
  }

  @override
  Future<List<BmProjectBudgetTarget>> getBudgetTargets() async => budgets;
  @override
  Future<void> saveBudgetTargets(List<BmProjectBudgetTarget> targets) async {
    budgets = targets;
  }

  @override
  Future<BmSectionSettings> getSectionSettings() async => sectionSettings;
  @override
  Future<void> saveSectionSettings(BmSectionSettings settings) async {
    sectionSettings = settings;
  }

  @override
  Future<BmNotificationPrefs> getNotificationPrefs() async => notificationPrefs;
  @override
  Future<void> saveNotificationPrefs(BmNotificationPrefs prefs) async {
    notificationPrefs = prefs;
  }

  @override
  Future<List<BmMarketPriceEntry>> getMarketPrices() async => const [
    BmMarketPriceEntry(
      key: 'rebar_steel',
      nameAr: 'حديد تسليح',
      nameEn: 'Rebar Steel',
      price: 38500,
      unitAr: 'ج/طن',
      unitEn: 'EGP/Ton',
      changePercent: 1.2,
      trend: 'up',
      updatedAt: '2026-12-29T10:00:00Z',
    ),
  ];

  @override
  Future<List<BmPriceHistorySnapshot>> getPriceHistory({
    String? materialKey,
  }) async => [
    BmPriceHistorySnapshot(
      recordedAt: '2026-12-29T10:00:00Z',
      items: await getMarketPrices(),
    ),
  ];

  @override
  Future<List<BmPurchaseRequestItem>> getMyPurchaseRequests() async => const [
    BmPurchaseRequestItem(
      id: 'pr-1',
      listingId: 'lst-1',
      title: 'طلب شراء أسمنت بورتلاندي',
      status: 'PENDING',
      offeredPrice: 2950,
      quantity: 20,
    ),
  ];

  @override
  Future<void> cancelPurchaseRequest(String id) async {}

  @override
  Future<List<BmSupportFaq>> getSupportFaqs() async => const [
    BmSupportFaq(
      id: 'faq-1',
      question: 'كيف أطلب تسعير لمقايسة مشروع؟',
      answer: 'من خلال صفحة BOQ أو طلب تسعير جديد.',
    ),
  ];

  @override
  Future<List<BmSupportTicketItem>> getSupportTickets() async => const [
    BmSupportTicketItem(
      id: 'tk-1',
      subject: 'استفسار عن موعد التوريد',
      status: 'OPEN',
    ),
  ];

  @override
  Future<void> createSupportTicket({
    required String subject,
    required String message,
    String category = 'general',
  }) async {}
}

void main() {
  Widget wrap(Widget child, _FakeBmBuyerRepository repo) {
    return ProviderScope(
      overrides: [bmBuyerRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(
        theme: ThemeData.dark(),
        home: Directionality(textDirection: TextDirection.rtl, child: child),
      ),
    );
  }

  testWidgets('Project Locations page renders live locations in RTL', (
    tester,
  ) async {
    final repo = _FakeBmBuyerRepository();
    await tester.pumpWidget(
      wrap(const BuildingMaterialsProjectLocationsPage(), repo),
    );
    await tester.pumpAndSettle();
    expect(find.text('عناوين مواقع المشاريع'), findsOneWidget);
    expect(find.text('موقع التجمع الخامس'), findsOneWidget);
    expect(find.text('افتراضي'), findsOneWidget);
  });

  testWidgets('Project BOQ page calculates grand total accurately', (
    tester,
  ) async {
    final repo = _FakeBmBuyerRepository();
    await tester.pumpWidget(
      wrap(const BuildingMaterialsProjectBoqPage(), repo),
    );
    await tester.pumpAndSettle();
    expect(find.text('قوائم احتياجات المشروع (BOQ)'), findsOneWidget);
    expect(find.text('حديد تسليح 16 مم'), findsOneWidget);
    // 10 * 38500 = 385000
    expect(find.text('385000 ج.م'), findsOneWidget);
  });

  testWidgets('Price Index & Price History pages render live market data', (
    tester,
  ) async {
    final repo = _FakeBmBuyerRepository();
    await tester.pumpWidget(
      wrap(const BuildingMaterialsPriceIndexPage(), repo),
    );
    await tester.pumpAndSettle();
    expect(find.text('مؤشر أسعار مواد البناء'), findsOneWidget);
    expect(find.text('حديد تسليح'), findsOneWidget);

    await tester.pumpWidget(
      wrap(const BuildingMaterialsPriceHistoryPage(), repo),
    );
    await tester.pumpAndSettle();
    expect(find.text('سجل تغير الأسعار'), findsOneWidget);
    expect(find.text('تحديث بتاريخ 2026-12-29'), findsOneWidget);
  });

  testWidgets('Section & Notification Settings & Support & Switch pages render', (
    tester,
  ) async {
    final repo = _FakeBmBuyerRepository();
    for (final page in const [
      BuildingMaterialsSectionSettingsPage(),
      BuildingMaterialsNotificationSettingsPage(),
      BuildingMaterialsSupportHelpPage(),
      BuildingMaterialsSwitchToSellerPage(),
      BuildingMaterialsPurchaseRequestsPage(),
    ]) {
      await tester.pumpWidget(wrap(page, repo));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
