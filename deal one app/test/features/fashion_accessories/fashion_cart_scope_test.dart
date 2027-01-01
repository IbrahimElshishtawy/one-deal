import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/app/app_localization.dart';
import 'package:market_space/features/activity_hub/application/providers/cart_provider.dart';
import 'package:market_space/features/activity_hub/domain/entities/activity_hub_tab.dart';
import 'package:market_space/features/activity_hub/domain/entities/cart_item_entity.dart';
import 'package:market_space/features/activity_hub/domain/repositories/cart_repository.dart';
import 'package:market_space/features/fashion_accessories/presentation/pages/fashion_cart_page.dart';

class _FakeCartRepository implements CartRepository {
  final List<CartItemEntity> _items;

  _FakeCartRepository(this._items);

  @override
  Future<List<CartItemEntity>> getCartItems() async => _items;

  @override
  Future<List<CartItemEntity>> addItem(CartItemEntity item) async => _items;

  @override
  Future<List<CartItemEntity>> updateQuantity(
    String itemId,
    int quantity,
  ) async => _items;

  @override
  Future<List<CartItemEntity>> removeItem(String itemId) async => _items;

  @override
  Future<void> clearCart() async {}
}

void main() {
  testWidgets(
    'Fashion cart retains multiple Fashion sellers and excludes other sections',
    (tester) async {
      final now = DateTime(2026);
      final items = [
        CartItemEntity(
          id: 'fashion-item-1',
          listingId: 'fashion-listing-1',
          title: 'Fashion dress',
          sellerName: 'Fashion seller one',
          unitPrice: 500,
          quantity: 1,
          categorySlug: 'fashion',
          sector: MarketplaceSectorCategory.fashionAccessories,
          addedAt: now,
        ),
        CartItemEntity(
          id: 'fashion-item-2',
          listingId: 'fashion-listing-2',
          title: 'Fashion shoes',
          sellerName: 'Fashion seller two',
          unitPrice: 700,
          quantity: 1,
          categorySlug: 'fashion',
          sector: MarketplaceSectorCategory.fashionAccessories,
          addedAt: now,
        ),
        CartItemEntity(
          id: 'real-estate-item',
          listingId: 'real-estate-listing',
          title: 'Other section listing',
          sellerName: 'Real estate seller',
          unitPrice: 1000,
          quantity: 1,
          categorySlug: 'real-estate',
          sector: MarketplaceSectorCategory.realEstate,
          addedAt: now,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            cartRepositoryProvider.overrideWithValue(
              _FakeCartRepository(items),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalization.localizationsDelegates,
            supportedLocales: AppLocalization.supportedLocales,
            home: const FashionCartPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Fashion dress'), findsOneWidget);
      expect(find.text('Fashion shoes'), findsOneWidget);
      expect(find.textContaining('Fashion seller one'), findsOneWidget);
      expect(find.textContaining('Fashion seller two'), findsOneWidget);
      expect(find.text('Other section listing'), findsNothing);
      expect(find.textContaining('Real estate seller'), findsNothing);
    },
  );
}
