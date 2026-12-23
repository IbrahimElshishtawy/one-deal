import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/seller_center/application/providers/my_ads_providers.dart';
import 'package:market_space/features/seller_center/application/providers/seller_center_providers.dart';
import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';
import 'package:market_space/features/seller_center/domain/repositories/seller_center_repository.dart';

class _FakeSellerCenterRepo implements SellerCenterRepository {
  final List<String?> requestedDepartments = [];

  static SellerListingItemEntity _makeItem({
    required String id,
    required String title,
    required String departmentSlug,
    required String departmentNameAr,
    required String departmentNameEn,
    required String productDomain,
    int? availableQuantity,
  }) {
    return SellerListingItemEntity(
      id: id,
      title: title,
      price: 1000,
      currency: 'EGP',
      listingKind: 'sale',
      moderationStatus: 'approved',
      publicationStatus: 'published',
      availabilityStatus: 'available',
      availableQuantity: availableQuantity,
      categorySlug: departmentSlug,
      categoryNameAr: departmentNameAr,
      categoryNameEn: departmentNameEn,
      departmentSlug: departmentSlug,
      departmentNameAr: departmentNameAr,
      departmentNameEn: departmentNameEn,
      productDomain: productDomain,
      viewsCount: 5,
      favoritesCount: 1,
      contactRevealsCount: 0,
      inquiriesCount: 0,
    );
  }

  @override
  Future<({List<SellerListingItemEntity> items, int total, int totalPages})>
  getSellerListings({
    String? status,
    String? availability,
    String? search,
    String? categoryId,
    String? subcategoryId,
    String? categorySlug,
    double? minPrice,
    double? maxPrice,
    String? createdFrom,
    String? createdTo,
    String? expiresBefore,
    String? sort,
    int page = 1,
    int limit = 20,
  }) async {
    requestedDepartments.add(categorySlug);
    final reItem = _makeItem(
      id: 're-1',
      title: 'Luxury Villa',
      departmentSlug: 'real-estate',
      departmentNameAr: 'العقارات',
      departmentNameEn: 'Real Estate',
      productDomain: 'real_estate',
    );
    final haItem = _makeItem(
      id: 'ha-1',
      title: 'Smart Fridge',
      departmentSlug: 'home-appliances',
      departmentNameAr: 'الأجهزة والديكور',
      departmentNameEn: 'Appliances & Decor',
      productDomain: 'commerce',
      availableQuantity: 7,
    );

    final items = switch (categorySlug) {
      'real-estate' => [reItem],
      'home-appliances' => [haItem],
      _ => [reItem, haItem],
    };
    return (items: items, total: items.length, totalPages: 1);
  }

  @override
  Future<MyAdsStatusCounts> getSellerListingsStats({
    String? categorySlug,
  }) async {
    return const MyAdsStatusCounts(all: 1, published: 1);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Seller Department Isolation', () {
    test(
      'SellerListingItemEntity resolves department and domain accurately',
      () {
        final appliance = SellerListingItemEntity.fromJson({
          'id': 'a-1',
          'title': 'Air Conditioner',
          'price': 25000,
          'currency': 'EGP',
          'listingKind': 'sale',
          'moderationStatus': 'approved',
          'publicationStatus': 'published',
          'availabilityStatus': 'available',
          'availableQuantity': 3,
          'categorySlug': 'air-conditioners',
          'categoryNameAr': 'تكييفات',
          'categoryNameEn': 'Air Conditioners',
          'departmentSlug': 'home-appliances',
          'departmentNameAr': 'الأجهزة والديكور',
          'departmentNameEn': 'Appliances & Decor',
          'productDomain': 'commerce',
        });

        expect(appliance.isAppliancesDecor, isTrue);
        expect(appliance.isRealEstate, isFalse);
        expect(appliance.resolvedDepartmentSlug, 'home-appliances');
        expect(
          appliance.resolvedDepartmentLabel(isArabic: true),
          'الأجهزة والديكور',
        );
      },
    );

    test(
      'myAdsDepartmentControllerProvider isolates Real Estate, Appliances, and Account-Wide caches',
      () async {
        final fakeRepo = _FakeSellerCenterRepo();
        final container = ProviderContainer(
          overrides: [
            sellerCenterRepositoryProvider.overrideWithValue(fakeRepo),
          ],
        );
        addTearDown(container.dispose);

        final reSub = container.listen(
          myAdsDepartmentControllerProvider('real-estate'),
          (_, _) {},
        );
        final haSub = container.listen(
          myAdsDepartmentControllerProvider('home-appliances'),
          (_, _) {},
        );
        final allSub = container.listen(
          myAdsDepartmentControllerProvider(null),
          (_, _) {},
        );
        addTearDown(() {
          reSub.close();
          haSub.close();
          allSub.close();
        });

        await Future<void>.delayed(const Duration(milliseconds: 50));

        final reItems = container
            .read(myAdsDepartmentControllerProvider('real-estate'))
            .items;
        final haItems = container
            .read(myAdsDepartmentControllerProvider('home-appliances'))
            .items;
        final allItems = container
            .read(myAdsDepartmentControllerProvider(null))
            .items;

        expect(reItems.map((e) => e.id).toList(), ['re-1']);
        expect(haItems.map((e) => e.id).toList(), ['ha-1']);
        expect(allItems.map((e) => e.id).toList(), ['re-1', 'ha-1']);
        expect(
          fakeRepo.requestedDepartments,
          containsAll(['real-estate', 'home-appliances', null]),
        );
      },
    );
  });
}
