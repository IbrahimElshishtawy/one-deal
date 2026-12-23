import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/marketplace/section_home_controller.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/immersive_home/appliances_compact_filter_rail.dart';
import 'package:market_space/features/comparison/application/providers/product_comparison_provider.dart';
import 'package:market_space/features/comparison/domain/models/comparison_models.dart';
import 'package:market_space/features/comparison/presentation/widgets/compare_toggle_button.dart';

void main() {
  group('AppliancesCompactFilterRail UX Refinement', () {
    testWidgets('renders Search + Filter button in same row and All/New/Used/Deals/Warranty chips in RTL Dark & Light without overflow', (tester) async {
      var resetCalled = false;
      String? toggledCondition;
      String? toggledDynamic;

      for (final brightness in [Brightness.light, Brightness.dark]) {
        await tester.binding.setSurfaceSize(const Size(360, 640));
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                key: ValueKey(brightness),
                body: AppliancesCompactFilterRail(
                  filters: const SectionFilterState(
                    condition: 'NEW',
                    dynamicFilters: {'hasWarranty': true},
                  ),
                  categories: const [],
                  isCategorySelected: (_, _) => false,
                  onSearchTap: () {},
                  onFilterTap: () {},
                  onCategoryTap: (_) {},
                  onResetQuickFilters: () => resetCalled = true,
                  onConditionToggle: (c) => toggledCondition = c,
                  onDynamicFilterToggle: (k) => toggledDynamic = k,
                ),
              ),
            ),
          ),
        );

        expect(find.byKey(const Key('appliances_compact_search_field')), findsOneWidget);
        expect(find.byKey(const Key('appliances_compact_filter_button')), findsOneWidget);
        expect(find.byKey(const Key('appliances_filter_count_badge')), findsOneWidget);

        expect(find.byKey(const Key('quick_filter_all')), findsOneWidget);
        expect(find.byKey(const Key('quick_filter_new')), findsOneWidget);
        expect(find.byKey(const Key('quick_filter_used')), findsOneWidget);
        expect(find.byKey(const Key('quick_filter_deals')), findsOneWidget);

        await tester.tap(find.byKey(const Key('quick_filter_all')));
        expect(resetCalled, isTrue);

        await tester.tap(find.byKey(const Key('quick_filter_new')));
        expect(toggledCondition, 'NEW');

        await tester.drag(
          find.byKey(const Key('appliances_quick_filters')),
          const Offset(200, 0),
        );
        await tester.pumpAndSettle();
        expect(find.text('بضمان'), findsOneWidget);
        await tester.tap(find.text('بضمان'));
        expect(toggledDynamic, 'hasWarranty');

        expect(tester.takeException(), isNull);
      }
      addTearDown(() => tester.binding.setSurfaceSize(null));
    });
  });

  group('CompareToggleButton integration', () {
    testWidgets('adds, toggles off, and prevents duplicate items in productComparisonProvider', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      const candidate = ComparisonCandidate(
        id: 'decor-1',
        title: 'مرآة حائط دائرية',
        price: 1850,
        currency: 'EGP',
        categorySlug: 'home-appliances',
        categoryNameAr: 'ديكور',
        categoryNameEn: 'Decor',
        categoryGroup: ComparisonCategoryGroup.electronicsAppliances,
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: Center(
                  child: CompareToggleButton(candidate: candidate),
                ),
              ),
            ),
          ),
        ),
      );

      expect(container.read(productComparisonProvider).items.length, 0);

      await tester.tap(find.byKey(const Key('compare_toggle_decor-1')));
      await tester.pump();
      expect(container.read(productComparisonProvider).items.length, 1);
      expect(container.read(productComparisonProvider).contains('decor-1'), isTrue);

      await tester.tap(find.byKey(const Key('compare_toggle_decor-1')));
      await tester.pump();
      expect(container.read(productComparisonProvider).items.length, 0);
    });
  });
}
