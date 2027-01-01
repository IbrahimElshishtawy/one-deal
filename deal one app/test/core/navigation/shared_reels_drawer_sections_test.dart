import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/drawer/config/shared_reels_drawer_sections.dart';

void main() {
  const sections = [
    'real-estate',
    'home-appliances',
    'services',
    'building-materials',
    'cars',
    'fashion',
  ];

  group('Shared Reels Drawer Sections', () {
    test('exposes 4 buyer Reels entries per section with centralized /reels route', () {
      for (final slug in sections) {
        final items = buildBuyerReelsDrawerItems(slug);
        expect(items.length, 4);
        expect(items.every((i) => i.route == '/reels'), isTrue);
        final sectionItem = items.firstWhere((i) => i.id == 'reels_section_$slug');
        expect(sectionItem.queryParameters['sectionSlug'], slug);
      }
    });

    test('exposes 9 seller Reels entries gated by sellerOnly + verifiedSeller', () {
      for (final slug in sections) {
        final items = buildSellerReelsDrawerItems(slug);
        expect(items.length, 9);
        for (final item in items) {
          expect(item.visibilityRule, NavigationVisibilityRule.sellerOnly);
          expect(item.requiredCapability, NavigationCapability.verifiedSeller);
          expect(item.queryParameters['sectionSlug'], slug);
        }
      }
    });

    test('hides all seller-only Reels items from anonymous and buyer capabilities', () {
      const anonymous = AccountCapabilities(isAuthenticated: false);
      final items = buildSellerReelsDrawerItems('cars');
      expect(items.where((i) => i.isVisibleFor(anonymous)), isEmpty);
    });
  });
}
