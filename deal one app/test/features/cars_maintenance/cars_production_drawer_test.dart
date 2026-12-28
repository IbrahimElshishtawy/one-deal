import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/cars_maintenance/presentation/providers/automotive_workspace_providers.dart';
import 'package:market_space/features/cars_maintenance/presentation/widgets/cars_production_drawer.dart';

void main() {
  testWidgets('CarsProductionDrawer renders Buyer groups and switches to dynamic Seller groups',
      (tester) async {
    final mockWorkspace = <String, dynamic>{
      'isSeller': true,
      'activeActivities': [
        {'slug': 'car_showroom', 'nameAr': 'معرض سيارات'},
        {'slug': 'maintenance_center', 'nameAr': 'مركز صيانة'},
      ],
      'buyerDrawer': [
        {
          'id': 'buyer_maintenance',
          'titleAr': 'الصيانة',
          'items': [
            {
              'id': 'cars_b_my_garage',
              'labelAr': 'ملف سياراتي (My Garage)',
              'iconKey': 'garage',
              'route': '/cars/garage',
              'badgeCount': 2,
            },
          ],
        },
      ],
      'sellerDrawer': [
        {
          'id': 'seller_cars',
          'titleAr': 'إدارة السيارات',
          'items': [
            {
              'id': 'cars_s_archive',
              'labelAr': 'أرشيف السيارات',
              'iconKey': 'inventory_2',
              'route': '/seller-center?section=cars&tab=archive',
            },
          ],
        },
        {
          'id': 'seller_maintenance',
          'titleAr': 'إدارة الصيانة',
          'items': [
            {
              'id': 'cars_s_quotes',
              'labelAr': 'التسعير والفواتير',
              'iconKey': 'request_quote',
              'route': '/cars/provider/requests',
            },
          ],
        },
      ],
    };

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          carsWorkspaceDrawerProvider.overrideWith((ref) async => mockWorkspace),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(body: CarsProductionDrawer()),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Buyer mode by default
    expect(find.text('ملف سياراتي (My Garage)'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    // Switch to Seller Workspace
    await tester.tap(find.text('مساحة البائع'));
    await tester.pumpAndSettle();

    expect(find.text('معرض سيارات'), findsOneWidget);
    expect(find.text('مركز صيانة'), findsOneWidget);
    expect(find.text('أرشيف السيارات'), findsOneWidget);
    expect(find.text('التسعير والفواتير'), findsOneWidget);
  });
}
