import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/drawer/config/categories/services_drawer.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/security/session_state.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/accounts/domain/entities/account_entity.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';
import 'package:market_space/features/services_engineering/presentation/navigation/engineering_navigation_config.dart';
import 'package:market_space/features/services_engineering/presentation/pages/engineering_buyer_requests_page.dart';
import 'package:market_space/features/services_engineering/presentation/pages/engineering_seller_requests_page.dart';
import 'package:market_space/features/transactions/application/transaction_center_providers.dart';
import 'package:market_space/features/transactions/domain/entities/transaction_center_entities.dart';

UserAccountEntity _engineeringProviderAccount({
  String accountType = 'office',
  String role = 'owner',
  String verificationStatus = 'approved',
}) {
  return UserAccountEntity(
    id: 'acc_eng_1',
    displayName: 'Apex Engineering Office',
    slug: 'apex-engineering',
    accountType: accountType,
    role: role,
    verificationStatus: verificationStatus,
    isActive: true,
  );
}

class _AuthenticatedSessionNotifier extends SessionNotifier {
  @override
  SessionState build() => const SessionState(status: SessionStatus.authenticated);
}

AccountCapabilities _verifiedEngineeringCapabilities({
  String accountType = 'office',
  String role = 'owner',
}) {
  final account = _engineeringProviderAccount(
    accountType: accountType,
    role: role,
  );
  return AccountCapabilities(
    isAuthenticated: true,
    activeAccount: account,
    accounts: [account],
    approvedSectionSlugs: const {MapCategoryRegistry.servicesSlug},
  );
}

