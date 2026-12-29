import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/drawer/config/categories/building_materials_drawer.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/security/session_state.dart';
import 'package:market_space/features/accounts/domain/entities/account_entity.dart';
import 'package:market_space/features/building_materials/presentation/navigation/building_materials_drawer_config.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';

class _AuthSessionNotifier extends SessionNotifier {
  @override
  SessionState build() =>
      const SessionState(status: SessionStatus.authenticated);
}

AccountCapabilities _verifiedBmSellerCapabilities({
  String accountType = 'company',
  String role = 'owner',
}) {
  final account = UserAccountEntity(
    id: 'acc_bm_1',
    displayName: 'Al-Nour Building Supplies',
    slug: 'al-nour-supplies',
    accountType: accountType,
    role: role,
    verificationStatus: 'approved',
    isActive: true,
  );
  return AccountCapabilities(
    isAuthenticated: true,
    activeAccount: account,
    accounts: [account],
    approvedSectionSlugs: const {MapCategoryRegistry.buildingMaterialsSlug},
  );
}

void main() {
  group('Building Materials Drawer Configuration & Guards', () {
    test('Buyer sections resolve in exact 5-group order for authenticated buyer', () {
      final sections = BuildingMaterialsDrawerConfig.resolveBuyerSections(
        capabilities: const AccountCapabilities(isAuthenticated: true),
      );

      expect(
        sections.map((s) => s.titleAr).toList(),
        [
          'حسابي',
          'إدارة المشتريات',
          'إدارة المشاريع',
          'السوق والأسعار',
          'المساعدة والإعدادات',
        ],
      );
      expect(
        sections.expand((s) => s.items).any((i) => i.id.startsWith('bm_seller_')),
        isFalse,
      );
    });

    test('Seller sections resolve in exact 5-group order for verified company/factory/store', () {
      final sections = BuildingMaterialsDrawerConfig.resolveSellerSections(
        capabilities: _verifiedBmSellerCapabilities(accountType: 'factory'),
      );

      expect(
        sections.map((s) => s.titleAr).toList(),
        [
          'بيانات النشاط التجاري',
          'إدارة الكتالوج والمخزون',
          'إدارة المبيعات',
          'إدارة الأسعار',
          'إدارة النشاط',
        ],
      );
      expect(
        sections.expand((s) => s.items).any((i) => i.id.startsWith('bm_buyer_')),
        isFalse,
      );
    });

    test('RBAC blocks Seller sections for individual accounts and guests', () {
      final individualCaps = _verifiedBmSellerCapabilities(
        accountType: 'individual',
      );
      expect(individualCaps.canManageBuildingMaterialsProducts, isFalse);
      expect(
        BuildingMaterialsDrawerConfig.resolveSellerSections(
          capabilities: individualCaps,
        ),
        isEmpty,
      );
      expect(
        BuildingMaterialsDrawerConfig.resolveSellerSections(
          capabilities: const AccountCapabilities.guest(),
        ),
        isEmpty,
      );
    });

    test('Feature flags control market & price alert items without bypassing RBAC', () {
      final defaultSections =
          BuildingMaterialsDrawerConfig.resolveBuyerSections(
            capabilities: const AccountCapabilities(isAuthenticated: true),
          );
      expect(
        defaultSections
            .expand((s) => s.items)
            .any((i) => i.id == 'bm_buyer_price_alerts'),
        isFalse,
      );

      final enabledSections =
          BuildingMaterialsDrawerConfig.resolveBuyerSections(
            capabilities: const AccountCapabilities(isAuthenticated: true),
            flags: const BuildingMaterialsDrawerFeatureFlags(
              priceAlertsEnabled: true,
              disabledItemIds: {'bm_buyer_compare_suppliers'},
            ),
          );
      final ids = enabledSections.expand((s) => s.items).map((e) => e.id);
      expect(ids, contains('bm_buyer_price_alerts'));
      expect(ids, isNot(contains('bm_buyer_compare_suppliers')));
    });
  });

  group('Building Materials Drawer Widgets (RTL + Dark Theme + Mode Switch)', () {
    testWidgets('Renders Buyer Drawer for buyer account and routes cleanly', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      String? navigatedRoute;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWith(_AuthSessionNotifier.new),
            accountCapabilitiesProvider.overrideWithValue(
              const AccountCapabilities(isAuthenticated: true),
            ),
          ],
          child: MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: BuildingMaterialsDrawer(
                  onRouteSelected: (r) => navigatedRoute = r,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('building_materials_buyer_drawer')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('building_materials_seller_drawer')),
        findsNothing,
      );
      expect(find.byKey(const Key('bm_buyer_favorites')), findsOneWidget);
      expect(find.byKey(const Key('bm_buyer_boq')), findsOneWidget);

      await tester.tap(find.byKey(const Key('bm_buyer_purchase_orders')));
      await tester.pumpAndSettle();
      expect(navigatedRoute, RouteNames.bmBuyerPurchaseRequests);
    });

    testWidgets('Renders Seller Drawer for verified supplier and switches to Buyer mode', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      String? navigatedRoute;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWith(_AuthSessionNotifier.new),
            accountCapabilitiesProvider.overrideWithValue(
              _verifiedBmSellerCapabilities(),
            ),
          ],
          child: MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: BuildingMaterialsDrawer(
                  onRouteSelected: (r) => navigatedRoute = r,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('building_materials_seller_drawer')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('bm_seller_product_catalog')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('bm_seller_submitted_quotes')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('bm_seller_switch_to_buyer')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('bm_seller_switch_to_buyer')));
      await tester.pumpAndSettle();
      expect(navigatedRoute, RouteNames.buildingMaterials);
      expect(
        find.byKey(const Key('building_materials_buyer_drawer')),
        findsOneWidget,
      );
    });
  });
}
