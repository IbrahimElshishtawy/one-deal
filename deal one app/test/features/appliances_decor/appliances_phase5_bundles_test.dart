import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/bundles/domain/models/smart_bundle_model.dart';
import 'package:market_space/features/appliances_decor/bundles/presentation/widgets/smart_bundles_strip.dart';

void main() {
  group('Phase 5 — SmartBundlesStrip & Live Availability', () {
    testWidgets('renders available & unavailable bundles cleanly in RTL', (tester) async {
      SmartBundleModel? addedBundle;
      final bundles = [
        SmartBundleModel.fromJson({
          'id': 'b-1',
          'slug': 'kitchen-starter',
          'titleAr': 'باقة تجهيز المطبخ',
          'titleEn': 'Kitchen Starter Bundle',
          'bundlePrice': 24000,
          'originalTotalPrice': 30000,
          'discountPercent': 20,
          'isAvailable': true,
          'availableBundleStock': 3,
          'items': [
            {
              'id': 'bi-1',
              'listingId': 'l-1',
              'quantity': 1,
              'title': 'بوتاجاز',
              'unitPrice': 15000,
              'currency': 'EGP',
              'availableQuantity': 5,
              'isAvailable': true,
            },
            {
              'id': 'bi-2',
              'listingId': 'l-2',
              'quantity': 1,
              'title': 'ميكروويف',
              'unitPrice': 15000,
              'currency': 'EGP',
              'availableQuantity': 3,
              'isAvailable': true,
            },
          ],
        }),
        SmartBundleModel.fromJson({
          'id': 'b-2',
          'slug': 'bedroom-oos',
          'titleAr': 'باقة غرفة النوم',
          'titleEn': 'Bedroom Bundle',
          'bundlePrice': 35000,
          'originalTotalPrice': 40000,
          'discountPercent': 12,
          'isAvailable': false,
          'availableBundleStock': 0,
          'items': [],
        }),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SmartBundlesStrip(
                bundles: bundles,
                onAddBundleToCart: (b) => addedBundle = b,
              ),
            ),
          ),
        ),
      );

      expect(find.text('باقة تجهيز المطبخ'), findsOneWidget);
      expect(find.text('وفر 20%'), findsOneWidget);
      expect(find.byKey(const Key('bundle_add_cart_b-1')), findsOneWidget);
      expect(find.byKey(const Key('bundle_add_cart_b-2')), findsNothing);

      await tester.tap(find.byKey(const Key('bundle_add_cart_b-1')));
      await tester.pump();
      expect(addedBundle?.id, 'b-1');
    });
  });
}
