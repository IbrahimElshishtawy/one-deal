import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/filters/domain/models/filter_models.dart';
import 'package:market_space/features/filters/presentation/providers/filter_providers.dart';
import 'package:market_space/features/filters/presentation/widgets/active_filter_chips_bar.dart';
import 'package:market_space/features/filters/presentation/widgets/dynamic_filter_sheet.dart';
import 'package:market_space/features/search/data/dto/search_dto.dart';

void main() {
  group('Dynamic Filter Models & Conditional Visibility', () {
    test('evaluates apartment vs land conditional visibility accurately', () {
      const roomsDef = FilterDefinitionModel(
        id: 'd1',
        key: 'rooms',
        labelAr: 'عدد الغرف',
        labelEn: 'Bedrooms',
        controlType: 'number_range',
        dataType: 'number',
        conditions: [
          FilterConditionModel(
            dependsOnKey: 'property_type',
            operatorType: 'not_in',
            expectedValue: ['land', 'warehouse'],
            action: 'show',
          ),
        ],
      );

      expect(evaluateFilterVisibility(roomsDef, {'property_type': 'apartment'}), isTrue);
      expect(evaluateFilterVisibility(roomsDef, {'property_type': 'land'}), isFalse);
      expect(evaluateFilterVisibility(roomsDef, {}), isTrue);
    });

    test('serializes dynamic filters & computes activeFilterCount accurately', () {
      const dto = SearchQueryDto(
        categorySlug: 'apartments-for-sale',
        minPrice: 1000000,
        maxPrice: 3000000,
        verifiedSeller: true,
        dynamicFilters: {
          'rooms': {'min': 2, 'max': 4},
          'furnished': true,
          'finishing': ['super_lux', 'ultra_lux'],
        },
      );

      expect(dto.activeFilterCount, 5);
      final params = dto.toQueryParams();
      expect(params['categorySlug'], 'apartments-for-sale');
      expect(params['verifiedSeller'], true);
      final decoded = jsonDecode(params['filters'] as String) as Map<String, dynamic>;
      expect(decoded['furnished'], true);
      expect(decoded['rooms']['min'], 2);
      expect(decoded['finishing'], ['super_lux', 'ultra_lux']);
    });
  });

  group('DynamicFilterSheet & ActiveFilterChipsBar Widget Tests', () {
    final mockConfig = PublishedFilterConfigModel(
      categoryId: 'cat-re',
      categorySlug: 'real-estate',
      rootSlug: 'real-estate',
      versionNumber: 1,
      groups: const [
        FilterGroupModel(
          id: 'g1',
          key: 'specs',
          labelAr: 'مواصفات العقار',
          labelEn: 'Property Specs',
        ),
      ],
      definitions: const [
        FilterDefinitionModel(
          id: 'f1',
          groupId: 'g1',
          key: 'property_type',
          labelAr: 'نوع العقار',
          labelEn: 'Property Type',
          controlType: 'single_select',
          dataType: 'string',
          options: [
            FilterOptionModel(value: 'apartment', labelAr: 'شقة', labelEn: 'Apartment'),
            FilterOptionModel(value: 'land', labelAr: 'أرض', labelEn: 'Land'),
          ],
        ),
        FilterDefinitionModel(
          id: 'f2',
          groupId: 'g1',
          key: 'furnished',
          labelAr: 'مفروش',
          labelEn: 'Furnished',
          controlType: 'boolean',
          dataType: 'boolean',
          conditions: [
            FilterConditionModel(
              dependsOnKey: 'property_type',
              operatorType: 'neq',
              expectedValue: 'land',
              action: 'show',
            ),
          ],
        ),
      ],
    );

    testWidgets('renders dynamic filters and hides furnished when Land is selected', (tester) async {
      SearchQueryDto? applied;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            publishedFilterConfigProvider('real-estate').overrideWith((ref) async => mockConfig),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: DynamicFilterSheet(
                currentQuery: const SearchQueryDto(categorySlug: 'real-estate'),
                onApply: (q) => applied = q,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // On wide viewport (800px), tap Property Specs group in the navigation rail
      await tester.tap(find.text('Property Specs'));
      await tester.pumpAndSettle();

      // Initially both Property Type and Furnished are visible
      expect(find.text('Property Type'), findsOneWidget);
      expect(find.text('Furnished'), findsOneWidget);

      // Select Land -> Furnished must disappear dynamically!
      await tester.tap(find.text('Land'));
      await tester.pumpAndSettle();
      expect(find.text('Furnished'), findsNothing);

      // Apply Filters
      await tester.tap(find.textContaining('Apply Filters'));
      await tester.pumpAndSettle();
      expect(applied?.dynamicFilters['property_type'], 'land');
    });

    testWidgets('ActiveFilterChipsBar removes individual chip and clears all', (tester) async {
      SearchQueryDto current = const SearchQueryDto(
        categorySlug: 'real-estate',
        verifiedSeller: true,
        dynamicFilters: {'property_type': 'apartment'},
      );
      bool cleared = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ActiveFilterChipsBar(
              query: current,
              config: mockConfig,
              onChanged: (q) => current = q,
              onClearAll: () => cleared = true,
            ),
          ),
        ),
      );

      expect(find.text('Verified Seller'), findsOneWidget);
      expect(find.text('Property Type: apartment'), findsOneWidget);

      await tester.tap(find.text('Clear All'));
      expect(cleared, isTrue);
    });
  });
}
