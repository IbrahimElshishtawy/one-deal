import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/cache/price_freshness_service.dart';
import 'package:market_space/core/home/widgets/suppliers_strip_section.dart';
import 'package:market_space/core/marketplace/section_home_controller.dart';
import 'package:market_space/core/marketplace/section_home_models.dart';
import 'package:market_space/core/marketplace/section_home_repository.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/security/session_state.dart';
import 'package:market_space/features/accounts/domain/entities/account_entity.dart';
import 'package:market_space/features/activity_hub/application/providers/cart_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/cart_item_entity.dart';
import 'package:market_space/features/activity_hub/domain/repositories/cart_repository.dart';
import 'package:market_space/features/appliances_decor/application/providers/electronics_decor_config_provider.dart';
import 'package:market_space/features/appliances_decor/bundles/application/providers/smart_bundles_providers.dart';
import 'package:market_space/features/appliances_decor/discovery/application/providers/appliances_discovery_providers.dart';
import 'package:market_space/features/appliances_decor/discovery/data/repositories/appliances_discovery_repository.dart';
import 'package:market_space/features/appliances_decor/discovery/domain/models/appliances_discovery_models.dart';
import 'package:market_space/features/appliances_decor/pre_owned/application/providers/pre_owned_providers.dart';
import 'package:market_space/features/appliances_decor/presentation/pages/appliances_decor_home_page.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/appliance_product_card.dart';
import 'package:market_space/features/appliances_decor/rooms/application/providers/rooms_providers.dart';
import 'package:market_space/features/appliances_decor/shop_the_look/application/providers/shop_the_look_providers.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';

class _InMemoryCartRepository implements CartRepository {
  final List<CartItemEntity> _items = [];

  @override
  Future<List<CartItemEntity>> getCartItems() async => List.of(_items);

  @override
  Future<List<CartItemEntity>> addItem(CartItemEntity item) async {
    final idx = _items.indexWhere((e) => e.id == item.id);
    if (idx >= 0) {
      _items[idx] = _items[idx].copyWith(
        quantity: _items[idx].quantity + item.quantity,
      );
    } else {
      _items.add(item);
    }
    return List.of(_items);
  }

  @override
  Future<List<CartItemEntity>> updateQuantity(
    String itemId,
    int quantity,
  ) async {
    final idx = _items.indexWhere((e) => e.id == itemId);
    if (idx >= 0) {
      _items[idx] = _items[idx].copyWith(quantity: quantity);
    }
    return List.of(_items);
  }

  @override
  Future<List<CartItemEntity>> removeItem(String itemId) async {
    _items.removeWhere((e) => e.id == itemId);
    return List.of(_items);
  }

  @override
  Future<void> clearCart() async => _items.clear();
}

class _FakeSectionHomeController extends SectionHomeController {
  SectionFilterState? lastAppliedFilter;

  _FakeSectionHomeController(SectionHomeState initialState)
    : super(
        sectionSlug: AppliancesDecorHomePage.sectionSlug,
        repository: _DummySectionHomeRepository(),
        livePrices: _DummyLivePricesNotifier(),
      ) {
    state = initialState;
  }

  @override
  Future<void> loadInitial({bool forceRefresh = false}) async {}

  @override
  Future<void> applyFilters(SectionFilterState newFilters) async {
    lastAppliedFilter = newFilters;
    state = state.copyWith(filters: newFilters, isFiltering: false);
  }

  @override
  Future<void> loadMore() async {}
}

