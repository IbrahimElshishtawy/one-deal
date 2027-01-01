import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/app/app_router.dart';
import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/fashion_accessories/presentation/pages/fashion_buyer_navigation_shell.dart';
import 'package:market_space/features/fashion_accessories/presentation/providers/fashion_workspace_providers.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';

void main() {
  testWidgets(
    'app router accepts the Fashion shell routes without duplicates',
    (tester) async {
      final router = AppRouter.createRouter(
        initialLocation: RouteNames.fashion,
      );
      addTearDown(router.dispose);

      expect(router.namedLocation(RouteNames.fashionName), RouteNames.fashion);
      expect(
        router.namedLocation(RouteNames.fashionReelsName),
        RouteNames.fashionReels,
      );
      expect(
        router.namedLocation(RouteNames.fashionCartName),
        RouteNames.fashionCart,
      );
      expect(
        router.namedLocation(RouteNames.fashionMapName),
        RouteNames.fashionMap,
      );
      expect(
        router.namedLocation(RouteNames.fashionOrdersName),
        RouteNames.fashionOrders,
      );
      expect(
        router.namedLocation(RouteNames.fashionFavoritesName),
        RouteNames.fashionFavorites,
      );
    },
  );

  test(
    'forced Fashion buyer navigation has the five required destinations',
    () {
      final config = SectionNavigationRegistry.resolveConfig(
        MapCategoryRegistry.fashionSlug,
        const AccountCapabilities.guest(),
        forceBuyerMode: true,
      );

      expect(config.items.map((item) => item.id), [
        SectionNavigationRegistry.homeTabId,
        SectionNavigationRegistry.reelsTabId,
        SectionNavigationRegistry.cartTabId,
        SectionNavigationRegistry.mapTabId,
        SectionNavigationRegistry.ordersTabId,
      ]);
      expect(config.items.map((item) => item.destination), [
        RouteNames.fashion,
        RouteNames.fashionReels,
        RouteNames.fashionCart,
        RouteNames.fashionMap,
        RouteNames.fashionOrders,
      ]);
      expect(
        config.items.every(
          (item) => item.categoryContext == MapCategoryRegistry.fashionSlug,
        ),
        isTrue,
      );
      expect(config.items.map((item) => item.label), [
        'الرئيسية',
        'الريلز',
        'السلة',
        'الخريطة',
        'طلباتي',
      ]);
    },
  );

  testWidgets('Fashion shell opens and closes its isolated drawer in RTL', (
    tester,
  ) async {
    _setMobileViewport(tester);
    final router = _createTestRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(_buildApp(router));
    await tester.pumpAndSettle();

    final shellScaffold = tester.state<ScaffoldState>(
      find.descendant(
        of: find.byKey(const ValueKey('fashion_buyer_navigation_shell')),
        matching: find.byType(Scaffold),
      ),
    );
    expect(shellScaffold.isDrawerOpen, isFalse);
    expect(
      Directionality.of(tester.element(find.text('home page'))),
      TextDirection.rtl,
    );

    await tester.tap(find.text('Open Fashion Drawer'));
    await tester.pumpAndSettle();
    expect(shellScaffold.isDrawerOpen, isTrue);
    expect(find.text('اكتشف وتسوق'), findsOneWidget);
    expect(find.text('العقارات'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(shellScaffold.isDrawerOpen, isFalse);
  });

  testWidgets('Fashion tabs retain their branch state while switching', (
    tester,
  ) async {
    _setMobileViewport(tester);
    final router = _createTestRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(_buildApp(router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Increment home'));
    await tester.pump();
    expect(find.text('home count 1'), findsOneWidget);

    for (final tab in const [
      ('reels', 'reels page'),
      ('cart', 'cart page'),
      ('map', 'map page'),
      ('orders', 'orders page'),
    ]) {
      await tester.tap(find.byKey(ValueKey('section_nav_tab_${tab.$1}')));
      await tester.pumpAndSettle();
      expect(find.text(tab.$2), findsOneWidget);
    }

    await tester.tap(find.byKey(const ValueKey('section_nav_tab_home')));
    await tester.pumpAndSettle();
    expect(find.text('home count 1'), findsOneWidget);
  });
}

Widget _buildApp(GoRouter router) {
  return ProviderScope(
    overrides: [
      accountCapabilitiesProvider.overrideWithValue(
        const AccountCapabilities.guest(),
      ),
      navigationBadgeCountProvider.overrideWith((ref, badgeKey) => 0),
      fashionWorkspaceDrawerProvider.overrideWith(
        (ref) async => {
          'isSeller': false,
          'activeActivities': [],
          'sellerDrawer': [],
          'buyerDrawer': [
            {'id': 'fashion_discovery', 'titleAr': 'اكتشف وتسوق', 'items': []},
          ],
        },
      ),
    ],
    child: MaterialApp.router(
      routerConfig: router,
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
    ),
  );
}

GoRouter _createTestRouter() {
  return GoRouter(
    initialLocation: RouteNames.fashion,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            FashionBuyerNavigationShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.fashion,
                builder: (context, state) =>
                    const _TestTabPage(id: 'home', title: 'home page'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.fashionReels,
                builder: (context, state) =>
                    const _TestTabPage(id: 'reels', title: 'reels page'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.fashionCart,
                builder: (context, state) =>
                    const _TestTabPage(id: 'cart', title: 'cart page'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.fashionMap,
                builder: (context, state) =>
                    const _TestTabPage(id: 'map', title: 'map page'),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: RouteNames.fashionOrders,
                builder: (context, state) =>
                    const _TestTabPage(id: 'orders', title: 'orders page'),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

void _setMobileViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

class _TestTabPage extends StatefulWidget {
  final String id;
  final String title;

  const _TestTabPage({required this.id, required this.title});

  @override
  State<_TestTabPage> createState() => _TestTabPageState();
}

class _TestTabPageState extends State<_TestTabPage> {
  int _homeCount = 0;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.title),
          if (widget.id == 'home') ...[
            Text('home count $_homeCount'),
            TextButton(
              onPressed: () => setState(() => _homeCount++),
              child: const Text('Increment home'),
            ),
            TextButton(
              onPressed: () => FashionBuyerShellScope.openDrawerOf(context),
              child: const Text('Open Fashion Drawer'),
            ),
          ],
        ],
      ),
    );
  }
}
