import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/cars_maintenance/presentation/widgets/automotive_buyer_drawer.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';

void main() {
  group('Automotive Buyer Bottom Navigation', () {
    test('returns exactly 5 tabs in exact required order for Buyer mode', () {
      final config = SectionNavigationRegistry.resolveConfig(
        MapCategoryRegistry.carsSlug,
        const AccountCapabilities(isAuthenticated: true),
        forceBuyerMode: true,
      );

      expect(config.items.length, 5);
      expect(
        config.items.map((e) => e.label).toList(),
        ['استكشاف', 'الصيانة', 'Reels', 'عملياتي', 'الخريطة'],
      );
      expect(
        config.items.map((e) => e.destination).toList(),
        [
          RouteNames.cars,
          RouteNames.carsMaintenance,
          RouteNames.carsReels,
          RouteNames.carsActivities,
          RouteNames.carsMap,
        ],
      );
    });
  });

  group('AutomotiveBuyerDrawer', () {
    testWidgets(
      'renders all 8 buyer groups in RTL with zero seller or global links',
      (tester) async {
        final router = GoRouter(
          initialLocation: '/cars',
          routes: [
            GoRoute(
              path: '/cars',
              builder: (_, _) => const Scaffold(
                body: AutomotiveBuyerDrawer(),
              ),
            ),
            GoRoute(
              path: '/cars/favorites',
              builder: (_, _) => const Scaffold(body: Text('Favorites')),
            ),
            GoRoute(
              path: '/profile',
              builder: (_, _) => const Scaffold(body: Text('Profile')),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp.router(
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Verify Drawer exists
        expect(find.byKey(const Key('automotive_buyer_drawer')), findsOneWidget);

        // Verify all 8 groups are present (scroll to check lower groups)
        final expectedGroups = [
          'حسابي',
          'المفضلة',
          'اهتمامي بالسيارات',
          'الصيانة الخاصة بي',
          'مستنداتي',
          'محتوى السيارات',
          'التواصل',
          'الإعدادات',
        ];

        for (final groupTitle in expectedGroups) {
          await tester.scrollUntilVisible(
            find.text(groupTitle),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text(groupTitle), findsOneWidget);
        }

        // Verify zero Seller / Service Provider tools
        expect(find.text('مساحة البائع'), findsNothing);
        expect(find.text('إدارة الإعلانات'), findsNothing);
        expect(find.text('لوحة التحكم'), findsNothing);

        // Verify zero Global Home or other section links
        expect(find.text('الرئيسية العامة'), findsNothing);
        expect(find.text('العقارات والأراضي'), findsNothing);
        expect(find.text('مواد البناء والكهرباء'), findsNothing);
        expect(find.text('الأجهزة والديكور'), findsNothing);
        expect(find.text('الخدمات والهندسة'), findsNothing);
        expect(find.text('الموضة والإكسسوارات'), findsNothing);
      },
    );
  });
}
