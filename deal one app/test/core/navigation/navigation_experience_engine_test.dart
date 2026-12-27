import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/experience/domain/navigation_experience_models.dart';
import 'package:market_space/core/navigation/experience/engine/navigation_experience_engine.dart';
import 'package:market_space/core/navigation/experience/engine/navigation_safe_defaults.dart';

void main() {
  final engine = NavigationExperienceEngine();
  final defaults = NavigationSafeDefaults.build();

  group('NavigationExperienceEngine', () {
    test('provides 5 valid bottom nav items for all 6 sections in buyer mode', () {
      final guest = AccountCapabilities.guest(isCartSupported: true);
      for (final section in MarketplaceSection.sixSections) {
        final slice = engine.resolveSectionBottomNav(
          config: defaults,
          section: section,
          requestedRole: AppUserRole.buyer,
          capabilities: guest,
        );
        expect(slice.items.length, 5, reason: 'Section ${section.slug} buyer bottom nav must have 5 items');
      }
    });

    test('forces buyer role when user lacks seller capability', () {
      final guest = AccountCapabilities.guest(isCartSupported: true);
      final slice = engine.resolveSectionBottomNav(
        config: defaults,
        section: MarketplaceSection.realEstate,
        requestedRole: AppUserRole.seller,
        capabilities: guest,
      );
      expect(slice.items.any((i) => i.id == 're_b_discover'), isTrue);
      expect(slice.items.any((i) => i.requiresSellerCapability), isFalse);
    });

    test('blocks invalid remote routes and falls back to safe defaults', () {
      final guest = AccountCapabilities.guest(isCartSupported: true);
      final brokenRemote = NavigationExperienceConfig(
        version: 9,
        etag: 'broken',
        globalDrawerItems: const [
          NavigationDestinationConfig(
            id: 'bad_1',
            labelAr: 'خطأ',
            labelEn: 'Bad',
            iconKey: 'home',
            route: '/non-existent-hack-route',
            order: 0,
          ),
        ],
        sectionDrawers: const {},
        sectionBottomNavs: const {},
      );

      final slice = engine.resolveGlobalDrawer(
        config: brokenRemote,
        capabilities: guest,
      );
      expect(slice.usedFallback, isTrue);
      expect(slice.items.isNotEmpty, isTrue);
      expect(
        slice.diagnostics.any((d) => d.code == 'INVALID_ROUTE_BLOCKED'),
        isTrue,
      );
    });

    test('evaluates section-scoped maintenance without blocking other sections', () {
      final now = DateTime.utc(2026, 12, 27, 12, 0);
      final config = NavigationExperienceConfig(
        version: 2,
        etag: 'maint',
        globalDrawerItems: defaults.globalDrawerItems,
        sectionDrawers: defaults.sectionDrawers,
        sectionBottomNavs: defaults.sectionBottomNavs,
        maintenanceRules: [
          MaintenanceRule(
            id: 'm1',
            scope: 'section',
            targetKey: 'cars',
            active: true,
            messageAr: 'قسم السيارات تحت الصيانة',
            messageEn: 'Cars section under maintenance',
            startsAt: now.subtract(const Duration(hours: 1)),
            endsAt: now.add(const Duration(hours: 1)),
            affectedRoles: const ['buyer'],
          ),
        ],
      );

      final carsRule = engine.resolveActiveMaintenance(
        config: config,
        section: MarketplaceSection.cars,
        role: AppUserRole.buyer,
        now: now,
      );
      final realEstateRule = engine.resolveActiveMaintenance(
        config: config,
        section: MarketplaceSection.realEstate,
        role: AppUserRole.buyer,
        now: now,
      );
      expect(carsRule, isNotNull);
      expect(carsRule!.id, 'm1');
      expect(realEstateRule, isNull);
    });
  });
}
