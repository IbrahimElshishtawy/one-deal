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
    test('primaryItems has stable 5-slot buyer ordering with Home centered', () {
      final items = DealOneNavigationRoutes.primaryItems;
      expect(items.length, 5);
      expect(items.map((i) => i.id).toList(), [
        'favorites',
        'orders',
        'home',
        'profile',
        'menu',
      ]);
      expect(items.map((i) => i.route).toList(), [
        RouteNames.favorites,
        RouteNames.activityHub,
        RouteNames.root,
        RouteNames.profile,
        '',
      ]);
      expect(
        DealOneNavigationRoutes.buyerActiveIndexForBranch(
          DealOneNavTab.home.index,
        ),
        2,
      );
    });

    test('sellerPrimaryItems routes Listings to unified SellerCenter and Bookings to incoming service requests with Home centered', () {
      final items = DealOneNavigationRoutes.sellerPrimaryItems;
      expect(items.length, 5);
      expect(items[0].route, RouteNames.sellerCenter);
      expect(items[1].route, '/seller/services/services?tab=incoming');
      expect(items[2].route, RouteNames.root);
      expect(items[3].route, RouteNames.conversations);
      expect(items[4].route, RouteNames.profile);
    });

    test('sellerActiveIndexForLocation derives accurate active tab for all routes', () {
      expect(DealOneNavigationRoutes.sellerActiveIndexForLocation('/'), 2);
      expect(DealOneNavigationRoutes.sellerActiveIndexForLocation('/seller-center'), 0);
      expect(DealOneNavigationRoutes.sellerActiveIndexForLocation('/business-center'), 0);
      expect(DealOneNavigationRoutes.sellerActiveIndexForLocation('/seller/services/services'), 0);
      expect(DealOneNavigationRoutes.sellerActiveIndexForLocation('/seller/services/services?tab=incoming'), 1);
      expect(DealOneNavigationRoutes.sellerActiveIndexForLocation('/seller/cars/services?tab=incoming'), 1);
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

    test('shouldShowPrimaryBottomBar is true only on primary root tabs and false on nested detail/edit routes', () {
      expect(DealOneNavigationRoutes.shouldShowPrimaryBottomBar('/'), isTrue);
      expect(DealOneNavigationRoutes.shouldShowPrimaryBottomBar('/favorites'), isTrue);
      expect(DealOneNavigationRoutes.shouldShowPrimaryBottomBar('/activity-hub?tab=rfq'), isTrue);
      expect(DealOneNavigationRoutes.shouldShowPrimaryBottomBar('/profile'), isTrue);
      expect(DealOneNavigationRoutes.shouldShowPrimaryBottomBar('/seller-center'), isTrue);
      expect(DealOneNavigationRoutes.shouldShowPrimaryBottomBar('/conversations'), isTrue);

      expect(DealOneNavigationRoutes.shouldShowPrimaryBottomBar('/listings/abc-123'), isFalse);
      expect(DealOneNavigationRoutes.shouldShowPrimaryBottomBar('/favorites/listings/abc-123'), isFalse);
      expect(DealOneNavigationRoutes.shouldShowPrimaryBottomBar('/seller-center/my-listings/abc-123'), isFalse);
      expect(DealOneNavigationRoutes.shouldShowPrimaryBottomBar('/seller-center/my-listings/abc-123/edit'), isFalse);
      expect(DealOneNavigationRoutes.shouldShowPrimaryBottomBar('/listings/create'), isFalse);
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
