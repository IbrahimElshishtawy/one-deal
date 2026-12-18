import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/theme/app_theme_data.dart';
import 'package:market_space/features/buyer_journey/application/providers/buyer_journey_provider.dart';
import 'package:market_space/features/buyer_journey/data/dto/buyer_journey_dtos.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_interest_status.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';
import 'package:market_space/features/buyer_journey/presentation/pages/buyer_journey_center_page.dart';
import 'package:market_space/features/comparison/application/providers/product_comparison_provider.dart';
import 'package:market_space/features/comparison/domain/models/comparison_models.dart';
import 'fake_buyer_journey_repository.dart';

BuyerSavedListing _savedItem({
  required String id,
  required String title,
  required double price,
  String categoryId = '',
  String? parentCategoryId,
  required String categorySlug,
  String? parentCategorySlug,
  bool isAvailable = true,
  BuyerInterestStatus? interestStatus,
  DateTime? savedAt,
}) {
  final meta = BuyerCategoryCatalog.resolveHierarchy(
    categoryId: categoryId,
    parentCategoryId: parentCategoryId,
    parentSlug: parentCategorySlug,
    slug: categorySlug,
  );
  final ts = savedAt ?? DateTime(2026, 12, 18, 10, 0);
  return BuyerSavedListing(
    id: id,
    title: title,
    categoryId: categoryId,
    parentCategoryId: parentCategoryId,
    categorySlug: meta.slug,
    rawCategorySlug: categorySlug,
    parentCategorySlug: parentCategorySlug,
    categoryNameAr: meta.nameAr,
    categoryNameEn: meta.nameEn,
    price: price,
    listingKind: 'sale',
    isAvailable: isAvailable,
    availabilityStatus: isAvailable ? 'available' : 'sold',
    cityAr: 'القاهرة',
    governorateAr: 'القاهرة',
    sellerName: 'بائع معتمد',
    isVerifiedSeller: true,
    interestStatus: interestStatus,
    savedAt: ts,
    lastUpdatedAt: ts,
    accentColor: meta.accentColor,
    categoryIcon: meta.icon,
  );
}

