import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/design_system/deal_one_ui_states.dart';
import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/drawer/config/categories/automotive_drawer.dart';
import 'package:market_space/core/navigation/drawer/config/category_drawer_registry.dart';
import 'package:market_space/core/navigation/drawer/deal_one_navigation_drawer.dart';
import 'package:market_space/core/navigation/drawer/widgets/drawer_settings_widget.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_curved_nav_bar.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_navigation_shell.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_section_bottom_nav.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/routing/route_guards.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/security/token_provider.dart';
import 'package:market_space/features/accounts/domain/entities/account_entity.dart';
import 'package:market_space/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:market_space/features/seller_verification/presentation/components/verification_shared_components.dart';

class _FakeTokenProvider implements TokenProvider {
  final bool valid;
  _FakeTokenProvider(this.valid);

  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> getAccessToken() async => valid ? 'token' : null;

  @override
  Future<String?> getRefreshToken() async => valid ? 'refresh' : null;

  @override
  Future<bool> hasValidToken() async => valid;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {}
}

const _verifiedCompanyAccount = UserAccountEntity(
  id: 'acc-company',
  displayName: 'Deal One Motors',
  slug: 'deal-one-motors',
  accountType: 'company',
  verificationStatus: 'approved',
  isActive: true,
  role: 'owner',
);

const _verifiedStoreAccount = UserAccountEntity(
  id: 'acc-store',
  displayName: 'Auto Showroom',
  slug: 'auto-showroom',
  accountType: 'store',
  verificationStatus: 'approved',
  isActive: true,
  role: 'owner',
);

const _pendingIndividualAccount = UserAccountEntity(
  id: 'acc-pending',
  displayName: 'Pending Account',
  slug: 'pending-account',
  accountType: 'individual',
  verificationStatus: 'pending',
  isActive: true,
  role: 'owner',
);

