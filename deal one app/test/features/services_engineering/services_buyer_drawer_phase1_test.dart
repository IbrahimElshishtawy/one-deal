import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_guards.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/security/session_state.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';
import 'package:market_space/features/services_engineering/presentation/navigation/engineering_navigation_config.dart';
import 'package:market_space/features/services_engineering/presentation/pages/buyer/engineering_buyer_foundation_page.dart';

class _AuthenticatedBuyerSessionNotifier extends SessionNotifier {
  @override
  SessionState build() => const SessionState(status: SessionStatus.authenticated);
}

Widget _buildDrawerHarness({
  required ValueChanged<String> onRouteSelected,
  TextDirection textDirection = TextDirection.rtl,
  Size surfaceSize = const Size(390, 844),
}) {
  return ProviderScope(
    overrides: [
      sessionProvider.overrideWith(_AuthenticatedBuyerSessionNotifier.new),
      accountCapabilitiesProvider.overrideWith(
        (ref) => const AccountCapabilities(
          isAuthenticated: true,
          approvedSectionSlugs: <String>{},
        ),
      ),
      activeUserDisplayNameProvider.overrideWith((ref) => 'إبراهيم الششتاوي'),
    ],
    child: MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: MediaQuery(
        data: MediaQueryData(size: surfaceSize),
        child: Directionality(
          textDirection: textDirection,
          child: Scaffold(
            body: ServicesDrawer(onRouteSelected: onRouteSelected),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('Engineering Services Buyer Routes & Auth Guards (Phase 1)', () {
    test('all 16 dedicated buyer routes are registered and auth-protected', () {
      expect(EngineeringNavigationConfig.buyerDrawerRoutes.length, 16);
      for (final route in EngineeringNavigationConfig.buyerDrawerRoutes) {
        expect(
          route.startsWith('/home-services/buyer/'),
          isTrue,
          reason: 'Expected section-isolated buyer prefix for $route',
        );
        expect(
          EngineeringNavigationConfig.registeredRoutes.contains(route),
          isTrue,
          reason: 'Expected $route in EngineeringNavigationConfig.registeredRoutes',
        );
        expect(
          SessionRouteGuard.isProtectedPath(route),
          isTrue,
          reason: 'Expected $route to be protected by SessionRouteGuard',
        );
      }
    });

    test('project budget and library deep-link helpers include projectId', () {
      expect(
        RouteNames.engineeringProjectBudgetFor('proj_42'),
        '${RouteNames.engineeringProjectBudget}?projectId=proj_42',
      );
      expect(
        RouteNames.engineeringProjectLibraryFor('proj_42'),
        '${RouteNames.engineeringProjectLibrary}?projectId=proj_42',
      );
    });
  });

  group('ServicesDrawer Buyer Mode Hub (Phase 1)', () {
    testWidgets(
      'renders Header Card, all 5 Buyer groups, Deal One Navigation, and hides Seller tools',
      (tester) async {
        final routes = <String>[];
        await tester.pumpWidget(
          _buildDrawerHarness(onRouteSelected: routes.add),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('services_drawer_header')), findsOneWidget);
        expect(
          find.byKey(const Key('services_drawer_mode_badge')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('services_drawer_section_badge')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('services_drawer_join_seller')),
          findsOneWidget,
        );
        expect(find.text('إبراهيم الششتاوي'), findsOneWidget);
        expect(find.text('وضع المشتري'), findsOneWidget);
        expect(find.text('الخدمات الهندسية'), findsOneWidget);

        // Seller-only items must not be visible in Buyer Mode
        expect(
          find.byKey(const Key('services_drawer_seller_group')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('services_seller_professional_profile')),
          findsNothing,
        );

        // Tap Amber CTA -> Seller Onboarding
        await tester.tap(find.byKey(const Key('services_drawer_join_seller')));
        await tester.pump();
        expect(
          routes.last,
          RouteNames.sectionOnboardingFor(MapCategoryRegistry.servicesSlug),
        );
      },
    );

    testWidgets(
      'every single Buyer Drawer item navigates to its dedicated Engineering route',
      (tester) async {
        final routes = <String>[];
        await tester.pumpWidget(
          _buildDrawerHarness(onRouteSelected: routes.add),
        );
        await tester.pumpAndSettle();

        final expectedTiles = <String, String>{
          'services_buyer_profile': RouteNames.engineeringProfile,
          'services_buyer_addresses': RouteNames.engineeringSavedLocations,
          'services_buyer_favorites': RouteNames.engineeringFavorites,
          'services_buyer_transactions': RouteNames.engineeringTransactions,
          'services_buyer_projects': RouteNames.engineeringProjects,
          'services_buyer_appointments': RouteNames.engineeringAppointments,
          'services_buyer_agreements': RouteNames.engineeringDocuments,
          'services_buyer_comparison': RouteNames.engineeringComparison,
          'services_buyer_reviews': RouteNames.engineeringReviews,
          'services_buyer_project_budget': RouteNames.engineeringProjectBudget,
          'services_buyer_project_library':
              RouteNames.engineeringProjectLibrary,
          'services_buyer_support': RouteNames.engineeringSupport,
          'services_buyer_disputes': RouteNames.engineeringDisputes,
          'services_buyer_section_settings': RouteNames.engineeringSettings,
          'services_buyer_notification_settings':
              RouteNames.engineeringNotificationSettings,
          'services_buyer_security': RouteNames.engineeringSecurity,
        };

        final listFinder = find.byType(Scrollable).first;
        for (final entry in expectedTiles.entries) {
          final tileFinder = find.byKey(Key(entry.key));
          await tester.scrollUntilVisible(
            tileFinder,
            180,
            scrollable: listFinder,
          );
          await tester.pumpAndSettle();
          expect(
            tileFinder,
            findsOneWidget,
            reason: 'Missing drawer tile ${entry.key}',
          );
          await tester.tap(tileFinder);
          await tester.pump();
          expect(
            routes.last,
            entry.value,
            reason: 'Wrong route for ${entry.key}',
          );
        }
      },
    );

    testWidgets(
      'renders cleanly in RTL without overflow on compact (360x640) and wide (430x932) screens',
      (tester) async {
        for (final size in const [Size(360, 640), Size(430, 932)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            _buildDrawerHarness(
              onRouteSelected: (_) {},
              surfaceSize: size,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'EngineeringBuyerFoundationPage renders RTL content and optional projectId',
      (tester) async {
        await tester.pumpWidget(
          const ProviderScope(
            child: MaterialApp(
              home: Directionality(
                textDirection: TextDirection.rtl,
                child: EngineeringBuyerFoundationPage(
                  routeKey: 'project_budget',
                  titleAr: 'ميزانية وتكاليف مشاريعي',
                  titleEn: 'Project Budgets & Costs',
                  subtitleAr: 'وصف تأسيسي',
                  subtitleEn: 'Foundation description',
                  icon: Icons.account_balance_wallet_outlined,
                  projectId: 'proj_99',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('engineering_buyer_page_project_budget')),
          findsOneWidget,
        );
        expect(find.text('ميزانية وتكاليف مشاريعي'), findsWidgets);
        expect(find.text('المشروع المرتبط: proj_99'), findsOneWidget);
      },
    );
  });
}
