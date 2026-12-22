import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/pre_owned/domain/models/pre_owned_product_model.dart';
import 'package:market_space/features/appliances_decor/pre_owned/presentation/widgets/verified_pre_owned_strip.dart';

void main() {
  group('Phase 6 — VerifiedPreOwnedStrip Proof-Backed Badges', () {
    testWidgets('shows inspection/warranty badges ONLY when backend proof flags are true', (tester) async {
      final items = [
        PreOwnedProductModel.fromJson({
          'id': 'po-verified',
          'title': 'غسالة LG مستعملة',
          'price': 9500,
          'currency': 'EGP',
          'availabilityStatus': 'available',
          'availableQuantity': 1,
          'conditionGrade': 'EXCELLENT',
          'isInspectionVerified': true,
          'isWarrantyVerified': true,
        }),
        PreOwnedProductModel.fromJson({
          'id': 'po-unverified',
          'title': 'ميكروويف مستعمل',
          'price': 2800,
          'currency': 'EGP',
          'availabilityStatus': 'available',
          'availableQuantity': 1,
          'conditionGrade': 'USED',
          'isInspectionVerified': false,
          'isWarrantyVerified': false,
        }),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: VerifiedPreOwnedStrip(items: items),
            ),
          ),
        ),
      );

      expect(find.text('بحالة ممتازة'), findsOneWidget);
      expect(find.byKey(const Key('pre_owned_inspected_po-verified')), findsOneWidget);
      expect(find.byKey(const Key('pre_owned_warranty_po-verified')), findsOneWidget);

      expect(find.text('مستعمل'), findsOneWidget);
      expect(find.byKey(const Key('pre_owned_inspected_po-unverified')), findsNothing);
      expect(find.byKey(const Key('pre_owned_warranty_po-unverified')), findsNothing);
    });
  });
}