void main() {
  group('AccountCapabilities Equality, Fallback & Preferred Section', () {
    test('operator == and hashCode detect approvedSectionSlugs changes', () {
      const a = AccountCapabilities(
        isAuthenticated: true,
        activeAccount: _verifiedCompanyAccount,
        approvedSectionSlugs: {'real-estate'},
      );
      const b = AccountCapabilities(
        isAuthenticated: true,
        activeAccount: _verifiedCompanyAccount,
        approvedSectionSlugs: {'services'},
      );
      const c = AccountCapabilities(
        isAuthenticated: true,
        activeAccount: _verifiedCompanyAccount,
        approvedSectionSlugs: {'real-estate'},
      );

      expect(a, isNot(equals(b)));
      expect(a, equals(c));
      expect(a.hashCode, equals(c.hashCode));
    });

    test('effectiveAccount prefers verified active account when activeAccount is null', () {
      const caps = AccountCapabilities(
        isAuthenticated: true,
        activeAccount: null,
        accounts: [_pendingIndividualAccount, _verifiedCompanyAccount],
      );

      expect(caps.effectiveAccount?.id, _verifiedCompanyAccount.id);
      expect(caps.hasVerifiedListingManagementRole, isTrue);
    });

    test('preferredSellerSectionSlug avoids hardcoded real-estate for non-real-estate sellers', () {
      const caps = AccountCapabilities(
        isAuthenticated: true,
        activeAccount: _verifiedStoreAccount,
        approvedSectionSlugs: {'fashion'},
      );

      expect(caps.preferredSellerSectionSlug, 'fashion');
    });
  });

  group('Category Capability & Section Navigation Registry Fixes', () {
    test('AutomotiveDrawer requires manageAutomotiveListings (not manageAppliancesListings)', () {
      final item = AutomotiveDrawer.items().firstWhere(
        (i) => i.id == 'drawer_cars_my_listings',
      );
      expect(
        item.requiredCapability,
        NavigationCapability.manageAutomotiveListings,
      );
    });

    test('Cars section grants My Listings to verified store car sellers', () {
      const carStoreCaps = AccountCapabilities(
        isAuthenticated: true,
        activeAccount: _verifiedStoreAccount,
        approvedSectionSlugs: {'cars'},
      );

      final config = SectionNavigationRegistry.resolveConfig(
        'cars',
        carStoreCaps,
      );
      expect(config.items.last.id, SectionNavigationRegistry.myListingsTabId);
      expect(
        config.items.last.destination,
        RouteNames.sellerManagementFor('cars', 'listings'),
      );
      expect(config.floatingAction, isNotNull);
    });

    test('Appliances section respects useSavedCart capability flag', () {
      const noCartCaps = AccountCapabilities.guest(isCartSupported: false);
      final config = SectionNavigationRegistry.resolveConfig(
        'home-appliances',
        noCartCaps,
      );
      expect(
        config.items.any((i) => i.id == SectionNavigationRegistry.cartTabId),
        isFalse,
      );
    });

    test(
      'defaultConfig does not duplicate RouteNames.root on Categories tab',
      () {
        final items = SectionNavigationRegistry.defaultConfig.items;
        expect(items[0].destination, RouteNames.root);
        expect(items[1].destination, RouteNames.search);
      },
    );
  });

  group('Main Hub Drawer & Dark Mode Fixes', () {
    test('CategoryDrawerRegistry preserves deal_one slug and exposes Messages without fake section', () {
      const authCaps = AccountCapabilities(
        isAuthenticated: true,
        activeAccount: _pendingIndividualAccount,
      );
      final resolved = CategoryDrawerRegistry.resolve('deal_one', authCaps);
      expect(resolved.activeCategorySlug, 'deal_one');
      expect(resolved.categoryActions, isEmpty);

      final chatItem = resolved.accountManagementItems.firstWhere(
        (i) => i.id == 'drawer_account_conversations',
      );
      expect(chatItem.queryParameters, isEmpty);
    });

    testWidgets(
      'Main Hub Drawer allows navigating to Real Estate (not a no-op)',
      (tester) async {
        String? navigatedRoute;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              accountCapabilitiesProvider.overrideWithValue(
                const AccountCapabilities.guest(),
              ),
              myAccountsProvider.overrideWith((ref) async => const []),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: DealOneNavigationDrawer(
                  activeCategorySlug: 'deal_one',
                  onRouteSelected: (route) => navigatedRoute = route,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('drawer_category_real-estate')));
        await tester.pumpAndSettle();

        expect(navigatedRoute, RouteNames.realEstate);
      },
    );

    testWidgets('DrawerSettingsWidget adapts icon color in Dark Mode', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            body: DrawerSettingsWidget(isArabic: false, onTap: () {}),
          ),
        ),
      );

      final icon = tester.widget<Icon>(find.byIcon(Icons.settings_outlined));
      expect(icon.color, const Color(0xFF93C5FD));
    });
  });

  group('DealOneSectionBottomNav Active Indicator & Reduce Motion', () {
    testWidgets(
      'Unmatched activeTabId hides active pill instead of highlighting Home',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              accountCapabilitiesProvider.overrideWithValue(
                const AccountCapabilities.guest(),
              ),
            ],
            child: const MaterialApp(
              home: Scaffold(
                bottomNavigationBar: DealOneSectionBottomNav(
                  sectionId: 'cars',
                  activeTabId: SectionNavigationRegistry.chatTabId,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final curvedNav = tester.widget<DealOneCurvedNavBar>(
          find.byType(DealOneCurvedNavBar),
        );
        expect(curvedNav.activeIndex, -1);
        expect(
          find.byKey(const Key('deal_one_nav_active_circle')),
          findsNothing,
        );
        final centerDecor =
            tester
                    .widget<AnimatedContainer>(
                      find.byKey(const Key('deal_one_nav_center_circle_map')),
                    )
                    .decoration
                as BoxDecoration;
        expect(centerDecor.color, Colors.white);
      },
    );
  });

  group(
    'DealOneAnimatedBranchContainer State Preservation & Rapid Switching',
    () {
      testWidgets(
        'Preserves scroll state across rapid tab switches and settles offstage',
        (tester) async {
          final scrollController = ScrollController();
          addTearDown(scrollController.dispose);
          int currentIndex = 0;

          late StateSetter outerSetState;
          await tester.pumpWidget(
            MaterialApp(
              home: StatefulBuilder(
                builder: (context, setState) {
                  outerSetState = setState;
                  return Scaffold(
                    body: DealOneAnimatedBranchContainer(
                      currentIndex: currentIndex,
                      children: [
                        ListView.builder(
                          controller: scrollController,
                          itemCount: 50,
                          itemBuilder: (_, i) =>
                              ListTile(title: Text('Home Item $i')),
                        ),
                        const Center(child: Text('Favorites View')),
                        const Center(child: Text('Orders View')),
                        const Center(child: Text('Profile View')),
                      ],
                    ),
                  );
                },
              ),
            ),
          );

          scrollController.jumpTo(350);
          await tester.pump();
          expect(scrollController.offset, 350);

          // Rapidly switch tabs without settling in between
          outerSetState(() => currentIndex = 1);
          await tester.pump(const Duration(milliseconds: 50));
          outerSetState(() => currentIndex = 2);
          await tester.pump(const Duration(milliseconds: 50));
          outerSetState(() => currentIndex = 3);
          await tester.pumpAndSettle();

          expect(find.text('Profile View'), findsOneWidget);
          expect(find.text('Favorites View'), findsNothing);

          // Return to Home and verify scroll position was preserved
          outerSetState(() => currentIndex = 0);
          await tester.pumpAndSettle();
          expect(scrollController.offset, 350);
        },
      );
    },
  );

  group('SessionRouteGuard & Dead-End Prevention', () {
    testWidgets(
      'Protects seller, business center, create listing, and conversation routes',
      (tester) async {
        final guard = SessionRouteGuard(
          tokenProvider: _FakeTokenProvider(false),
          isAuthenticatedProvider: () => false,
        );

        late BuildContext capturedContext;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) {
                capturedContext = context;
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        for (final path in [
          RouteNames.createListing,
          RouteNames.sellerCenter,
          RouteNames.sellerSettings,
          RouteNames.businessCenter,
          '/business-center/activities/123',
          RouteNames.myMemberships,
          '/sections/real-estate/onboarding',
          '/seller/cars/listings',
          RouteNames.conversations,
          '/conversations/conv-1',
        ]) {
          final redirect = await guard.evaluateRedirect(capturedContext, path);
          expect(
            redirect,
            startsWith('${RouteNames.login}?redirect='),
            reason: '$path must redirect unauthenticated users to login',
          );
        }
      },
    );

    testWidgets(
      'VerificationAppBar renders Home escape button when stack cannot pop',
      (tester) async {
        String? lastLocation;
        final router = GoRouter(
          initialLocation: RouteNames.sellerVerificationTracking,
          routes: [
            GoRoute(
              path: RouteNames.root,
              builder: (_, _) {
                lastLocation = RouteNames.root;
                return const Scaffold(body: Text('Root Home'));
              },
            ),
            GoRoute(
              path: RouteNames.sellerVerificationTracking,
              builder: (_, _) => const Scaffold(
                appBar: VerificationAppBar(title: 'Track'),
                body: Text('Tracking'),
              ),
            ),
          ],
        );

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.home_outlined), findsOneWidget);
        await tester.tap(find.byIcon(Icons.home_outlined));
        await tester.pumpAndSettle();

        expect(lastLocation, RouteNames.root);
        expect(find.text('Root Home'), findsOneWidget);
      },
    );

    test('SessionRouteGuard.isSafeRedirectTarget blocks auth loops & malformed paths', () {
      expect(
        SessionRouteGuard.isSafeRedirectTarget('/seller-center?tab=1'),
        isTrue,
      );
      expect(SessionRouteGuard.isSafeRedirectTarget('/profile'), isTrue);
      expect(SessionRouteGuard.isSafeRedirectTarget('/login'), isFalse);
      expect(SessionRouteGuard.isSafeRedirectTarget('/login?foo=1'), isFalse);
      expect(SessionRouteGuard.isSafeRedirectTarget('/sign-up'), isFalse);
      expect(
        SessionRouteGuard.isSafeRedirectTarget('/otp-verification'),
        isFalse,
      );
      expect(
        SessionRouteGuard.isSafeRedirectTarget('/verification-success'),
        isFalse,
      );
      expect(SessionRouteGuard.isSafeRedirectTarget('//evil.com'), isFalse);
      expect(
        SessionRouteGuard.isSafeRedirectTarget('https://evil.com'),
        isFalse,
      );
      expect(SessionRouteGuard.isSafeRedirectTarget(null), isFalse);
    });

    testWidgets(
      'DealOneSubPageHeader falls back to RouteNames.root when stack cannot pop',
      (tester) async {
        final router = GoRouter(
          initialLocation: RouteNames.settings,
          routes: [
            GoRoute(
              path: RouteNames.root,
              builder: (_, _) => const Scaffold(body: Text('Root Landing')),
            ),
            GoRoute(
              path: RouteNames.settings,
              builder: (_, _) => const Scaffold(
                body: SafeArea(
                  child: Column(
                    children: [DealOneSubPageHeader(title: 'Settings')],
                  ),
                ),
              ),
            ),
          ],
        );

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(InkWell).first);
        await tester.pumpAndSettle();

        expect(find.text('Root Landing'), findsOneWidget);
      },
    );
  });
}