void main() {
  group('Favorites Center — Category Hierarchy, Statistics & Weighted Progress', () {
    test('maps subcategory & parent category JSON into canonical 6 category buckets', () {
      final cooker = BuyerJourneyMapper.favoriteItemFromJson({
        'favoriteId': 'f1',
        'savedAt': '2026-12-18T10:00:00.000Z',
        'interestStatus': null,
        'listing': {
          'id': 'l1',
          'title': 'بوتاجاز تكنوجاز',
          'price': 9500,
          'availabilityStatus': 'available',
          'category': {
            'id': 'ac7b5715-3def-41ca-95d3-5ec6c0c43371',
            'slug': 'cookers-ovens',
            'nameAr': 'أفران وبوتاجازات',
            'nameEn': 'Ovens & Cookers',
            'parentId': 'd35dd0e2-0556-487a-921d-ee9ffffabd41',
            'parent': {
              'id': 'd35dd0e2-0556-487a-921d-ee9ffffabd41',
              'slug': 'electronics-appliances',
              'nameAr': 'الأجهزة الكهربائية والمنزلية',
              'nameEn': 'Electronics & Home Appliances',
            },
          },
        },
      });

      final villa = BuyerJourneyMapper.favoriteItemFromJson({
        'favoriteId': 'f2',
        'savedAt': '2026-12-18T11:00:00.000Z',
        'interestStatus': 'INTERESTED',
        'listing': {
          'id': 'l2',
          'title': 'فيلا بالشيخ زايد',
          'price': 8500000,
          'availabilityStatus': 'available',
          'category': {
            'id': '9b70cee2-73a0-42e9-bbea-c595028bd42c',
            'slug': 'villas-for-sale',
            'nameAr': 'فلل للبيع',
            'nameEn': 'Villas for Sale',
            'parentId': '3225f217-45d4-45dc-976f-200eadca74cd',
          },
        },
      });

      final missingCat = BuyerJourneyMapper.favoriteItemFromJson({
        'favoriteId': 'f3',
        'savedAt': '2026-12-18T12:00:00.000Z',
        'listing': {
          'id': 'l3',
          'title': 'إعلان بدون فئة',
          'price': 500,
        },
      });

      expect(cooker.categorySlug, 'home-appliances');
      expect(villa.categorySlug, 'real-estate');
      expect(missingCat.categorySlug, 'other');

      final state = BuyerJourneyState(listings: [cooker, villa, missingCat]);
      final summary = state.summary;
      expect(summary.totalSaved, 3);
      expect(summary.categoryCounts['home-appliances'], 1);
      expect(summary.categoryCounts['real-estate'], 1);
      expect(summary.unclassifiedCount, 2);
      expect(summary.interestedCount, 1);
      // Weighted progress: (0.0 + 0.25 + 0.0) / 3 = 0.0833...
      expect(summary.journeyProgress, closeTo(0.25 / 3, 0.001));
    });

    test('deduplicates duplicate listing IDs and combines AND filters + sorting + search', () {
      final carAvail = _savedItem(
        id: 'c1',
        title: 'تويوتا كورولا 2024',
        price: 950000,
        categorySlug: 'used-cars',
        parentCategorySlug: 'vehicles',
        isAvailable: true,
        interestStatus: BuyerInterestStatus.interested,
        savedAt: DateTime(2026, 12, 18, 9),
      );
      final carSold = _savedItem(
        id: 'c2',
        title: 'هيونداي النترا 2022',
        price: 750000,
        categorySlug: 'cars',
        isAvailable: false,
        interestStatus: BuyerInterestStatus.interested,
        savedAt: DateTime(2026, 12, 17, 9),
      );
      final appliance = _savedItem(
        id: 'a1',
        title: 'غسالة زانوسي',
        price: 18000,
        categorySlug: 'washing-machines',
        parentCategorySlug: 'electronics-appliances',
        isAvailable: true,
        interestStatus: null,
        savedAt: DateTime(2026, 12, 19, 9),
      );

      final state = BuyerJourneyState(
        listings: [carAvail, carAvail, carSold, appliance], // intentional duplicate
        selectedCategorySlug: 'cars',
        availabilityFilter: BuyerAvailabilityFilter.available,
        selectedStatusFilter: BuyerInterestStatus.interested,
        sortOption: BuyerSortOption.priceLowToHigh,
        searchQuery: 'كورولا',
      );

      expect(state.summary.totalSaved, 3);
      expect(state.summary.categoryCounts['cars'], 2);
      expect(state.summary.categoryCounts['home-appliances'], 1);
      expect(state.activeFilterCount, 4); // category + availability + status + sort (search excluded)
      expect(state.filteredListings.map((e) => e.id), ['c1']);

      // Oldest sort check
      final oldestState = BuyerJourneyState(
        listings: [carAvail, carSold, appliance],
        sortOption: BuyerSortOption.oldestSaved,
      );
      expect(oldestState.filteredListings.map((e) => e.id), ['c2', 'c1', 'a1']);
    });
  });

  group('Favorites Center UI — Smart Filter Sheet, Live Compare Count & Zero Overflow', () {
    testWidgets('shows live comparison count, saved status, and applies/cancels Smart Filter Sheet', (
      tester,
    ) async {
      final seedListings = [
        _savedItem(
          id: 'c1',
          title: 'تويوتا كورولا',
          price: 950000,
          categorySlug: 'cars',
          isAvailable: true,
          interestStatus: BuyerInterestStatus.interested,
        ),
        _savedItem(
          id: 'a1',
          title: 'غسالة زانوسي',
          price: 18000,
          categorySlug: 'washing-machines',
          parentCategorySlug: 'electronics-appliances',
          isAvailable: false,
          interestStatus: null,
        ),
      ];
      final repo = FakeBuyerJourneyRepository(initialListings: seedListings);

      final compNotifier = ProductComparisonNotifier(
        isAuthenticated: () => false,
      );
      compNotifier.toggleCandidate(
        ComparisonCandidate.fromBuyerSavedListing(seedListings.first),
      );

      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final container = ProviderContainer(
        overrides: [
          buyerJourneyProvider.overrideWith(
            (_) => BuyerJourneyNotifier(repo, autoLoad: true),
          ),
          productComparisonProvider.overrideWith((_) => compNotifier),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppThemeData.darkTheme,
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: MediaQuery(
                data: MediaQueryData(
                  size: Size(360, 780),
                  textScaler: TextScaler.linear(1.2),
                ),
                child: BuyerJourneyCenterPage(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Overview shows live 1/3 comparison count & Saved (محفوظ (1)) status pill without overflow
      expect(find.text('1/3'), findsOneWidget);
      expect(find.byKey(const Key('overview_status_chip_saved')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Switch to Saved tab
      await tester.tap(find.byKey(const Key('buyer_section_tab_saved')));
      await tester.pumpAndSettle();

      // Active filter row hidden when no filters applied
      expect(find.byKey(const Key('buyer_active_filters_row')), findsNothing);
      expect(find.byKey(const Key('buyer_active_filter_badge')), findsNothing);

      // Open Smart Filter Bottom Sheet, select Cars, then CANCEL — state must NOT mutate
      await tester.tap(find.byKey(const Key('buyer_filter_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sheet_cat_cars')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('buyer_filter_close_btn')));
      await tester.pumpAndSettle();
      expect(container.read(buyerJourneyProvider).activeFilterCount, 0);

      // Open again, select Cars + Available, tap APPLY
      await tester.tap(find.byKey(const Key('buyer_filter_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sheet_cat_cars')));
      await tester.ensureVisible(find.byKey(const Key('sheet_avail_available')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sheet_avail_available')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('buyer_filter_apply_btn')));
      await tester.pumpAndSettle();

      expect(container.read(buyerJourneyProvider).activeFilterCount, 2);
      expect(find.byKey(const Key('buyer_active_filter_badge')), findsOneWidget);
      expect(find.byKey(const Key('buyer_active_filters_row')), findsOneWidget);
      expect(find.byKey(const Key('buyer_saved_card_c1')), findsOneWidget);
      expect(find.byKey(const Key('buyer_saved_card_a1')), findsNothing);

      // Clear All removes filters
      await tester.tap(find.byKey(const Key('buyer_clear_all_filters_btn')));
      await tester.pumpAndSettle();
      expect(container.read(buyerJourneyProvider).activeFilterCount, 0);
      expect(find.byKey(const Key('buyer_active_filters_row')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
