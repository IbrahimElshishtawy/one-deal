import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/features/accounts/domain/entities/account_entity.dart';
import 'package:market_space/features/appliances_decor/presentation/theme/commerce_design_tokens.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';

UserAccountEntity _sellerAccount() {
  return const UserAccountEntity(
    id: 'acc-appliances-seller-1',
    displayName: 'Modern Home Showroom',
    slug: 'modern-home-showroom',
    accountType: 'company',
    verificationStatus: 'approved',
    role: 'owner',
    isActive: true,
  );
}

void main() {
  group('Phase 1 — Appliances & Decor Buyer/Seller Navigation Separation', () {
    const slug = MapCategoryRegistry.homeAppliancesSlug;

    test('Buyer mode shows exact 5 buyer tabs with no seller management items', () {
      const buyerCaps = AccountCapabilities(isAuthenticated: true);
      final config = SectionNavigationRegistry.resolveConfig(slug, buyerCaps);

      expect(
        config.items.map((item) => item.id).toList(),
        ['home', 'categories', 'cart', 'orders', 'chat'],
      );
      expect(config.floatingAction, isNull);
      expect(
        config.items.any((item) => item.id == 'my_listings' || item.id == 'add_listing'),
        isFalse,
      );
    });

    test('Activated seller with forceBuyerMode=true sees pure Buyer mode', () {
      final sellerCaps = AccountCapabilities(
        isAuthenticated: true,
        activeAccount: _sellerAccount(),
      );
      final config = SectionNavigationRegistry.resolveConfig(
        slug,
        sellerCaps,
        forceBuyerMode: true,
      );

      expect(
        config.items.map((item) => item.id).toList(),
        ['home', 'categories', 'cart', 'orders', 'chat'],
      );
      expect(config.floatingAction, isNull);
    });

    test('Seller mode shows exact 5 seller tabs without Cart', () {
      final sellerCaps = AccountCapabilities(
        isAuthenticated: true,
        activeAccount: _sellerAccount(),
      );
      final config = SectionNavigationRegistry.resolveConfig(slug, sellerCaps);

      expect(
        config.items.map((item) => item.id).toList(),
        ['home', 'my_listings', 'add_listing', 'orders', 'chat'],
      );
      expect(config.items.any((item) => item.id == 'cart'), isFalse);
    });
  });

  group('Phase 1 — CommerceDesignTokens Breakpoints & Ratios', () {
    test('Responsive product & room grid columns scale cleanly across breakpoints', () {
      expect(CommerceDesignTokens.productGridColumnsForWidth(375), 2);
      expect(CommerceDesignTokens.productGridColumnsForWidth(768), 3);
      expect(CommerceDesignTokens.productGridColumnsForWidth(1200), 4);

      expect(CommerceDesignTokens.roomGridColumnsForWidth(390), 2);
      expect(CommerceDesignTokens.roomGridColumnsForWidth(800), 3);
      expect(CommerceDesignTokens.roomGridColumnsForWidth(1280), 4);
    });

    test('Image ratios are positive and consistent', () {
      expect(CommerceDesignTokens.productCardAspectRatio, greaterThan(0));
      expect(CommerceDesignTokens.roomCardAspectRatio, greaterThan(0));
      expect(CommerceDesignTokens.lookDesignAspectRatio, greaterThan(0));
      expect(CommerceDesignTokens.bundleCardAspectRatio, greaterThan(0));
    });
  });
}
