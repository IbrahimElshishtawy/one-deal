import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/navigation/presentation/widgets/deal_one_navigation_shell.dart';
import 'package:market_space/core/routing/route_names.dart';

void main() {
  testWidgets(
    'preserves per-tab scroll position, independent nested detail stacks, active tab reset, and Android back button',
    (tester) async {
      final branchKeys = List<GlobalKey<NavigatorState>>.generate(
        6,
        (i) => GlobalKey<NavigatorState>(debugLabel: 'test_branch_$i'),
      );
      final homeScrollController = ScrollController();
      addTearDown(homeScrollController.dispose);

      int homeBuilds = 0;
      int favBuilds = 0;

      final router = GoRouter(
        initialLocation: RouteNames.root,
        routes: [
          StatefulShellRoute(
            navigatorContainerBuilder: (context, navigationShell, children) =>
                DealOneAnimatedBranchContainer(
                  currentIndex: navigationShell.currentIndex,
                  children: children,
                ),
            builder: (context, state, navigationShell) =>
                DealOneNavigationShell(
                  navigationShell: navigationShell,
                  branchNavigatorKeys: branchKeys,
                ),
            branches: [
              StatefulShellBranch(
                navigatorKey: branchKeys[0],
                routes: [
                  GoRoute(
                    path: RouteNames.root,
                    builder: (context, state) {
                      return _StatefulTabList(
                        prefix: 'Home',
                        controller: homeScrollController,
                        onInit: () => homeBuilds++,
                        onTapItem: (i) =>
                            DealOneNavigationShellScope.pushListingDetail(
                              context,
                              'home-$i',
                            ),
                      );
                    },
                    routes: [
                      GoRoute(
                        path: 'listings/:id',
                        builder: (context, state) => Scaffold(
                          body: Center(
                            child: Text(
                              'Home Detail ${state.pathParameters['id']}',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              StatefulShellBranch(
                navigatorKey: branchKeys[1],
                routes: [
                  GoRoute(
                    path: RouteNames.favorites,
                    builder: (context, state) {
                      return _StatefulTabList(
                        prefix: 'Fav',
                        onInit: () => favBuilds++,
                        onTapItem: (i) =>
                            DealOneNavigationShellScope.pushListingDetail(
                              context,
                              'fav-$i',
                            ),
                      );
                    },
                    routes: [
                      GoRoute(
                        path: 'listings/:id',
                        builder: (context, state) => Scaffold(
                          body: Center(
                            child: Text(
                              'Fav Detail ${state.pathParameters['id']}',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              StatefulShellBranch(
                navigatorKey: branchKeys[2],
                routes: [
                  GoRoute(
                    path: RouteNames.activityHub,
                    builder: (_, _) => const Center(child: Text('Orders Root')),
                  ),
                ],
              ),
              StatefulShellBranch(
                navigatorKey: branchKeys[3],
                routes: [
                  GoRoute(
                    path: RouteNames.profile,
                    builder: (_, _) =>
                        const Center(child: Text('Profile Root')),
                  ),
                ],
              ),
              StatefulShellBranch(
                navigatorKey: branchKeys[4],
                routes: [
                  GoRoute(
                    path: RouteNames.sellerCenter,
                    builder: (_, _) =>
                        const Center(child: Text('Seller Center Root')),
                  ),
                ],
              ),
              StatefulShellBranch(
                navigatorKey: branchKeys[5],
                routes: [
                  GoRoute(
                    path: RouteNames.conversations,
                    builder: (_, _) =>
                        const Center(child: Text('Conversations Root')),
                  ),
                ],
              ),
            ],
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('en'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Scroll Home down
      homeScrollController.jumpTo(450);
      await tester.pump();
      expect(homeScrollController.offset, 450);

      // 2. Open listing detail inside Home
      await tester.tap(find.text('Home Item 10'));
      await tester.pumpAndSettle();
      expect(find.text('Home Detail home-10'), findsOneWidget);

      // 3. Switch to Favorites tab
      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();
      expect(find.text('Fav Item 0'), findsOneWidget);

      // 4 & 5. Switch back to Home and verify stack + scroll position preserved
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Home Detail home-10'), findsOneWidget);
      expect(homeScrollController.offset, 450);
      expect(homeBuilds, 1); // No unnecessary rebuild/reload

      // 6 & 7. Switch to Favorites, open detail inside Favorites, switch to Orders, return to Favorites
      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fav Item 1'));
      await tester.pumpAndSettle();
      expect(find.text('Fav Detail fav-1'), findsOneWidget);

      await tester.tap(find.text('Orders'));
      await tester.pumpAndSettle();
      expect(find.text('Orders Root'), findsOneWidget);

      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();
      expect(find.text('Fav Detail fav-1'), findsOneWidget);
      expect(favBuilds, 1);

      // 8. Re-tapping active Favorites tab pops its nested stack back to Favorites root
      await tester.tap(find.text('Favorites'));
      await tester.pumpAndSettle();
      expect(find.text('Fav Item 1'), findsOneWidget);

      // Switch to Profile and back to Home multiple times
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Profile Root'), findsOneWidget);

      // Android Back from Profile returns to Home (with its preserved Home Detail & scroll)
      await router.routerDelegate.popRoute();
      await tester.pumpAndSettle();
      expect(find.text('Home Detail home-10'), findsOneWidget);
      expect(homeScrollController.offset, 450);
    },
  );
}

class _StatefulTabList extends StatefulWidget {
  final String prefix;
  final ScrollController? controller;
  final VoidCallback onInit;
  final ValueChanged<int> onTapItem;

  const _StatefulTabList({
    required this.prefix,
    this.controller,
    required this.onInit,
    required this.onTapItem,
  });

  @override
  State<_StatefulTabList> createState() => _StatefulTabListState();
}

class _StatefulTabListState extends State<_StatefulTabList> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      child: ListView.builder(
        controller: widget.controller,
        itemCount: 40,
        itemBuilder: (_, i) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => widget.onTapItem(i),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Text('${widget.prefix} Item $i'),
          ),
        ),
      ),
    );
  }
}
