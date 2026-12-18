import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/security/session_state.dart';
import 'package:market_space/features/comparison/application/providers/product_comparison_provider.dart';
import 'package:market_space/features/comparison/domain/models/comparison_models.dart';
import 'package:market_space/features/comparison/presentation/screens/product_comparison_screen.dart';
import 'package:market_space/features/favorites/presentation/providers/favorites_providers.dart';

class _FakeSessionNotifier extends SessionNotifier {
  final SessionState _initial;
  _FakeSessionNotifier(this._initial);

  @override
  SessionState build() => _initial;
}

ComparisonCandidate _carCandidate(
  String id, {
  required String title,
  required double price,
  String year = '2024',
  String mileage = '15000',
  String? transmission,
}) {
  return ComparisonCandidate(
    id: id,
    title: title,
    price: price,
    currency: 'EGP',
    listingKind: 'sale',
    categorySlug: 'cars',
    categoryNameAr: 'سيارات',
    categoryNameEn: 'Cars',
    categoryGroup: ComparisonCategoryGroup.cars,
    sellerName: 'معرض النخبة',
    isVerifiedSeller: true,
    isAvailable: true,
    availabilityStatus: 'available',
    locationLabelAr: 'القاهرة',
    attributes: {
      'year': year,
      'mileage_km': mileage,
      'transmission': ?transmission,
    },
  );
}

ComparisonCandidate _realEstateCandidate(
  String id, {
  required String title,
  required double price,
  String listingKind = 'sale',
}) {
  return ComparisonCandidate(
    id: id,
    title: title,
    price: price,
    currency: 'EGP',
    listingKind: listingKind,
    categorySlug: 'real-estate',
    categoryNameAr: 'عقارات',
    categoryNameEn: 'Real Estate',
    categoryGroup: ComparisonCategoryGroup.realEstate,
    sellerName: 'إعمار مصر',
    isVerifiedSeller: true,
    isAvailable: true,
    availabilityStatus: 'available',
    locationLabelAr: 'التجمع الخامس',
    attributes: const {'area_sqm': '180', 'rooms': '3', 'baths': '2'},
  );
}

