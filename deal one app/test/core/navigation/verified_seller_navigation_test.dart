import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/navigation/config/deal_one_navigation_routes.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/drawer/config/category_drawer_registry.dart';
import 'package:market_space/core/navigation/presentation/widgets/deal_one_bottom_navigation.dart';
import 'package:market_space/features/accounts/domain/entities/account_entity.dart';

void main() {
  const verifiedSellerAccount = UserAccountEntity(
    id: 'acc-1',
    displayName: 'عقارات',
    slug: 'seller-real-estate',
    accountType: 'individual',
    verificationStatus: 'approved',
    role: 'owner',
    isActive: true,
  );

  const verifiedSellerCapabilities = AccountCapabilities(
    isAuthenticated: true,
    activeAccount: verifiedSellerAccount,
    accounts: [verifiedSellerAccount],
  );

  const buyerCapabilities = AccountCapabilities(
    isAuthenticated: true,
    accounts: [],
  );

  group('Verified seller bottom navigation & drawer', () {
    test(
      'sellerPrimaryItems exposes Listings, Bookings, Home (centered), Chat, Profile',
      () {
        final ids = DealOneNavigationRoutes.sellerPrimaryItems
            .map((e) => e.id)
            .toList();
        final labelsAr = DealOneNavigationRoutes.sellerPrimaryItems
            .map((e) => e.labelAr)
            .toList();

        expect(ids, ['listings', 'bookings', 'home', 'chat', 'profile']);
        expect(labelsAr, [
          'الإعلانات',
          'الحجوزات',
          'الرئيسية',
          'الشات',
          'البروفايل',
        ]);
      },
    );

    testWidgets(
      'DealOneBottomNavigation renders all 5 seller items in curved layout without overflow on 360dp',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        int? tapped;
        await tester.pumpWidget(
          MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                bottomNavigationBar: DealOneBottomNavigation(
                  items: DealOneNavigationRoutes.sellerPrimaryItems,
                  activeIndex: 2,
                  onTabSelected: (i) => tapped = i,
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(find.text('الإعلانات'), findsOneWidget);
        expect(find.text('الحجوزات'), findsOneWidget);
        expect(find.text('الرئيسية'), findsOneWidget);
        expect(find.text('الشات'), findsOneWidget);
        expect(find.text('البروفايل'), findsOneWidget);
        expect(find.text('المفضلة'), findsNothing);
        expect(find.text('طلباتي'), findsNothing);

        // Verify RTL horizontal order with الرئيسية centered
        final listingsX = tester.getCenter(find.text('الإعلانات')).dx;
        final bookingsX = tester.getCenter(find.text('الحجوزات')).dx;
        final homeX = tester.getCenter(find.text('الرئيسية')).dx;
        final chatX = tester.getCenter(find.text('الشات')).dx;
        final profileX = tester.getCenter(find.text('البروفايل')).dx;
        expect(listingsX, greaterThan(bookingsX));
        expect(bookingsX, greaterThan(homeX));
        expect(homeX, greaterThan(chatX));
        expect(chatX, greaterThan(profileX));

        expect(
          find.byKey(const Key('deal_one_nav_center_circle_home')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('deal_one_nav_item_bookings')));
        expect(tapped, 1);
      },
    );

    test('Drawer includes Orders and Favorites for verified sellers and hides them for buyers', () {
      final sellerMainDrawer = CategoryDrawerRegistry.resolve(
        'deal_one',
        verifiedSellerCapabilities,
      );
      final sellerMainAllIds = [
        ...sellerMainDrawer.categoryActions.map((i) => i.id),
        ...sellerMainDrawer.accountManagementItems.map((i) => i.id),
      ];
      expect(sellerMainAllIds, contains('drawer_account_orders'));
      expect(
        sellerMainAllIds.where((id) => id.contains('favorites')).length,
        1,
      );

      // Even in a category where the seller is not activated (e.g. building-materials for individual),
      // both Orders and Favorites remain available in the Drawer via Account Management.
      final sellerOtherCategoryDrawer = CategoryDrawerRegistry.resolve(
        'building-materials',
        verifiedSellerCapabilities,
      );
      final otherAccountIds = sellerOtherCategoryDrawer.accountManagementItems
          .map((i) => i.id)
          .toList();
      expect(otherAccountIds, contains('drawer_account_orders'));
      expect(otherAccountIds, contains('drawer_account_favorites'));

      final buyerMainDrawer = CategoryDrawerRegistry.resolve(
        'deal_one',
        buyerCapabilities,
      );
      final buyerAccountIds = buyerMainDrawer.accountManagementItems
          .map((i) => i.id)
          .toList();
      expect(buyerAccountIds, isNot(contains('drawer_account_orders')));
      expect(buyerAccountIds, isNot(contains('drawer_account_favorites')));
    });
  });
}
