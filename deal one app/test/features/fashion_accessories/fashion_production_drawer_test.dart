import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/fashion_accessories/presentation/providers/fashion_workspace_providers.dart';
import 'package:market_space/features/fashion_accessories/presentation/widgets/fashion_production_drawer.dart';

void main() {
  testWidgets('FashionProductionDrawer renders Buyer groups and switches to dynamic Seller Studio',
      (tester) async {
    final mockWorkspace = <String, dynamic>{
      'isSeller': true,
      'activeActivities': [
        {'slug': 'clothing_brand', 'nameAr': 'علامة ملابس'},
      ],
      'buyerDrawer': [
        {
          'id': 'fashion_b_sizes',
          'titleAr': 'مقاساتي وتفضيلاتي',
          'items': [
            {
              'id': 'fash_b_my_sizes',
              'labelAr': 'مقاساتي الشخصية',
              'iconKey': 'straighten',
              'route': '/fashion/sizes',
            },
          ],
        },
      ],
      'sellerDrawer': [
        {
          'id': 'fashion_s_marketing',
          'titleAr': 'التسويق والعروض',
          'items': [
            {
              'id': 'fash_s_looks',
              'labelAr': 'إدارة الإطلالات (Shop the Look)',
              'iconKey': 'checkroom',
              'route': '/seller-center?section=fashion&tab=looks',
            },
          ],
        },
      ],
    };

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fashionWorkspaceDrawerProvider.overrideWith((ref) async => mockWorkspace),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: FashionProductionDrawer()),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('مقاساتي الشخصية'), findsOneWidget);

    await tester.tap(find.text('استوديو البائع'));
    await tester.pumpAndSettle();

    expect(find.text('علامة ملابس'), findsOneWidget);
    expect(find.text('إدارة الإطلالات (Shop the Look)'), findsOneWidget);
  });
}
