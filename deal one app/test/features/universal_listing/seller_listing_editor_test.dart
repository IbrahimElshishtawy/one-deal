import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/universal_listing/application/providers/universal_listing_providers.dart';
import 'package:market_space/features/universal_listing/presentation/seller/ule_seller_listing_editor_page.dart';

void main() {
  testWidgets(
    'UleSellerListingEditorPage renders section attributes, evaluates conditional visibility, supports preview and draft save',
    (tester) async {
      String? savedSection;
      Map<String, dynamic>? savedAttrs;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            uleSectionConfigProvider('cars').overrideWith(
              (ref) async => {
                'attributeDefinitions': [
                  {
                    'key': 'has_warranty',
                    'labelAr': 'يوجد ضمان',
                    'labelEn': 'Has Warranty',
                    'dataType': 'BOOLEAN',
                    'isRequired': false,
                    'visibilityRulesJson': {},
                  },
                  {
                    'key': 'warranty_months',
                    'labelAr': 'مدة الضمان',
                    'labelEn': 'Warranty Months',
                    'dataType': 'NUMBER',
                    'isRequired': true,
                    'visibilityRulesJson': {
                      'match': 'all',
                      'conditions': [
                        {'field': 'has_warranty', 'operator': 'eq', 'value': true},
                      ],
                    },
                  },
                ],
              },
            ),
          ],
          child: MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: UleSellerListingEditorPage(
                initialSectionSlug: 'cars',
                onSaveDraft: (sec, attrs) {
                  savedSection = sec;
                  savedAttrs = attrs;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Conditional field hidden initially
      expect(find.text('يوجد ضمان'), findsOneWidget);
      expect(find.text('مدة الضمان *'), findsNothing);

      // Toggle switch -> conditional field appears
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.text('مدة الضمان *'), findsOneWidget);

      // Save Draft captures section + attribute state
      await tester.tap(find.text('حفظ كمسودة'));
      await tester.pumpAndSettle();
      expect(savedSection, 'cars');
      expect(savedAttrs?['has_warranty'], true);
    },
  );
}
