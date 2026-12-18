import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_brand_mark.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_routes.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_bottom_navigation.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_theme_data.dart';
import 'package:market_space/features/buyer_journey/application/providers/buyer_journey_provider.dart';
import 'package:market_space/features/buyer_journey/data/dto/buyer_journey_dtos.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_interest_status.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';
import 'package:market_space/features/buyer_journey/presentation/pages/buyer_journey_center_page.dart';
import 'fake_buyer_journey_repository.dart';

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

ProviderContainer _createAuthenticatedContainer(
  FakeBuyerJourneyRepository repo, {
  Future<void> Function()? onFavoritesMutated,
}) {
  return ProviderContainer(
    overrides: [
      buyerJourneyProvider.overrideWith(
        (ref) => BuyerJourneyNotifier(
          repo,
          autoLoad: true,
          onFavoritesMutated: onFavoritesMutated,
        ),
      ),
    ],
  );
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
        expect(
          DealOneNavigationRoutes.primaryItems.first.route,
          RouteNames.favorites,
        );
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

  group('Buyer Journey Center Production State, DTOs & UI', () {
    test('DTO mapper preserves Option A1 nullable interestStatus (null = UNCLASSIFIED)', () {
      final mapped = BuyerJourneyMapper.favoriteItemFromJson({
        'favoriteId': 'fav-1',
        'savedAt': '2026-12-17T10:00:00.000Z',
        'interestStatus': null,
        'privateNote': 'سعر مناسب',
        'collectionIds': ['col-1'],
        'isAvailable': true,
        'listing': {
          'id': 'listing-1',
          'title': 'شقة بالتجمع',
          'price': 4500000,
          'currency': 'EGP',
          'listingKind': 'sale',
          'availabilityStatus': 'available',
          'category': {
            'slug': 'real-estate',
            'nameAr': 'عقارات',
            'nameEn': 'Real Estate',
          },
          'governorateName': 'القاهرة',
          'cityName': 'التجمع الخامس',
          'sellerName': 'بائع موثق',
          'isVerified': true,
        },
      });

      expect(mapped.id, 'listing-1');
      expect(mapped.interestStatus, isNull);
      expect(mapped.privateNote, 'سعر مناسب');
      expect(mapped.collectionIds, ['col-1']);
    });

    test('Provider updates status (including null reset), private notes, and syncs favorites removal', () async {
      var favoritesSynced = 0;
      final repo = FakeBuyerJourneyRepository();
      final container = _createAuthenticatedContainer(
        repo,
        onFavoritesMutated: () async {
          favoritesSynced++;
        },
      );
      addTearDown(container.dispose);

      final notifier = container.read(buyerJourneyProvider.notifier);
      await notifier.loadInitial();
      final initialCount = container.read(buyerJourneyProvider).listings.length;
      expect(initialCount, greaterThanOrEqualTo(12));

      final statusOk = await notifier.updateInterestStatus(
        'bj-101',
        BuyerInterestStatus.purchased,
      );
      expect(statusOk, isTrue);

      final noteOk = await notifier.updatePrivateNote(
        'bj-101',
        'تم تأكيد الموعد',
      );
      expect(noteOk, isTrue);

      final updated = container
          .read(buyerJourneyProvider)
          .listings
          .firstWhere((e) => e.id == 'bj-101');
      expect(updated.interestStatus, BuyerInterestStatus.purchased);
      expect(updated.privateNote, 'تم تأكيد الموعد');

      // Reset to null (UNCLASSIFIED — Option A1)
      await notifier.updateInterestStatus('bj-101', null);
      final reset = container
          .read(buyerJourneyProvider)
          .listings
          .firstWhere((e) => e.id == 'bj-101');
      expect(reset.interestStatus, isNull);

      // Remove favorite triggers bidirectional sync callback
      final removed = await notifier.removeSavedListing('bj-101');
      expect(removed, isTrue);
      expect(repo.removeFavoriteCalls, 1);
      expect(favoritesSynced, 1);
      expect(container.read(buyerJourneyProvider).listings.length, initialCount - 1);
    });

    test('Provider rolls back optimistic status update on API error (no silent fake fallback)', () async {
      final repo = FakeBuyerJourneyRepository();
      final container = _createAuthenticatedContainer(repo);
      addTearDown(container.dispose);

      final notifier = container.read(buyerJourneyProvider.notifier);
      await notifier.loadInitial();
      final before = container
          .read(buyerJourneyProvider)
          .listings
          .firstWhere((e) => e.id == 'bj-101')
          .interestStatus;

      repo.shouldFailNext = true;
      final ok = await notifier.updateInterestStatus(
        'bj-101',
        BuyerInterestStatus.notInterested,
      );
      expect(ok, isFalse);

      final after = container
          .read(buyerJourneyProvider)
          .listings
          .firstWhere((e) => e.id == 'bj-101')
          .interestStatus;
      expect(after, before);
    });

    testWidgets(
      'Renders production Overview, Saved, Collections, Compare without Demo Data badge',
      (tester) async {
        final repo = FakeBuyerJourneyRepository();
        final container = _createAuthenticatedContainer(repo);
        addTearDown(container.dispose);

        await tester.pumpWidget(
          _wrapRtlDark(const BuyerJourneyCenterPage(), container: container),
        );
        await tester.pumpAndSettle();

        // Demo Data badge MUST NOT exist in production UI; refresh button exists
        expect(find.byKey(const Key('buyer_demo_data_badge')), findsNothing);
        expect(find.byKey(const Key('buyer_refresh_button')), findsOneWidget);

        // Overview tab renders
        expect(find.byKey(const Key('buyer_overview_tab')), findsOneWidget);
        expect(find.text('تقدم رحلة الشراء'), findsOneWidget);

        // Switch to Saved Listings tab & filter by category
        await tester.tap(find.byKey(const Key('buyer_section_tab_saved')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('buyer_saved_listings_tab')), findsOneWidget);

        await tester.tap(find.byKey(const Key('buyer_filter_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('sheet_cat_cars')));
        await tester.tap(find.byKey(const Key('buyer_filter_apply_btn')));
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
        expect(
          find.byKey(const Key('buyer_journey_loading_state')),
          findsOneWidget,
        );

        container
            .read(buyerJourneyProvider.notifier)
            .setViewStateMode(BuyerViewStateMode.error);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('buyer_journey_error_state')),
          findsOneWidget,
        );

        container
            .read(buyerJourneyProvider.notifier)
            .setViewStateMode(BuyerViewStateMode.empty);
        container
            .read(buyerJourneyProvider.notifier)
            .setSection(BuyerJourneySection.overview);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('buyer_journey_empty_state')),
          findsOneWidget,
        );
      },
    );
  });
}
