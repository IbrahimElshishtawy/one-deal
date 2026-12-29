import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/navigation/context/context_navigation_models.dart';
import 'package:market_space/core/navigation/context/context_navigation_resolver.dart';

void main() {
  group('ContextNavigationResolver — Context-Aware Navigation', () {
    test('hides bottom navigation on focused task pages (Details, Checkout, Chat, Transaction, Settings)', () {
      const focusedRoutes = [
        '/listings/123',
        '/universal-listings/123',
        '/real-estate/detail',
        '/checkout',
        '/conversations/conv-1',
        '/transactions/tx-99',
        '/settings',
      ];

      for (final route in focusedRoutes) {
        final pageType = ContextNavigationResolver.classifyPageType(route);
        final resolved = ContextNavigationResolver.resolve(
          NavigationContext(
            location: route,
            pageType: pageType,
            sectionSlug: ContextNavigationResolver.detectSectionSlug(route),
            role: NavigationUserRole.customer,
            isAuthenticated: true,
          ),
        );
        expect(resolved.showBottomNav, isFalse, reason: 'Failed for $route');
        expect(resolved.items, isEmpty);
      }
    });

    test('resolves independent section-specific navigation for all 6 sections without mixing', () {
      final expectedBySection = <String, List<String>>{
        'home-appliances': ['منتجات', 'متاجر', 'عروض', 'مقارنة'],
        'real-estate': ['عقارات', 'بحث', 'خريطة', 'طلبات'],
        'services': ['خدمات', 'مقدمو خدمات', 'حجوزات'],
        'cars': ['سيارات', 'بحث', 'مقارنة'],
        'fashion': ['منتجات', 'متاجر', 'مجموعات'],
        'building-materials': ['مواد', 'موردون', 'طلبات أسعار'],
      };

      for (final entry in expectedBySection.entries) {
        final resolved = ContextNavigationResolver.resolve(
          NavigationContext(
            location: '/${entry.key}',
            pageType: NavigationPageType.categoryListing,
            sectionSlug: entry.key,
            role: NavigationUserRole.customer,
            isAuthenticated: true,
          ),
        );
        expect(resolved.showBottomNav, isTrue);
        expect(
          resolved.items.map((e) => e.labelAr).toList(),
          entry.value,
          reason: 'Section ${entry.key} mismatch',
        );
      }
    });

    test('Guest role never sees account-only navigation items', () {
      final rootGuest = ContextNavigationResolver.resolve(
        const NavigationContext(
          location: '/',
          pageType: NavigationPageType.homepage,
          role: NavigationUserRole.guest,
          isAuthenticated: false,
        ),
      );
      expect(
        rootGuest.items.map((e) => e.labelAr).toList(),
        ['الرئيسية', 'بحث', 'تسجيل الدخول'],
      );

      final servicesGuest = ContextNavigationResolver.resolve(
        const NavigationContext(
          location: '/services',
          pageType: NavigationPageType.categoryListing,
          sectionSlug: 'services',
          role: NavigationUserRole.guest,
          isAuthenticated: false,
        ),
      );
      // 'حجوزات' requires auth, so guest only sees 'خدمات' & 'مقدمو خدمات'
      expect(
        servicesGuest.items.map((e) => e.labelAr).toList(),
        ['خدمات', 'مقدمو خدمات'],
      );
    });

    test('Seller Dashboard shows seller-specific management tabs', () {
      final seller = ContextNavigationResolver.resolve(
        const NavigationContext(
          location: '/seller-center',
          pageType: NavigationPageType.sellerDashboard,
          role: NavigationUserRole.seller,
          isAuthenticated: true,
        ),
      );
      expect(seller.showBottomNav, isTrue);
      expect(
        seller.items.map((e) => e.labelAr).toList(),
        ['لوحة البائع', 'إعلاناتي', 'الطلبات', 'المبيعات'],
      );
    });
  });
}