class _DummySectionHomeRepository implements SectionHomeRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _DummyLivePricesNotifier
    extends StateNotifier<Map<String, LivePriceSnapshot>>
    implements LivePricesNotifier {
  _DummyLivePricesNotifier() : super(const {});

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeSessionNotifier extends SessionNotifier {
  final SessionState _initial;
  _FakeSessionNotifier(this._initial);

  @override
  SessionState build() => _initial;
}

class _FakeDiscoveryRepository implements AppliancesDiscoveryRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeDiscoveryController extends AppliancesDiscoveryController {
  _FakeDiscoveryController(List<ListingItem> listings)
    : super(repository: _FakeDiscoveryRepository()) {
    state = AppliancesDiscoveryState(
      items: listings.map((l) => DiscoveryProductItem(listing: l)).toList(),
      isInitialLoading: false,
      hasMore: false,
    );
  }

  @override
  Future<void> loadInitial({bool forceRefresh = false}) async {}

  @override
  Future<void> applyFilter(AppliancesDiscoveryFilter nextFilter) async {
    state = state.copyWith(filter: nextFilter, isFiltering: false);
  }

  @override
  Future<void> loadMore() async {}
}

ListingItem _makeListing({
  required String id,
  required String title,
  double price = 15000,
  String condition = 'NEW',
  String? accountId = 'seller-other',
  String availabilityStatus = 'available',
  Map<String, dynamic> attributes = const {},
}) {
  return ListingItem(
    id: id,
    title: title,
    description: 'Test description',
    price: price,
    currency: 'EGP',
    condition: condition,
    categoryId: 'cat-1',
    categoryNameAr: 'أجهزة كهربائية',
    categoryNameEn: 'Appliances',
    categorySlug: 'home-appliances',
    areaNameAr: 'مدينة نصر',
    cityNameAr: 'القاهرة',
    governorateNameAr: 'القاهرة',
    sellerName: 'معرض النور',
    accountId: accountId,
    availabilityStatus: availabilityStatus,
    attributes: attributes,
  );
}

UserAccountEntity _sellerAccount({String id = 'acc-seller-1'}) {
  return UserAccountEntity(
    id: id,
    accountType: 'store',
    displayName: 'متجر الأجهزة الحديث',
    slug: 'modern-appliances',
    verificationStatus: 'approved',
    isActive: true,
    role: 'owner',
  );
}

Widget _wrapCard({
  required Widget child,
  required List<Override> overrides,
  TextDirection direction = TextDirection.rtl,
  Brightness brightness = Brightness.dark,
  Size size = const Size(180, 265),
  GoRouter? router,
}) {
  final theme = brightness == Brightness.dark
      ? ThemeData.dark(useMaterial3: true)
      : ThemeData.light(useMaterial3: true);

  if (router != null) {
    return ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
        theme: theme,
        routerConfig: router,
        builder: (context, w) => Directionality(
          textDirection: direction,
          child: w ?? const SizedBox.shrink(),
        ),
      ),
    );
  }

  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      theme: theme,
      home: Directionality(
        textDirection: direction,
        child: Scaffold(
          body: Center(
            child: SizedBox(
              width: size.width,
              height: size.height,
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('ApplianceProductCard — Ownership, States, Pricing & Overflow', () {
    testWidgets('Owned product shows منتجك badge and Manage button, hides Cart', (
      tester,
    ) async {
      String? pushedRoute;
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: Center(
                child: SizedBox(
                  width: 180,
                  height: 265,
                  child: ApplianceProductCard(
                    item: _makeListing(
                      id: 'own-1',
                      title: 'ثلاجة سامسونج إنفرتر 18 قدم',
                      accountId: 'acc-seller-1',
                      condition: 'NEW',
                      attributes: const {'brand': 'Samsung', 'rating': 4.8},
                    ),
                  ),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/seller-center/listings/:id/edit',
            builder: (context, state) {
              pushedRoute = state.uri.toString();
              return const Scaffold(body: Text('Edit Screen'));
            },
          ),
        ],
      );

      final cartRepo = _InMemoryCartRepository();
      await tester.pumpWidget(
        _wrapCard(
          child: const SizedBox.shrink(),
          router: router,
          overrides: [
            cartRepositoryProvider.overrideWithValue(cartRepo),
            accountCapabilitiesProvider.overrideWithValue(
              AccountCapabilities(
                isAuthenticated: true,
                activeAccount: _sellerAccount(id: 'acc-seller-1'),
                accounts: [_sellerAccount(id: 'acc-seller-1')],
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('product_owned_badge_own-1')), findsOneWidget);
      expect(find.text('منتجك'), findsOneWidget);
      expect(
        find.byKey(const Key('product_manage_button_own-1')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('product_cart_button_own-1')), findsNothing);

      await tester.tap(find.byKey(const Key('product_manage_button_own-1')));
      await tester.pumpAndSettle();
      expect(pushedRoute, '/seller-center/listings/own-1/edit');
      expect(await cartRepo.getCartItems(), isEmpty);
    });

    testWidgets(
      'Other seller product allows Add to Cart and updates quantity state',
      (tester) async {
        final cartRepo = _InMemoryCartRepository();
        await tester.pumpWidget(
          _wrapCard(
            child: ApplianceProductCard(
              item: _makeListing(
                id: 'other-1',
                title: 'غسالة إل جي أوتوماتيك 9 كيلو',
                accountId: 'acc-other-99',
                condition: 'USED',
                price: 24500,
                attributes: const {'brand': 'LG'},
              ),
            ),
            overrides: [
              cartRepositoryProvider.overrideWithValue(cartRepo),
              accountCapabilitiesProvider.overrideWithValue(
                AccountCapabilities(
                  isAuthenticated: true,
                  activeAccount: _sellerAccount(id: 'acc-seller-1'),
                  accounts: [_sellerAccount(id: 'acc-seller-1')],
                ),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('product_owned_badge_other-1')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('product_manage_button_other-1')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('product_cart_button_other-1')),
          findsOneWidget,
        );
        expect(find.text('مستعمل'), findsOneWidget);

        await tester.tap(find.byKey(const Key('product_cart_button_other-1')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('product_cart_qty_other-1')), findsOneWidget);
        expect(find.text('1'), findsOneWidget);
      },
    );

    testWidgets(
      'Out-of-stock, discounted, and long-formatted prices render with zero overflow',
      (tester) async {
        final cartRepo = _InMemoryCartRepository();
        await tester.pumpWidget(
          _wrapCard(
            size: const Size(168, 265),
            child: ApplianceProductCard(
              item: _makeListing(
                id: 'long-1',
                title: 'شاشة أوليد 85 بوصة سمارت 4K فائقة الوضوح مع نظام صوتي',
                price: 1250000,
                condition: 'NEW',
                availabilityStatus: 'out_of_stock',
                attributes: const {
                  'brand': 'Samsung',
                  'originalPrice': 1500000,
                  'rating': 4.9,
                },
              ),
            ),
            overrides: [
              cartRepositoryProvider.overrideWithValue(cartRepo),
              accountCapabilitiesProvider.overrideWithValue(
                const AccountCapabilities.guest(),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('جديد'), findsOneWidget);
        expect(find.text('1,250,000 ج.م'), findsOneWidget);
        expect(find.text('1,500,000 ج.م'), findsOneWidget);
        expect(find.text('-17%'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Verified Stores Overflow', () {
    testWidgets('SuppliersStripSection renders without overflow at 1.3x text scale', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 780),
                textScaler: TextScaler.linear(1.3),
              ),
              child: Scaffold(
                body: SuppliersStripSection(
                  sectionKey: 'test_stores',
                  title: 'المعارض الموثقة',
                  actionLabel: 'عرض الكل',
                  onActionTap: () {},
                  providers: const [
                    SectionProviderItem(
                      id: 'p1',
                      displayName: 'معرض الشروق للأجهزة المنزلية الحديثة',
                      slug: 'shorouk-appliances',
                      accountType: 'store',
                      isVerified: true,
                      specialtyAr: 'أجهزة كهربائية وشاشات',
                      specialtyEn: 'Home Appliances',
                      listingsCount: 42,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('المعارض الموثقة'), findsOneWidget);
      expect(find.text('عرض الكل'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('AppliancesDecorHomePage — Buyer/Seller, Filters & Layout', () {
    SectionHomeFeed makeFeed() {
      return SectionHomeFeed(
        section: const SectionInfo(
          id: 'sec-appliances',
          slug: AppliancesDecorHomePage.sectionSlug,
          canonicalSlug: AppliancesDecorHomePage.sectionSlug,
          nameAr: 'الأجهزة والديكور',
          nameEn: 'Appliances & Decor',
        ),
        latest: [
          _makeListing(
            id: 'p-own',
            title: 'ميكروويف شارب 34 لتر',
            accountId: 'acc-seller-1',
            condition: 'NEW',
          ),
          _makeListing(
            id: 'p-other',
            title: 'كنبة زاوية مودرن 4 قطع',
            accountId: 'acc-other-2',
            condition: 'USED',
            price: 18500,
          ),
        ],
        providers: const [
          SectionProviderItem(
            id: 'prov-1',
            displayName: 'معرض النخبة',
            slug: 'elite-store',
            accountType: 'store',
            isVerified: true,
            specialtyAr: 'أثاث وديكور',
            specialtyEn: 'Furniture & Decor',
            listingsCount: 18,
          ),
        ],
        filterConfig: const SectionFilterConfig(
          sectionSlug: AppliancesDecorHomePage.sectionSlug,
          supportsPriceRange: true,
          supportsCondition: true,
        ),
      );
    }

    List<Override> baseOverrides({
      required _FakeSectionHomeController controller,
      required AccountCapabilities capabilities,
      int pendingOrders = 0,
    }) {
      return [
        sectionHomeControllerProvider(AppliancesDecorHomePage.sectionSlug)
            .overrideWith((ref) => controller),
        accountCapabilitiesProvider.overrideWithValue(capabilities),
        isOfflineProvider.overrideWith((ref) => Stream.value(false)),
        sessionProvider.overrideWith(
          () => _FakeSessionNotifier(
            capabilities.isAuthenticated
                ? const SessionState.authenticated(userId: 'u-1')
                : const SessionState.unauthenticated(),
          ),
        ),
        deviceLocationDetectionProvider.overrideWith(
          (ref) => DeviceLocationController(
            ref,
          )..state = const DeviceLocationDetectionState(
            hasAttempted: true,
            detectedLabel: 'القاهرة',
          ),
        ),
        electronicsDecorConfigProvider.overrideWith(
          (ref) async => ElectronicsDecorRemoteConfig.fallback,
        ),
        sellerCommerceDashboardProvider.overrideWith(
          (ref) async => SellerCommerceDashboardData(
            salesTodayEgp: 0,
            ordersTodayCount: pendingOrders,
            totalSalesEgp: 0,
            totalOrdersCount: pendingOrders,
            newOrdersCount: pendingOrders,
            pendingConfirmationCount: pendingOrders,
            inProgressOrdersCount: 0,
            returnRequestsCount: 0,
            activeProducts: 2,
            draftProducts: 0,
            pendingReviewProducts: 0,
            rejectedProducts: 0,
            suspendedProducts: 0,
            lowStockProducts: 0,
            outOfStockProducts: 0,
            topProducts: const [],
            recentAlerts: const [],
          ),
        ),
        activeRoomsProvider.overrideWith((ref) async => const []),
        publishedLooksProvider(null).overrideWith((ref) async => const []),
        publishedBundlesProvider(null).overrideWith((ref) async => const []),
        preOwnedProductsProvider.overrideWith((ref) async => const []),
        editorialCollectionsProvider.overrideWith((ref) async => const []),
        dailyHighlightsProvider.overrideWith(
          (ref) async => const DailyHighlightsModel(),
        ),
        appliancesDiscoveryControllerProvider.overrideWith(
          (ref) => _FakeDiscoveryController(controller.state.listings),
        ),
        cartRepositoryProvider.overrideWithValue(_InMemoryCartRepository()),
      ];
    }

    testWidgets(
      'Buyer Home: clean RTL AppBar, no Seller alert, interactive categories & quick filters',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final fakeController = _FakeSectionHomeController(
          SectionHomeState(
            feed: makeFeed(),
            listings: makeFeed().latest,
            isInitialLoading: false,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: baseOverrides(
              controller: fakeController,
              capabilities: const AccountCapabilities.guest(),
              pendingOrders: 5,
            ),
            child: MaterialApp(
              theme: ThemeData.dark(useMaterial3: true),
              home: const Directionality(
                textDirection: TextDirection.rtl,
                child: AppliancesDecorHomePage(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Clean AppBar: title + location + notifications + drawer; NO seller banner/alert
        expect(find.byKey(const Key('appliances_home_app_bar')), findsOneWidget);
        expect(find.text('الأجهزة والديكور'), findsOneWidget);
        expect(
          find.byKey(const Key('appliances_location_selector')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('appliances_notifications_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('appliances_drawer_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('seller_pending_orders_alert')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('appliances_open_seller_center_button')),
          findsNothing,
        );

        // Open Unified Category Selector dropdown -> select screens -> applies filter
        await tester.tap(find.byKey(const Key('appliances_category_selector')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('appliances_category_option_screens')),
        );
        await tester.pumpAndSettle();
        expect(fakeController.lastAppliedFilter?.subcategorySlug, 'tvs-screens');

        // Tap quick filter 'جديد' -> applies condition = NEW
        await tester.tap(find.byKey(const Key('quick_filter_new')));
        await tester.pumpAndSettle();
        expect(fakeController.lastAppliedFilter?.condition, 'NEW');

        // Tap quick filter 'بضمان' -> applies dynamicFilters['hasWarranty'] = true
        await tester.tap(find.byKey(const Key('quick_filter_warranty')));
        await tester.pumpAndSettle();
        expect(
          fakeController.lastAppliedFilter?.dynamicFilters['hasWarranty'],
          isTrue,
        );

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Seller Home: shows dismissible pending orders alert strip with real count',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final fakeController = _FakeSectionHomeController(
          SectionHomeState(
            feed: makeFeed(),
            listings: makeFeed().latest,
            isInitialLoading: false,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: baseOverrides(
              controller: fakeController,
              capabilities: AccountCapabilities(
                isAuthenticated: true,
                activeAccount: _sellerAccount(id: 'acc-seller-1'),
                accounts: [_sellerAccount(id: 'acc-seller-1')],
                approvedSectionSlugs: const {'home-appliances'},
              ),
              pendingOrders: 3,
            ),
            child: MaterialApp(
              theme: ThemeData.dark(useMaterial3: true),
              home: const Directionality(
                textDirection: TextDirection.rtl,
                child: AppliancesDecorHomePage(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('seller_pending_orders_alert')),
          findsOneWidget,
        );
        expect(
          find.text('لديك 3 طلبات معلقة بانتظار المراجعة'),
          findsOneWidget,
        );

        // Dismiss the alert strip
        await tester.tap(find.byKey(const Key('seller_pending_orders_dismiss')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('seller_pending_orders_alert')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
