import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/routing/route_guards.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/accounts/domain/entities/account_entity.dart';
import 'package:market_space/features/activity_hub/application/providers/rfq_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/rfq_entity.dart';
import 'package:market_space/features/activity_hub/domain/repositories/rfq_repository.dart';
import 'package:market_space/features/building_materials/presentation/pages/building_materials_rfq_page.dart';
import 'package:market_space/features/construction_electrical/presentation/widgets/materials_hero_sliver_app_bar.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';

class _EmptyRfqRepository implements RfqRepository {
  @override
  bool get isBackendSupported => true;

  @override
  Future<List<RfqRequestEntity>> getMyRfqs() async => [];

  @override
  Future<RfqRequestEntity> getRfqById(String rfqId) =>
      throw UnimplementedError();

  @override
  Future<RfqRequestEntity> createRfq(CreateRfqPayload payload) =>
      throw UnimplementedError();

  @override
  Future<RfqRequestEntity> updateRfq(String rfqId, UpdateRfqPayload payload) =>
      throw UnimplementedError();

  @override
  Future<void> acceptQuotation(String rfqId, String quotationId) =>
      throw UnimplementedError();

  @override
  Future<void> rejectQuotation(String rfqId, String quotationId) =>
      throw UnimplementedError();
}

void main() {
  const slug = MapCategoryRegistry.buildingMaterialsSlug;

  AccountCapabilities buyerCapabilities() => const AccountCapabilities(
    isAuthenticated: true,
    isLoading: false,
    accounts: [],
    isCartSupported: true,
    approvedSectionSlugs: {},
  );

  AccountCapabilities sellerCapabilities() {
    const account = UserAccountEntity(
      id: 'acc-bm-1',
      displayName: 'شركة النيل لمواد البناء',
      slug: 'nile-building-supplies',
      accountType: 'company',
      role: 'owner',
      verificationStatus: 'approved',
      isActive: true,
    );
    return AccountCapabilities(
      isAuthenticated: true,
      isLoading: false,
      activeAccount: account,
      accounts: const [account],
      isCartSupported: true,
      approvedSectionSlugs: const {slug},
    );
  }

  group('Building Materials & Electrical Bottom Navigation', () {
    test('Buyer sees exact 5 tabs in required order', () {
      final config = SectionNavigationRegistry.resolveConfig(
        slug,
        buyerCapabilities(),
      );

      expect(config.items.length, 5);
      expect(
        config.items.map((e) => e.label).toList(),
        ['المواد', 'الموردون', 'الخريطة', 'طلب تسعير', 'مشاريعي'],
      );
      expect(
        config.items.map((e) => e.destination).toList(),
        [
          RouteNames.buildingMaterials,
          RouteNames.buildingMaterialsSuppliers,
          RouteNames.buildingMaterialsMap,
          RouteNames.buildingMaterialsRfq,
          RouteNames.buildingMaterialsProjects,
        ],
      );
    });

    test('Approved Seller sees exact 5 tabs in required order', () {
      final config = SectionNavigationRegistry.resolveConfig(
        slug,
        sellerCapabilities(),
      );

      expect(config.items.length, 5);
      expect(
        config.items.map((e) => e.label).toList(),
        ['الرئيسية', 'المنتجات', 'العروض', 'المخزون', 'التوريدات'],
      );
      expect(
        config.items.map((e) => e.destination).toList(),
        [
          RouteNames.buildingMaterialsSellerDashboard,
          RouteNames.buildingMaterialsSellerProducts,
          RouteNames.buildingMaterialsSellerQuotations,
          RouteNames.buildingMaterialsSellerInventory,
          RouteNames.buildingMaterialsSellerFulfillment,
        ],
      );
    });

    test('Seller switching to Buyer mode sees Buyer 5 tabs', () {
      final config = SectionNavigationRegistry.resolveConfig(
        slug,
        sellerCapabilities(),
        forceBuyerMode: true,
      );

      expect(
        config.items.map((e) => e.label).toList(),
        ['المواد', 'الموردون', 'الخريطة', 'طلب تسعير', 'مشاريعي'],
      );
    });

    test('Seller routes and Projects route are protected by SessionRouteGuard', () {
      expect(
        SessionRouteGuard.isProtectedPath(RouteNames.buildingMaterialsProjects),
        isTrue,
      );
      expect(
        SessionRouteGuard.isProtectedPath(
          RouteNames.buildingMaterialsSellerDashboard,
        ),
        isTrue,
      );
      expect(
        SessionRouteGuard.isProtectedPath(
          RouteNames.buildingMaterialsSellerInventory,
        ),
        isTrue,
      );
      expect(
        SessionRouteGuard.isProtectedPath(
          RouteNames.buildingMaterialsSellerFulfillment,
        ),
        isTrue,
      );
    });

    test('Other sections remain completely isolated', () {
      final realEstate = SectionNavigationRegistry.resolveConfig(
        MapCategoryRegistry.realEstateSlug,
        buyerCapabilities(),
      );
      final services = SectionNavigationRegistry.resolveConfig(
        MapCategoryRegistry.servicesSlug,
        buyerCapabilities(),
      );

      expect(realEstate.items.map((e) => e.label).toList(), contains('اكتشف'));
      expect(services.items.map((e) => e.label).toList(), contains('استشاراتي'));
    });

    testWidgets('MaterialsHeroSliverAppBar renders Cart Action with badge', (
      tester,
    ) async {
      var cartTapped = false;

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: CustomScrollView(
                  slivers: [
                    MaterialsHeroSliverAppBar(
                      banners: const [],
                      locationLabel: 'القاهرة',
                      unreadNotificationsCount: 0,
                      cartItemCount: 3,
                      onLocationTap: () {},
                      onCartTap: () => cartTapped = true,
                      onNotificationsTap: () {},
                      onDrawerTap: () {},
                      onBannerCtaTap: (_) {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      final cartBtn = find.byKey(const Key('bm_header_cart_btn'));
      expect(cartBtn, findsOneWidget);
      expect(find.text('3'), findsOneWidget);

      await tester.tap(cartBtn);
      await tester.pump();
      expect(cartTapped, isTrue);
    });

    testWidgets('Embedded RFQ page does not overlay the section bottom nav', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            rfqProvider.overrideWith((_) => RfqNotifier(_EmptyRfqRepository())),
          ],
          child: const MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: BuildingMaterialsRfqPage(embeddedInShell: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('bm_create_rfq_fab')), findsNothing);
      expect(find.text('إنشاء طلب تسعير'), findsOneWidget);
    });
  });
}