void main() {
  group('ProductComparisonNotifier — Rules, Compatibility & Limits', () {
    test('allows 2 to 3 compatible products and enforces max 3 limit', () {
      final notifier = ProductComparisonNotifier(
        isAuthenticated: () => false,
      );

      for (var i = 1; i <= 3; i++) {
        final res = notifier.toggleCandidate(
          _carCandidate('car-$i', title: 'سيارة $i', price: 800000.0 + i * 50000),
        );
        expect(res.status, ComparisonActionStatus.added);
        expect(res.count, i);
      }

      // 4th item must be rejected with limitReached
      final fourth = notifier.toggleCandidate(
        _carCandidate('car-4', title: 'سيارة 4', price: 1200000),
      );
      expect(fourth.status, ComparisonActionStatus.limitReached);
      expect(notifier.state.count, 3);
    });

    test('prevents duplicate selection via addCandidate and toggles off via toggleCandidate', () {
      final notifier = ProductComparisonNotifier(isAuthenticated: () => false);
      final car = _carCandidate('car-1', title: 'تويوتا كورولا', price: 950000);

      expect(notifier.addCandidate(car).status, ComparisonActionStatus.added);
      expect(
        notifier.addCandidate(car).status,
        ComparisonActionStatus.alreadySelected,
      );
      expect(notifier.state.count, 1);

      expect(
        notifier.toggleCandidate(car).status,
        ComparisonActionStatus.removed,
      );
      expect(notifier.state.isEmpty, isTrue);
    });

    test('rejects incompatible categories and preserves active group', () {
      final notifier = ProductComparisonNotifier(isAuthenticated: () => false);
      notifier.toggleCandidate(
        _carCandidate('car-1', title: 'كيا سبورتاج', price: 1400000),
      );

      final mismatch = notifier.toggleCandidate(
        _realEstateCandidate('re-1', title: 'شقة بالتجمع', price: 4500000),
      );
      expect(mismatch.status, ComparisonActionStatus.incompatibleCategory);
      expect(mismatch.activeGroup, ComparisonCategoryGroup.cars);
      expect(notifier.state.count, 1);
    });

    test('supports removing individual items and clearing the list', () {
      final notifier = ProductComparisonNotifier(isAuthenticated: () => false);
      notifier.toggleCandidate(
        _carCandidate('car-1', title: 'سيارة 1', price: 900000),
      );
      notifier.toggleCandidate(
        _carCandidate('car-2', title: 'سيارة 2', price: 1100000),
      );

      notifier.remove('car-1');
      expect(notifier.state.selectedIds, {'car-2'});

      notifier.clear();
      expect(notifier.state.isEmpty, isTrue);
    });
  });

  group('ComparisonMatrixBuilder — Verified Attributes & Lowest Price Rules', () {
    test('highlights lowest price only when pricing units are equivalent', () {
      final equivalent = ComparisonMatrixBuilder.build(
        items: [
          _carCandidate('c1', title: 'سيارة أ', price: 900000, year: '2023'),
          _carCandidate('c2', title: 'سيارة ب', price: 1150000, year: '2025'),
        ],
        isArabic: true,
      );
      expect(equivalent.canHighlightLowestPrice, isTrue);
      expect(equivalent.lowestPriceListingId, 'c1');

      // Mixed sale vs rent must NOT highlight lowest price
      final nonEquivalent = ComparisonMatrixBuilder.build(
        items: [
          _realEstateCandidate(
            'r1',
            title: 'شقة للإيجار',
            price: 15000,
            listingKind: 'rent',
          ),
          _realEstateCandidate(
            'r2',
            title: 'شقة للبيع',
            price: 3500000,
            listingKind: 'sale',
          ),
        ],
        isArabic: true,
      );
      expect(nonEquivalent.canHighlightLowestPrice, isFalse);
      expect(nonEquivalent.lowestPriceListingId, isNull);
    });

    test('never invents missing specs and accurately detects differences', () {
      final matrix = ComparisonMatrixBuilder.build(
        items: [
          _carCandidate(
            'c1',
            title: 'سيارة 1',
            price: 900000,
            year: '2024',
            mileage: '10000',
            transmission: 'أوتوماتيك',
          ),
          _carCandidate(
            'c2',
            title: 'سيارة 2',
            price: 950000,
            year: '2024',
            mileage: '35000',
            // transmission intentionally missing
          ),
        ],
        isArabic: true,
      );

      final yearRow = matrix.rows.firstWhere((r) => r.key == 'spec_year');
      expect(yearRow.hasDifferences, isFalse);

      final mileageRow = matrix.rows.firstWhere(
        (r) => r.key == 'spec_mileage_km',
      );
      expect(mileageRow.hasDifferences, isTrue);

      final engineRow = matrix.rows.firstWhere((r) => r.key == 'spec_engine');
      expect(engineRow.values[0], 'أوتوماتيك');
      expect(engineRow.values[1], isNull);

      final diffOnly = matrix.filteredRows(differencesOnly: true);
      expect(diffOnly.any((r) => r.key == 'spec_year'), isFalse);
      expect(diffOnly.any((r) => r.key == 'spec_mileage_km'), isTrue);
    });
  });

  group('ProductComparisonScreen — RTL Layout, Empty State & Interactions', () {
    testWidgets('renders empty state cleanly in Arabic RTL', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWith(
              () => _FakeSessionNotifier(const SessionState.unauthenticated()),
            ),
            favoriteIdsProvider.overrideWithValue(const <String>{}),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: ProductComparisonScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('product_comparison_screen')), findsOneWidget);
      expect(find.text('لا توجد منتجات في المقارنة'), findsOneWidget);
    });

    testWidgets('renders side-by-side table, lowest price badge, diff filter, and clear in RTL dark mode', (
      tester,
    ) async {
      final notifier = ProductComparisonNotifier(isAuthenticated: () => false);
      notifier.toggleCandidate(
        _carCandidate('c1', title: 'تويوتا كورولا 2024', price: 950000, year: '2024', mileage: '12000'),
      );
      notifier.toggleCandidate(
        _carCandidate('c2', title: 'هيونداي النترا 2024', price: 1120000, year: '2024', mileage: '28000'),
      );

      await tester.binding.setSurfaceSize(const Size(375, 812));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWith(
              () => _FakeSessionNotifier(const SessionState.unauthenticated()),
            ),
            favoriteIdsProvider.overrideWithValue(const <String>{}),
            productComparisonProvider.overrideWith((_) => notifier),
          ],
          child: MaterialApp(
            theme: ThemeData.dark(),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: ProductComparisonScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('comparison_col_c1')), findsOneWidget);
      expect(find.byKey(const Key('comparison_col_c2')), findsOneWidget);
      expect(find.byKey(const Key('lowest_price_badge_c1')), findsOneWidget);
      expect(find.byKey(const Key('lowest_price_badge_c2')), findsNothing);

      // Toggle differences only
      await tester.tap(find.byKey(const Key('comparison_diff_only_toggle')));
      await tester.pumpAndSettle();

      // Clear all returns to empty state
      await tester.tap(find.byKey(const Key('comparison_clear_all_btn')));
      await tester.pumpAndSettle();
      expect(find.text('لا توجد منتجات في المقارنة'), findsOneWidget);
    });
  });
}