void main() {
  group('Engineering Services Bottom Navigation (Buyer & Seller)', () {
    test('Buyer mode resolves exact 5 tabs in required order without Favorites', () {
      final config = SectionNavigationRegistry.resolveConfig(
        MapCategoryRegistry.servicesSlug,
        const AccountCapabilities.guest(),
      );

      expect(config.items.length, 5);
      expect(
        config.items.map((e) => e.labelEn).toList(),
        [
          'Discover',
          'Search',
          'My Requests',
          'My Consultations',
          'Conversations',
        ],
      );
      expect(
        config.items.any((e) => e.id == SectionNavigationRegistry.favoritesTabId),
        isFalse,
      );
      expect(
        config.items.map((e) => e.destination).toList(),
        [
          RouteNames.homeServices,
          RouteNames.engineeringSearch,
          RouteNames.engineeringMyRequests,
          RouteNames.engineeringConsultations,
          RouteNames.engineeringConversations,
        ],
      );
    });

    test('Seller mode resolves exact 5 tabs in required order for approved provider', () {
      final config = SectionNavigationRegistry.resolveConfig(
        MapCategoryRegistry.servicesSlug,
        _verifiedEngineeringCapabilities(accountType: 'company'),
      );

      expect(config.items.length, 5);
      expect(
        config.items.map((e) => e.labelEn).toList(),
        ['Dashboard', 'My Services', 'Requests', 'Conversations', 'My Projects'],
      );
      expect(
        config.items.map((e) => e.destination).toList(),
        [
          RouteNames.engineeringSellerDashboard,
          RouteNames.engineeringSellerServices,
          RouteNames.engineeringSellerRequests,
          RouteNames.engineeringSellerConversations,
          RouteNames.engineeringSellerProjects,
        ],
      );
    });

    test('Switching to Buyer mode overrides seller bar without losing RBAC', () {
      final caps = _verifiedEngineeringCapabilities();
      final buyerOverride = SectionNavigationRegistry.resolveConfig(
        MapCategoryRegistry.servicesSlug,
        caps,
        forceBuyerMode: true,
      );

      expect(
        buyerOverride.items.map((e) => e.labelEn).toList(),
        [
          'Discover',
          'Search',
          'My Requests',
          'My Consultations',
          'Conversations',
        ],
      );
    });

    test('RBAC blocks seller tabs for non-engineering provider types (factory/store)', () {
      final factoryCaps = _verifiedEngineeringCapabilities(accountType: 'factory');
      final config = SectionNavigationRegistry.resolveConfig(
        MapCategoryRegistry.servicesSlug,
        factoryCaps,
      );

      expect(factoryCaps.canManageEngineeringServices, isFalse);
      expect(
        config.items.map((e) => e.labelEn).toList(),
        [
          'Discover',
          'Search',
          'My Requests',
          'My Consultations',
          'Conversations',
        ],
      );
    });

    test('Admin-safe policy cannot bypass RBAC or expose unregistered routes', () {
      final guestItems = EngineeringNavigationConfig.resolveAdminSafeNavigationItems(
        capabilities: const AccountCapabilities.guest(),
        forceBuyerMode: false,
        adminOrderedTabIds: const ['dashboard', 'home', 'search'],
      );

      expect(guestItems.length, 5);
      expect(guestItems.any((i) => i.id == 'dashboard'), isFalse);
      expect(
        guestItems.every(
          (i) => EngineeringNavigationConfig.registeredRoutes.contains(
            i.destination,
          ),
        ),
        isTrue,
      );
    });
  });

  group('Engineering Services Request Buckets & Isolation', () {
    test('Buyer My Requests has all 9 lifecycle buckets', () {
      expect(EngineeringBuyerRequestBucket.values.length, 9);
      expect(
        EngineeringBuyerRequestBucket.values.map((e) => e.labelEn).toList(),
        [
          'New Requests',
          'Awaiting Quotes',
          'Received Quotes',
          'Negotiations',
          'Pending Approval',
          'Accepted',
          'In Progress',
          'Completed',
          'Cancelled',
        ],
      );
    });

    test('My Consultations has all 6 lifecycle buckets', () {
      expect(EngineeringConsultationBucket.values.length, 6);
      expect(
        EngineeringConsultationBucket.values.map((e) => e.labelEn).toList(),
        [
          'Upcoming',
          'Pending',
          'Confirmed',
          'In Progress',
          'Completed',
          'Cancelled',
        ],
      );
    });

    test('Seller Requests has all 6 lifecycle buckets', () {
      expect(EngineeringSellerRequestBucket.values.length, 6);
      expect(
        EngineeringSellerRequestBucket.values.map((e) => e.labelEn).toList(),
        [
          'New Requests',
          'Needs Quotation',
          'Submitted Quotes',
          'Negotiations',
          'Accepted',
          'Rejected / Expired',
        ],
      );
    });

    test('Strictly isolates engineering requests from real-estate and appliances', () {
      const requests = [
        BuyerRequestEntity(
          id: 'r1',
          reference: 'ENG-1',
          sectionSlug: 'services',
          title: 'Structural Design',
          description: 'Villa structural drawings',
          status: 'OPEN',
          acceptanceMode: 'EXCLUSIVE',
          currency: 'EGP',
        ),
        BuyerRequestEntity(
          id: 'r2',
          reference: 'RE-1',
          sectionSlug: 'real-estate',
          title: 'Apartment Purchase',
          description: '3BR apartment',
          status: 'OPEN',
          acceptanceMode: 'EXCLUSIVE',
          currency: 'EGP',
        ),
        BuyerRequestEntity(
          id: 'r3',
          reference: 'APP-1',
          sectionSlug: 'home-appliances',
          title: 'Kitchen Appliances',
          description: 'Oven & fridge',
          status: 'OPEN',
          acceptanceMode: 'EXCLUSIVE',
          currency: 'EGP',
        ),
      ];

      final filtered =
          EngineeringNavigationConfig.filterEngineeringRequests(requests);
      expect(filtered.length, 1);
      expect(filtered.first.id, 'r1');
    });

    test('Deep link builders produce valid registered paths', () {
      expect(
        RouteNames.engineeringRequestDetailFor('req-42'),
        '/home-services/requests/req-42',
      );
      expect(
        RouteNames.engineeringQuoteDetailFor('req-42'),
        '/home-services/quotes/req-42',
      );
      expect(
        RouteNames.engineeringProjectDetailFor('proj-99'),
        '/home-services/projects/proj-99',
      );
      expect(
        RouteNames.engineeringConsultationDetailFor('cons-7'),
        '/home-services/consultations/cons-7',
      );
    });
  });

  group('Engineering Services Drawer & Request Hub Widgets (RTL + Dark Theme)', () {
    testWidgets('Buyer Section Drawer renders all 11 items in RTL Dark Theme', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWith(_AuthenticatedSessionNotifier.new),
            accountCapabilitiesProvider.overrideWithValue(
              const AccountCapabilities(isAuthenticated: true),
            ),
          ],
          child: MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(body: ServicesDrawer()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('services_buyer_profile')), findsOneWidget);
      expect(find.byKey(const Key('services_buyer_addresses')), findsOneWidget);
      expect(
        find.byKey(const Key('services_buyer_favorites')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('services_buyer_transactions')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('services_buyer_agreements')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('services_buyer_comparison')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('services_buyer_reviews')), findsOneWidget);
      expect(find.byKey(const Key('services_buyer_support')), findsOneWidget);
      expect(
        find.byKey(const Key('services_buyer_section_settings')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('services_buyer_notification_settings')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('services_buyer_switch_to_seller')),
        findsOneWidget,
      );
    });

    testWidgets('Seller Section Drawer renders all 13 items for approved provider', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWith(_AuthenticatedSessionNotifier.new),
            accountCapabilitiesProvider.overrideWithValue(
              _verifiedEngineeringCapabilities(),
            ),
          ],
          child: MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(body: ServicesDrawer()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('services_seller_professional_profile')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('services_seller_office_profile')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('services_seller_specialties')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('services_seller_portfolio')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('services_seller_team')), findsOneWidget);
      expect(
        find.byKey(const Key('services_seller_availability')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('services_seller_coverage')), findsOneWidget);
      expect(find.byKey(const Key('services_seller_reviews')), findsOneWidget);
      expect(
        find.byKey(const Key('services_seller_analytics')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('services_seller_business_settings')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('services_seller_support')), findsOneWidget);
      expect(
        find.byKey(const Key('services_seller_notification_settings')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('services_seller_switch_to_buyer')),
        findsOneWidget,
      );
    });

    testWidgets('Buyer & Seller Request Hubs render cleanly with live provider data', (
      tester,
    ) async {
      const sampleReq = BuyerRequestEntity(
        id: 'eng_req_1',
        reference: 'ENG-101',
        sectionSlug: 'services',
        title: 'MEP Design Consultation',
        description: 'Commercial building HVAC & electrical plan',
        status: 'NEW',
        acceptanceMode: 'EXCLUSIVE',
        currency: 'EGP',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            myBuyerRequestsProvider.overrideWith((_) async => [sampleReq]),
            sellerIncomingRequestsProvider(
              MapCategoryRegistry.servicesSlug,
            ).overrideWith((_) async => [sampleReq]),
          ],
          child: MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: EngineeringBuyerRequestsPage(embeddedInShell: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('MEP Design Consultation'), findsOneWidget);
      expect(
        find.byKey(const Key('buyer_request_bucket_new_requests')),
        findsOneWidget,
      );

      await tester.pumpWidget(
        ProviderScope(
          key: const Key('seller_hub_scope'),
          overrides: [
            myBuyerRequestsProvider.overrideWith((_) async => [sampleReq]),
            sellerIncomingRequestsProvider(
              MapCategoryRegistry.servicesSlug,
            ).overrideWith((_) async => [sampleReq]),
          ],
          child: MaterialApp(
            theme: ThemeData.dark(useMaterial3: true),
            home: const Directionality(
              textDirection: TextDirection.rtl,
              child: EngineeringSellerRequestsPage(embeddedInShell: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('MEP Design Consultation'), findsOneWidget);
      expect(
        find.byKey(const Key('seller_request_bucket_new_requests')),
        findsOneWidget,
      );
    });
  });
}
