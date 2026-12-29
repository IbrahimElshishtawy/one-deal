import 'package:flutter_test/flutter_test.dart';

import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/accounts/domain/entities/account_entity.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';

void main() {
  group('Automotive Buyer Navigation — Production Ready', () {
    test('Buyer sees exact 5 tabs in required order with exact routes', () {
      const buyerCaps = AccountCapabilities(isAuthenticated: true);

      final config = SectionNavigationRegistry.resolveConfig(
        MapCategoryRegistry.carsSlug,
        buyerCaps,
      );

      expect(config.items.length, 5);
      expect(
        config.items.map((e) => e.id).toList(),
        equals([
          SectionNavigationRegistry.homeTabId,
          SectionNavigationRegistry.reelsTabId,
          SectionNavigationRegistry.maintenanceTabId,
          SectionNavigationRegistry.garageTabId,
          SectionNavigationRegistry.compareTabId,
        ]),
      );
      expect(
        config.items.map((e) => e.label).toList(),
        equals(['الرئيسية', 'Reels', 'الصيانة', 'جراجي', 'المقارنة']),
      );
      expect(
        config.items.map((e) => e.destination).toList(),
        equals([
          RouteNames.cars,
          RouteNames.carsReels,
          RouteNames.carsMaintenance,
          RouteNames.carsGarage,
          RouteNames.carsCompare,
        ]),
      );
      // No seller FAB in buyer mode
      expect(config.floatingAction, isNull);
    });

    test('Seller mode is strictly isolated from Buyer Navigation', () {
      const account = UserAccountEntity(
        id: 'acc-car-1',
        displayName: 'معرض سيارات معتمد',
        slug: 'verified-showroom',
        accountType: 'store',
        role: 'owner',
        verificationStatus: 'approved',
      );
      const sellerCaps = AccountCapabilities(
        isAuthenticated: true,
        activeAccount: account,
        accounts: [account],
        approvedSectionSlugs: {MapCategoryRegistry.carsSlug},
      );

      final sellerConfig = SectionNavigationRegistry.resolveConfig(
        MapCategoryRegistry.carsSlug,
        sellerCaps,
        forceBuyerMode: false,
      );

      // Seller does NOT get buyer-only garage/compare/reels tabs
      expect(
        sellerConfig.items.any(
          (i) => i.id == SectionNavigationRegistry.myListingsTabId,
        ),
        isTrue,
      );
      expect(
        sellerConfig.items.any(
          (i) => i.id == SectionNavigationRegistry.garageTabId,
        ),
        isFalse,
      );

      // Switching to Buyer mode via forceBuyerMode shows Buyer 5 tabs
      final switchedBuyerConfig = SectionNavigationRegistry.resolveConfig(
        MapCategoryRegistry.carsSlug,
        sellerCaps,
        forceBuyerMode: true,
      );
      expect(
        switchedBuyerConfig.items.map((e) => e.id).toList(),
        equals([
          SectionNavigationRegistry.homeTabId,
          SectionNavigationRegistry.reelsTabId,
          SectionNavigationRegistry.maintenanceTabId,
          SectionNavigationRegistry.garageTabId,
          SectionNavigationRegistry.compareTabId,
        ]),
      );
    });

    test('Other sections remain completely isolated from Automotive Buyer Nav', () {
      const buyerCaps = AccountCapabilities(isAuthenticated: true);
      for (final slug in const [
        MapCategoryRegistry.realEstateSlug,
        MapCategoryRegistry.buildingMaterialsSlug,
        MapCategoryRegistry.servicesSlug,
        MapCategoryRegistry.homeAppliancesSlug,
        MapCategoryRegistry.fashionSlug,
      ]) {
        final config = SectionNavigationRegistry.resolveConfig(slug, buyerCaps);
        expect(
          config.items.any((i) => i.id == SectionNavigationRegistry.garageTabId),
          isFalse,
          reason: 'Section $slug must not contain Automotive garage tab',
        );
      }
    });
  });
}
