import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/shop_the_look/domain/models/look_design_model.dart';
import 'package:market_space/features/appliances_decor/shop_the_look/presentation/widgets/interactive_look_viewer.dart';

LookDesignModel _sampleLook() {
  return LookDesignModel.fromJson({
    'id': 'look-living-1',
    'slug': 'modern-living',
    'titleAr': 'غرفة معيشة عصرية',
    'titleEn': 'Modern Living Room',
    'imageUrl': 'https://cdn.example.com/look-living.webp',
    'version': 1,
    'sortOrder': 0,
    'hotspots': [
      {
        'id': 'hs-1',
        'listingId': 'prod-sofa',
        'xPercent': 30,
        'yPercent': 55,
        'sortOrder': 0,
        'product': {
          'id': 'prod-sofa',
          'title': 'كنبة مودرن 3 مقاعد',
          'price': 18500,
          'currency': 'EGP',
          'availabilityStatus': 'available',
          'availableQuantity': 4,
          'isAvailable': true,
        },
      },
      {
        'id': 'hs-2',
        'listingId': 'prod-lamp',
        'xPercent': 75,
        'yPercent': 25,
        'sortOrder': 1,
        'product': {
          'id': 'prod-lamp',
          'title': 'أباجورة إضاءة دافئة',
          'price': 1400,
          'currency': 'EGP',
          'availabilityStatus': 'out_of_stock',
          'availableQuantity': 0,
          'isAvailable': false,
        },
      },
    ],
  });
}

void main() {
  group('Phase 3 — InteractiveLookViewer Hotspot Interaction & RTL', () {
    testWidgets('tapping hotspot reveals product card and add-to-cart for available item', (tester) async {
      LookHotspotProductModel? addedProduct;
      List<LookHotspotProductModel>? addedAll;

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(
                child: InteractiveLookViewer(
                  look: _sampleLook(),
                  onAddToCart: (p) => addedProduct = p,
                  onAddAllToCart: (list) => addedAll = list,
                ),
              ),
            ),
          ),
        ),
      );

      // Tap available product hotspot
      await tester.tap(find.byKey(const Key('look_hotspot_hs-1')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('look_hotspot_product_prod-sofa')), findsOneWidget);
      expect(find.text('متاح الآن'), findsOneWidget);

      // Tap add-to-cart on the selected hotspot card
      final addCartBtn = find.byKey(const Key('look_hotspot_add_cart_prod-sofa'));
      await tester.ensureVisible(addCartBtn);
      await tester.pumpAndSettle();
      await tester.tap(addCartBtn);
      await tester.pump();
      expect(addedProduct?.id, 'prod-sofa');

      // Tap unavailable product hotspot — must not show add-to-cart button
      final hs2 = find.byKey(const Key('look_hotspot_hs-2'));
      await tester.ensureVisible(hs2);
      await tester.pumpAndSettle();
      await tester.tap(hs2);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('look_hotspot_product_prod-lamp')), findsOneWidget);
      expect(find.text('غير متاح حالياً'), findsOneWidget);
      expect(find.byKey(const Key('look_hotspot_add_cart_prod-lamp')), findsNothing);

      // Add-all button only passes available products
      final addAllBtn = find.byKey(const Key('look_add_all_look-living-1'));
      await tester.ensureVisible(addAllBtn);
      await tester.pumpAndSettle();
      await tester.tap(addAllBtn);
      await tester.pump();
      expect(addedAll?.length, 1);
      expect(addedAll?.first.id, 'prod-sofa');
    });
  });
}
