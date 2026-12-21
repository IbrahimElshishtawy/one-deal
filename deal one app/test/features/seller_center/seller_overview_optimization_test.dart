import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/seller_center/application/providers/seller_center_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/presentation/widgets/seller_dashboard_tab.dart';

SellerDashboardEntity _sampleDashboard({
  int listingsCount = 5,
  int conversationsCount = 5,
}) {
  final now = DateTime.now();
  return SellerDashboardEntity(
    summary: const SellerDashboardSummaryEntity(
      totalAds: 1241,
      activeAds: 42,
      pendingAds: 3,
      rejectedAds: 1,
      soldOrRentedAds: 12,
      draftAds: 4,
      totalViews: 5744,
      totalFavorites: 310,
      totalContacts: 89,
      totalConversations: 25,
      unreadConversations: 2,
      pendingInquiries: 7,
      completedDealsCount: 15,
      totalDealsCount: 20,
    ),
    topListings: List.generate(
      listingsCount,
      (i) => SellerListingItemEntity(
        id: 'ad-$i',
        title: 'عقار مميز رقم $i',
        price: 2500000,
        currency: 'EGP',
        listingKind: 'sale',
        publicationStatus: 'published',
        moderationStatus: 'approved',
        availabilityStatus: 'available',
        categorySlug: 'real-estate',
        categoryNameAr: 'عقارات',
        categoryNameEn: 'Real Estate',
        viewsCount: 1500 - i * 100,
        favoritesCount: 20,
        inquiriesCount: 5,
        contactRevealsCount: 3,
      ),
    ),
    recentConversations: List.generate(
      conversationsCount,
      (i) => SellerInboxConversationEntity(
        id: 'conv-$i',
        listingId: 'ad-$i',
        listingTitle: 'فيلا للبيع في التجمع الخامس #$i',
        listingPrice: 5000000,
        customerUserId: 'user-$i',
        customerName: 'أحمد محمد $i',
        lastMessageText: 'نعم، تحت أمرك $i',
        lastMessageAt: now.subtract(Duration(minutes: (i + 1) * 10)),
        unreadCount: i == 0 ? 2 : 0,
      ),
    ),
    recentActivities: const [],
  );
}

void main() {
  group('Seller Dashboard Formatting Helpers', () {
    test('formats counts with thousands separators', () {
      expect(formatSellerDashboardCount(5744), '5,744');
      expect(formatSellerDashboardCount(1241), '1,241');
      expect(formatSellerDashboardCount(0), '0');
    });

    test('formats relative conversation timestamps accurately', () {
      final now = DateTime(2026, 12, 21, 17, 0);
      expect(
        formatRelativeConversationTime(now, isArabic: true, now: now),
        'الآن',
      );
      expect(
        formatRelativeConversationTime(
          now.subtract(const Duration(minutes: 10)),
          isArabic: true,
          now: now,
        ),
        'منذ 10 د',
      );
      expect(
        formatRelativeConversationTime(
          now.subtract(const Duration(hours: 1)),
          isArabic: true,
          now: now,
        ),
        'منذ ساعة',
      );
      expect(
        formatRelativeConversationTime(
          now.subtract(const Duration(days: 1)),
          isArabic: true,
          now: now,
        ),
        'أمس',
      );
    });
  });

  group('SellerDashboardTab UI/UX Optimization', () {
    testWidgets(
      'removes duplicate add button & CRM label, formats numbers, compacts statuses, limits top 3 ads & conversations',
      (tester) async {
        int? jumpedTab;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sellerDashboardProvider.overrideWith(
                (ref) async => _sampleDashboard(),
              ),
            ],
            child: MaterialApp(
              theme: ThemeData.dark(),
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: Scaffold(
                  body: SellerDashboardTab(
                    onJumpToTab: (t) => jumpedTab = t,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Duplicate "+ إعلان جديد" button removed
        expect(find.text('إعلان جديد'), findsNothing);

        // CRM abbreviation removed
        expect(find.text('صفقات مكتملة (CRM)'), findsNothing);
        expect(find.text('صفقات مكتملة'), findsOneWidget);

        // Numbers formatted with thousands separators
        expect(find.text('5,744'), findsOneWidget);
        expect(find.text('42 / 1,241'), findsOneWidget);

        // Compact single horizontal row for 4 property statuses
        expect(
          find.byKey(const Key('seller_overview_status_row')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('status_tile_pending')), findsOneWidget);
        expect(find.byKey(const Key('status_tile_rejected')), findsOneWidget);
        expect(find.byKey(const Key('status_tile_sold')), findsOneWidget);
        expect(find.byKey(const Key('status_tile_drafts')), findsOneWidget);

        // Clicking status tile navigates to listings tab
        await tester.tap(find.byKey(const Key('status_tile_pending')));
        await tester.pump();
        expect(jumpedTab, 1);

        // Ad Performance capped at TOP 3
        expect(find.byKey(const Key('overview_perf_item_ad-0')), findsOneWidget);
        expect(find.byKey(const Key('overview_perf_item_ad-1')), findsOneWidget);
        expect(find.byKey(const Key('overview_perf_item_ad-2')), findsOneWidget);
        expect(find.byKey(const Key('overview_perf_item_ad-3')), findsNothing);

        // Recent Conversations capped at TOP 3 with unified 3-line structure
        await tester.drag(find.byType(ListView), const Offset(0, -400));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('overview_conv_item_conv-0')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('overview_conv_item_conv-1')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('overview_conv_item_conv-2')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('overview_conv_item_conv-3')),
          findsNothing,
        );
        expect(find.text('فيلا للبيع في التجمع الخامس #0'), findsOneWidget);
        expect(find.text('نعم، تحت أمرك 0'), findsOneWidget);
      },
    );

    testWidgets('renders empty states cleanly when no ads or conversations', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sellerDashboardProvider.overrideWith(
              (ref) async => _sampleDashboard(
                listingsCount: 0,
                conversationsCount: 0,
              ),
            ),
          ],
          child: MaterialApp(
            theme: ThemeData.dark(),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: SellerDashboardTab(onJumpToTab: (_) {}),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('لم تقم بإضافة إعلانات بعد.'), findsOneWidget);
      expect(find.text('لا توجد محادثات عملاء حتى الآن.'), findsOneWidget);
    });
  });
}
