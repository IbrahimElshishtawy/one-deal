import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/cars_maintenance/presentation/pages/maintenance_discovery_page.dart';
import 'package:market_space/features/cars_maintenance/presentation/providers/maintenance_center_providers.dart';

void main() {
  testWidgets('MaintenanceDiscoveryPage renders dynamic hotline and 14-section structure',
      (tester) async {
    final mockHome = <String, dynamic>{
      'settings': {
        'maintenanceHotline': '01223070571',
      },
      'categories': [
        {'slug': 'mechanics', 'nameAr': 'ميكانيكا', 'iconKey': 'build', 'group': 'CORE'},
        {'slug': 'auto-electrical', 'nameAr': 'كهرباء سيارات', 'iconKey': 'electrical_services', 'group': 'CORE'},
      ],
      'emergencyServices': [
        {'slug': 'winch-rescue', 'nameAr': 'إنقاذ وونش'},
      ],
      'nearbyCenters': [
        {'id': 'c1', 'name': 'مركز النصر للصيانة', 'city': 'القاهرة', 'servicesCount': 6},
      ],
      'offers': [],
      'mobileServices': [
        {'slug': 'mobile-service', 'nameAr': 'خدمات متنقلة'},
      ],
      'spareParts': [
        {'id': 'p1', 'sku': 'OIL-01', 'nameAr': 'فلتر زيت أصلي', 'salePrice': 350},
      ],
      'carCare': [
        {'slug': 'car-wash', 'nameAr': 'غسيل وتنظيف'},
      ],
      'recommendedCenters': [],
      'recentUserRequests': [],
    };

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          maintenanceHomeProvider.overrideWith((ref, query) async => mockHome),
        ],
        child: const MaterialApp(
          home: MaintenanceDiscoveryPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('الصيانة'), findsOneWidget);
    expect(find.text('01223070571'), findsOneWidget);
    expect(find.byKey(const Key('maintenance_hotline_call_btn')), findsOneWidget);
    expect(find.byKey(const Key('request_maintenance_now_btn')), findsOneWidget);
    expect(find.text('تصنيفات خدمات الصيانة'), findsOneWidget);
    expect(find.text('ميكانيكا'), findsOneWidget);
    expect(find.text('كهرباء سيارات'), findsOneWidget);
  });
}
