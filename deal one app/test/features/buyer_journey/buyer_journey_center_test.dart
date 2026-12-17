import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_brand_mark.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_routes.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_bottom_navigation.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_theme_data.dart';
import 'package:market_space/features/buyer_journey/application/providers/buyer_journey_provider.dart';
import 'package:market_space/features/buyer_journey/data/mock/buyer_journey_mock_data.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_interest_status.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';
import 'package:market_space/features/buyer_journey/presentation/pages/buyer_journey_center_page.dart';

Widget _wrapRtlDark(Widget child, {ProviderContainer? container}) {
  final inner = MaterialApp(
    theme: AppThemeData.lightTheme,
    darkTheme: AppThemeData.darkTheme,
    themeMode: ThemeMode.dark,
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: child,
    ),
  );
  if (container != null) {
    return UncontrolledProviderScope(container: container, child: inner);
  }
  return ProviderScope(child: inner);
}

void main() {
  group('Buyer & Seller Bottom Navigation', () {
    testWidgets(
      'Buyer nav displays المفضلة with textless brand mark and no Deal One text',
      (tester) async {
        await tester.pumpWidget(
          _wrapRtlDark(
            Scaffold(
              bottomNavigationBar: DealOneBottomNavigation(
                items: DealOneNavigationRoutes.primaryItems,
                activeIndex: 0,
                onTabSelected: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('المفضلة'), findsOneWidget);
        expect(find.byType(DealOneBrandMark), findsOneWidget);
        expect(find.textContaining('Deal One'), findsNothing);
        expect(find.textContaining('DEAL ONE'), findsNothing);
        expect(DealOneNavigationRoutes.primaryItems.first.route, RouteNames.favorites);
      },
    );

    testWidgets(
      'Approved Seller nav retains Seller Center in slot 0',
      (tester) async {
        await tester.pumpWidget(
          _wrapRtlDark(
            Scaffold(
              bottomNavigationBar: DealOneBottomNavigation(
                items: DealOneNavigationRoutes.sellerPrimaryItems,
                activeIndex: 0,
                onTabSelected: (_) {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('الإعلانات'), findsOneWidget);
        expect(
          DealOneNavigationRoutes.sellerPrimaryItems.first.route,
          RouteNames.sellerCenter,
        );
        expect(find.byType(DealOneBrandMark), findsNothing);
      },
    );
  });

  group('Buyer Journey Center State & UI', () {
    test('Mock dataset covers all 6 canonical categories and 6 interest statuses', () {
      expect(BuyerJourneyMockRepository.categories.length, 6);
      final listings = BuyerJourneyMockRepository.initialSavedListings();
      final representedCategories = listings.map((l) => l.categorySlug).toSet();
      final representedStatuses = listings.map((l) => l.interestStatus).toSet();

      expect(representedCategories.length, 6);
      expect(representedStatuses.length, BuyerInterestStatus.values.length);
    });

    test('Provider preserves favorites, status updates, and private notes independently', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final notifier = container.read(buyerJourneyProvider.notifier);
      final initialCount = container.read(buyerJourneyProvider).listings.length;
      expect(initialCount, greaterThanOrEqualTo(12));

      notifier.updateInterestStatus('bj-101', BuyerInterestStatus.purchased);
      notifier.updatePrivateNote('bj-101', 'تم تأكيد الموعد');

      final updated = container
          .read(buyerJourneyProvider)
          .listings
          .firstWhere((e) => e.id == 'bj-101');
      expect(updated.interestStatus, BuyerInterestStatus.purchased);
      expect(updated.privateNote, 'تم تأكيد الموعد');
      expect(container.read(buyerJourneyProvider).listings.length, initialCount);
    });

    testWidgets(
      'Renders Overview, Saved Listings, Collections, Compare, and Empty/Loading/Error states',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          _wrapRtlDark(const BuyerJourneyCenterPage(), container: container),
        );
        await tester.pumpAndSettle();

        // Demonstrative badge visible
        expect(find.byKey(const Key('buyer_demo_data_badge')), findsOneWidget);
        expect(find.text('بيانات توضيحية'), findsOneWidget);

        // Overview tab renders
        expect(find.byKey(const Key('buyer_overview_tab')), findsOneWidget);
        expect(find.text('تقدم رحلة الشراء'), findsOneWidget);

        // Switch to Saved Listings tab & filter by category
        await tester.tap(find.byKey(const Key('buyer_section_tab_saved')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('buyer_saved_listings_tab')), findsOneWidget);

        await tester.tap(find.byKey(const Key('buyer_cat_chip_cars')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('buyer_saved_card_bj-103')), findsOneWidget);
        expect(find.byKey(const Key('buyer_saved_card_bj-101')), findsNothing);

        // Switch to Collections tab
        await tester.tap(find.byKey(const Key('buyer_section_tab_collections')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('buyer_collections_tab')), findsOneWidget);

        // Switch to Compare tab
        await tester.tap(find.byKey(const Key('buyer_section_tab_compare')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('buyer_comparison_tab')), findsOneWidget);

        // Verify Loading, Error, and Empty states
        container
            .read(buyerJourneyProvider.notifier)
            .setViewStateMode(BuyerViewStateMode.loading);
        await tester.pump();
        expect(find.byKey(const Key('buyer_journey_loading_state')), findsOneWidget);

        container
            .read(buyerJourneyProvider.notifier)
            .setViewStateMode(BuyerViewStateMode.error);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('buyer_journey_error_state')), findsOneWidget);

        container
            .read(buyerJourneyProvider.notifier)
            .setViewStateMode(BuyerViewStateMode.empty);
        container
            .read(buyerJourneyProvider.notifier)
            .setSection(BuyerJourneySection.overview);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('buyer_journey_empty_state')), findsOneWidget);
      },
    );
  });
}
