import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/appliances_decor/application/providers/commerce_categories_providers.dart';
import 'package:market_space/features/appliances_decor/data/repositories/commerce_categories_repository.dart';
import 'package:market_space/features/appliances_decor/domain/models/commerce_category_models.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/category_sort_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/home_category_section_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/product_card_widget.dart';
import 'package:market_space/features/appliances_decor/presentation/widgets/commerce/subcategory_grid_widget.dart';

class _FakeCommerceRepo implements CommerceCategoriesRepository {
  @override
  Future<List<CommerceCategoryNode>> getCategoryTree({
    String? countryCode,
    bool forceRefresh = false,
  }) async =>
      const [];

  @override
  Future<List<HomeShowcaseSection>> getHomeShowcaseSections({
    String? countryCode,
    bool forceRefresh = false,
  }) async =>
      const [];

  @override
  Future<CategoryProductsPageResponse> getCategoryProducts(
    String categoryIdOrSlug, {
    required CategoryProductsFilterState filter,
    int page = 1,
    int limit = 20,
  }) async {
    return CategoryProductsPageResponse(
      category: const CommerceCategoryNode(
        id: 'cat-elec',
        slug: 'electronics-appliances',
        nameAr: 'الأجهزة الكهربائية والمنزلية',
        nameEn: 'Electronics & Home Appliances',
        children: [
          CommerceCategoryNode(
            id: 'cat-fridge',
            slug: 'refrigerators-freezers',
            nameAr: 'ثلاجات وديب فريزر',
            nameEn: 'Refrigerators & Freezers',
            listingsCount: 12,
          ),
        ],
      ),
      filters: const [
        CommerceCategoryField(
          id: 'f-1',
          fieldKey: 'brand',
          labelAr: 'الماركة',
          labelEn: 'Brand',
          fieldType: 'select',
          options: ['Samsung', 'LG'],
        ),
      ],
      featured: const [],
      items: const [
        CommerceProductItem(
          id: 'p-1',
          title: 'ثلاجة سامسونج ديجيتال انفرتر 450 لتر',
          price: 28500,
          currency: 'EGP',
          condition: 'NEW',
          brand: 'Samsung',
          categoryId: 'cat-fridge',
          location: 'القاهرة الجديدة',
        ),
      ],
      pagination: const CategoryProductsPagination(
        total: 1,
        page: 1,
        limit: 20,
        totalPages: 1,
      ),
    );
  }
}

void main() {
  group('CategoryLandingController', () {
    test('loads category, dynamic filters, and products from backend repository',
        () async {
      final container = ProviderContainer(
        overrides: [
          commerceCategoriesRepositoryProvider
              .overrideWithValue(_FakeCommerceRepo()),
        ],
      );
      addTearDown(container.dispose);

      final sub = container.listen(
        categoryLandingControllerProvider('cat-elec'),
        (_, _) {},
      );
      addTearDown(sub.close);

      await container
          .read(categoryLandingControllerProvider('cat-elec').notifier)
          .loadInitial();

      final state = container.read(categoryLandingControllerProvider('cat-elec'));
      expect(state.status, CategoryLandingStatus.success);
      expect(state.category?.id, 'cat-elec');
      expect(state.filtersSchema.length, 1);
      expect(state.items.length, 1);
    });
  });

  group('Reusable Commerce Widgets & Responsive RTL/LTR', () {
    testWidgets(
        'HomeCategorySectionWidget renders RTL section, subcategories, and See More callback without overflow on 320px width',
        (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var seeMoreTapped = false;
      String? tappedSubId;
      String? tappedProductId;

      const section = HomeShowcaseSection(
        category: CommerceCategoryNode(
          id: 'cat-furniture',
          slug: 'furniture',
          nameAr: 'الأثاث والمفروشات',
          nameEn: 'Furniture',
          descriptionAr: 'غرف معيشة ونوم وكنب وسفرة',
        ),
        subcategories: [
          CommerceCategoryNode(
            id: 'sub-sofas',
            slug: 'sofas',
            nameAr: 'كنب وانتريهات',
            nameEn: 'Sofas',
          ),
        ],
        products: [
          CommerceProductItem(
            id: 'prod-sofa-1',
            title: 'انتريه مودرن 4 قطع خشب زان',
            price: 32000,
            condition: 'NEW',
            categoryId: 'sub-sofas',
            location: 'الشيخ زايد',
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(
                child: HomeCategorySectionWidget(
                  section: section,
                  isArabic: true,
                  onSeeMore: () => seeMoreTapped = true,
                  onSubcategoryTap: (sub) => tappedSubId = sub.id,
                  onProductTap: (p) => tappedProductId = p.id,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('الأثاث والمفروشات'), findsOneWidget);
      expect(find.text('عرض المزيد'), findsOneWidget);

      await tester.tap(find.text('عرض المزيد'));
      expect(seeMoreTapped, isTrue);

      await tester.tap(find.text('كنب وانتريهات'));
      expect(tappedSubId, 'sub-sofas');

      await tester.tap(find.text('انتريه مودرن 4 قطع خشب زان'));
      expect(tappedProductId, 'prod-sofa-1');
    });

    testWidgets('SubcategoryGridWidget & ProductCardWidget render cleanly in LTR',
        (tester) async {
      String selectedSort = 'newest';
      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.ltr,
            child: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    CategorySortWidget(
                      currentSort: selectedSort,
                      isArabic: false,
                      onSelectSort: (s) => selectedSort = s,
                    ),
                    SubcategoryGridWidget(
                      subcategories: const [
                        CommerceCategoryNode(
                          id: 'sub-decor-1',
                          slug: 'wall-art',
                          nameAr: 'لوحات جدارية',
                          nameEn: 'Wall Art',
                          listingsCount: 15,
                        ),
                      ],
                      isArabic: false,
                      onSubcategoryTap: (_) {},
                    ),
                    ProductCardWidget(
                      product: const CommerceProductItem(
                        id: 'p-decor',
                        title: 'Modern Gold Wall Mirror',
                        price: 2400,
                        condition: 'NEW',
                        categoryId: 'sub-decor-1',
                      ),
                      isArabic: false,
                      onTap: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Wall Art'), findsOneWidget);
      expect(find.text('Modern Gold Wall Mirror'), findsOneWidget);
      await tester.tap(find.text('Price: Low'));
      expect(selectedSort, 'price_asc');
    });
  });
}
