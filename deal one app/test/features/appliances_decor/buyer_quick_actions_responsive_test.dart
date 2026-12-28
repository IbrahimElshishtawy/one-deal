import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/buyer_center/data/repositories/appliances_buyer_quick_actions_repository.dart';
import 'package:market_space/features/appliances_decor/buyer_center/domain/models/saved_design_model.dart';
import 'package:market_space/features/appliances_decor/buyer_center/presentation/screens/appliances_recently_viewed_screen.dart';
import 'package:market_space/features/appliances_decor/buyer_center/presentation/screens/appliances_returns_screen.dart';
import 'package:market_space/features/appliances_decor/buyer_center/presentation/screens/appliances_saved_designs_screen.dart';
import 'package:market_space/features/appliances_decor/buyer_center/presentation/screens/appliances_support_screen.dart';
import 'package:market_space/features/appliances_decor/buyer_center/presentation/screens/appliances_warranty_invoices_screen.dart';

class _FakeBuyerQuickActionsRepo implements AppliancesBuyerQuickActionsRepository {
  @override
  Future<List<SavedDesignModel>> listSavedDesigns({int page = 1, int limit = 20, String? roomSlug}) async => [
        const SavedDesignModel(
          id: 'd1',
          title: 'غرفة معيشة مودرن كاملة',
          roomSlug: 'living-room',
          isPublic: false,
          items: [
            SavedDesignItemModel(
              id: 'i1',
              listingId: 'l1',
              snapshotTitle: 'تكييف شارب 1.5 حصان إنفرتر',
              currentTitle: 'تكييف شارب 1.5 حصان إنفرتر',
              currentPrice: 28500,
              quantity: 1,
              availabilityStatus: 'AVAILABLE',
            ),
          ],
        ),
      ];

  @override
  Future<List<Map<String, dynamic>>> listWarranties({int page = 1, int limit = 20}) async => [
        {
          'id': 'w1',
          'warrantyType': 'ضمان الوكيل المعتمد سنتين',
          'providerName': 'العربي جروب',
          'expiresAt': '2028-01-01T00:00:00Z',
          'effectiveStatus': 'ACTIVE',
          'isExpired': false,
          'isExpiringSoon': false,
        },
      ];

  @override
  Future<List<Map<String, dynamic>>> listInvoices({int page = 1, int limit = 20}) async => [
        {
          'id': 'inv1',
          'invoiceNumber': 'INV-2026-0001',
          'issuedAt': '2026-12-28T00:00:00Z',
          'totalAmount': 28500,
          'currency': 'EGP',
        },
      ];

  @override
  Future<List<Map<String, dynamic>>> listReturns({int page = 1, int limit = 20}) async => [
        {
          'id': 'r1',
          'referenceNumber': 'RET-1001',
          'status': 'REQUESTED',
          'reasonCode': 'DEFECTIVE',
          'quantity': 1,
          'description': 'الجهاز لا يعمل عند التوصيل',
          'history': [
            {'toStatus': 'REQUESTED', 'createdAt': '2026-12-28T10:00:00Z'},
          ],
        },
      ];

  @override
  Future<List<Map<String, dynamic>>> listRecentlyViewed({int page = 1, int limit = 20}) async => [
        {
          'listingId': 'l1',
          'isAvailable': true,
          'listing': {'id': 'l1', 'title': 'ثلاجة تورنيدو 16 قدم', 'price': 24000, 'currency': 'EGP'},
        },
      ];

  @override
  Future<List<Map<String, dynamic>>> listSupportTickets({int page = 1, int limit = 20}) async => [
        {
          'id': 't1',
          'referenceNumber': 'SUP-101',
          'subject': 'مشكلة في تركيب التكييف',
          'description': 'الفني لم يصل في الموعد المحدد',
          'status': 'OPEN',
          'responsibleParty': 'SELLER_SUPPORT',
          'responses': [
            {'sender': 'SUPPORT', 'message': 'جاري التنسيق مع المتجر'},
          ],
        },
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => Future.value(<String, dynamic>{});
}

void main() {
  const viewports = <Size>[
    Size(320, 568),
    Size(360, 800),
    Size(375, 812),
    Size(390, 844),
    Size(412, 915),
    Size(430, 932),
  ];

  final screens = <String, Widget>{
    'SavedDesigns': const AppliancesSavedDesignsScreen(),
    'WarrantyInvoices': const AppliancesWarrantyInvoicesScreen(),
    'Returns': const AppliancesReturnsScreen(),
    'RecentlyViewed': const AppliancesRecentlyViewedScreen(),
    'Support': const AppliancesSupportScreen(),
  };

  for (final entry in screens.entries) {
    testWidgets('${entry.key} renders cleanly across all 6 mobile viewports in RTL', (tester) async {
      final fakeRepo = _FakeBuyerQuickActionsRepo();

      for (final size in viewports) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appliancesBuyerQuickActionsRepositoryProvider.overrideWithValue(fakeRepo),
            ],
            child: MaterialApp(
              theme: ThemeData.dark(useMaterial3: true),
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: entry.value,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester.takeException(),
          isNull,
          reason: '${entry.key} threw layout/overflow exception at ${size.width}x${size.height}',
        );
      }

      addTearDown(tester.view.reset);
    });
  }
}
