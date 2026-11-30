import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_routes.dart';
import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/drawer/config/category_drawer_registry.dart';
import 'package:market_space/core/navigation/models/navigation_item.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/accounts/domain/entities/account_entity.dart';

void main() {
  group('Navigation Contract & Single Source of Truth', () {
    test('primaryItems has stable 4-tab ordering and routes', () {
      final items = DealOneNavigationRoutes.primaryItems;
      expect(items.length, 4);
      expect(items.map((i) => i.tab).toList(), [
        DealOneNavTab.home,
        DealOneNavTab.favorites,
        DealOneNavTab.orders,
        DealOneNavTab.profile,
      ]);
      expect(items.map((i) => i.route).toList(), [
        RouteNames.root,
        RouteNames.favorites,
        RouteNames.activityHub,
        RouteNames.profile,
      ]);
    });

    test('sellerPrimaryItems routes Listings to unified SellerCenter (not hardcoded Real Estate)', () {
      final items = DealOneNavigationRoutes.sellerPrimaryItems;
      expect(items.length, 5);
      expect(items[0].route, RouteNames.root);
      expect(items[1].route, RouteNames.sellerCenter);
      expect(items[2].route, RouteNames.createListing);
      expect(items[3].route, RouteNames.conversations);
      expect(items[4].route, RouteNames.profile);
    });

    test('sellerActiveIndexForLocation derives accurate active tab for all routes', () {
      expect(DealOneNavigationRoutes.sellerActiveIndexForLocation('/'), 0);
      expect(DealOneNavigationRoutes.sellerActiveIndexForLocation('/seller-center'), 1);
      expect(DealOneNavigationRoutes.sellerActiveIndexForLocation('/business-center'), 1);
      expect(DealOneNavigationRoutes.sellerActiveIndexForLocation('/seller/services/services'), 1);
      expect(DealOneNavigationRoutes.sellerActiveIndexForLocation('/listings/create?category=cars'), 2);
      expect(DealOneNavigationRoutes.sellerActiveIndexForLocation('/conversations'), 3);
      expect(DealOneNavigationRoutes.sellerActiveIndexForLocation('/profile'), 4);
    });

    test('tabForLocation maps primary shell routes and returns null for nested pages', () {
      expect(DealOneNavigationRoutes.tabForLocation('/'), DealOneNavTab.home);
      expect(DealOneNavigationRoutes.tabForLocation('/favorites'), DealOneNavTab.favorites);
      expect(DealOneNavigationRoutes.tabForLocation(RouteNames.activityHub), DealOneNavTab.orders);
      expect(DealOneNavigationRoutes.tabForLocation('${RouteNames.activityHub}?tab=favorites'), DealOneNavTab.favorites);
      expect(DealOneNavigationRoutes.tabForLocation('/profile'), DealOneNavTab.profile);
      expect(DealOneNavigationRoutes.tabForLocation('/listings/123'), isNull);
      expect(DealOneNavigationRoutes.tabForLocation('/business-center'), isNull);
    });
  });

  group('Per-Section Permission Isolation in Navbar & Drawer', () {
    test('Real Estate approved seller sees seller tab ONLY in Real Estate, Favorites in Services', () {
      final caps = AccountCapabilities(
        isAuthenticated: true,
        activeAccount: const UserAccountEntity(
          id: 'acc-1',
          displayName: 'Ibrahim',
          slug: 'ibrahim',
          accountType: 'company',
          verificationStatus: 'approved',
          isActive: true,
          role: 'owner',
        ),
        approvedSectionSlugs: const {'real-estate'},
      );

      final reNav = SectionNavigationRegistry.resolveConfig('real-estate', caps);
      final srvNav = SectionNavigationRegistry.resolveConfig('services', caps);
      final bmNav = SectionNavigationRegistry.resolveConfig('building-materials', caps);

      expect(reNav.items.last.id, SectionNavigationRegistry.myListingsTabId);
      expect(srvNav.items.last.id, SectionNavigationRegistry.favoritesTabId);
      expect(bmNav.items.last.id, SectionNavigationRegistry.favoritesTabId);
    });

    test('CategoryDrawerRegistry preserves section query parameter on Conversations & includes Business Center', () {
      final caps = AccountCapabilities(
        isAuthenticated: true,
        activeAccount: const UserAccountEntity(
          id: 'acc-1',
          displayName: 'Ibrahim',
          slug: 'ibrahim',
          accountType: 'company',
          verificationStatus: 'approved',
          isActive: true,
          role: 'owner',
        ),
        approvedSectionSlugs: const {'services'},
      );

      final drawerConfig = CategoryDrawerRegistry.resolve('services', caps);
      final chatItem = drawerConfig.accountManagementItems.firstWhere(
        (i) => i.id == 'drawer_account_conversations',
      );
      expect(chatItem.queryParameters['section'], 'services');

      final businessCenterItem = drawerConfig.accountManagementItems.firstWhere(
        (i) => i.id == 'drawer_account_business_center',
      );
      expect(businessCenterItem.route, RouteNames.businessCenter);
    });
  });
}
