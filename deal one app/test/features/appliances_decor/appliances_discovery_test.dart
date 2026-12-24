import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/features/appliances_decor/discovery/application/providers/appliances_discovery_providers.dart';
import 'package:market_space/features/appliances_decor/discovery/data/repositories/appliances_discovery_repository.dart';
import 'package:market_space/features/appliances_decor/discovery/domain/models/appliances_discovery_models.dart';
import 'package:market_space/features/appliances_decor/discovery/presentation/widgets/discovery_masonry_grid.dart';
import 'package:market_space/features/appliances_decor/discovery/presentation/widgets/editorial_collections_strip.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';

DiscoveryProductItem _makeProduct(
  String id, {
  String title = 'غسالة أتوماتيك 8 كيلو',
  double price = 14500,
  double? originalPrice,
  int discountPercent = 0,
  bool isSponsored = false,
  double? aspectRatio,
}) {
  return DiscoveryProductItem(
    listing: ListingItem(
      id: id,
      title: title,
      description: 'منتج ممتاز بضمان 5 سنوات',
      price: price,
      categoryId: 'cat-1',
      categoryNameAr: 'أجهزة كبيرة',
      categoryNameEn: 'Large Appliances',
      categorySlug: 'large-appliances',
      areaNameAr: 'التجمع',
      cityNameAr: 'القاهرة الجديدة',
      governorateNameAr: 'القاهرة',
      sellerName: 'معرض النور',
      isVerified: true,
    ),
    aspectRatio: aspectRatio,
    originalPrice: originalPrice,
    discountPercent: discountPercent,
    isSponsored: isSponsored,
  );
}

class _FakeDiscoveryRepository implements AppliancesDiscoveryRepository {
  int callCount = 0;
  bool shouldFail = false;

  @override
  Future<DiscoveryFeedPage> fetchDiscoveryFeed({
    String? subcategorySlug,
    String? query,
    String? condition,
    double? minPrice,
    double? maxPrice,
    bool hasDiscount = false,
    bool hasWarranty = false,
    int? governorateId,
    int? cityId,
    List<String> preferredCategories = const [],
    String? cursor,
    int limit = 20,
    CancelToken? cancelToken,
  }) async {
    callCount++;
    if (shouldFail) {
      throw Exception('Network error');
    }
    if (cursor == null) {
      return DiscoveryFeedPage(
        items: [
          _makeProduct('p1', title: 'ثلاجة سمارت', aspectRatio: 0.78),
          _makeProduct('p2', title: 'أباجورة مودرن', aspectRatio: 1.05),
        ],
        nextCursor: 'cursor-page-2',
        hasMore: true,
        totalCandidates: 3,
      );
    }
    // Intentionally include duplicate 'p2' to verify deduplication
    return DiscoveryFeedPage(
      items: [
        _makeProduct('p2', title: 'أباجورة مودرن', aspectRatio: 1.05),
        _makeProduct('p3', title: 'شاشة 55 بوصة', aspectRatio: 0.9),
      ],
      nextCursor: null,
      hasMore: false,
      totalCandidates: 3,
    );
  }

  @override
  Future<DailyHighlightsModel> fetchDailyHighlights({int limit = 6}) async {
    return DailyHighlightsModel(
      dateKey: '2026-12-23',
      dailyDiscoveries: [_makeProduct('d1', title: 'اكتشاف يومي')],
      trendingProducts: [_makeProduct('t1', title: 'الأكثر تفاعلاً')],
      newArrivals: [_makeProduct('n1', title: 'وصل حديثاً')],
    );
  }

  @override
  Future<List<EditorialCollectionModel>> fetchEditorialCollections({
    int limit = 10,
  }) async {
    return const [
      EditorialCollectionModel(
        id: 'c1',
        slug: 'living-room',
        titleAr: 'أفكار لغرفة المعيشة',
        titleEn: 'Living Room Ideas',
        descriptionAr: 'تجهيزات عصرية لغرفة المعيشة',
        productsCount: 12,
      ),
    ];
  }

  @override
  Future<CollectionDetailsPage> fetchCollectionDetails(
    String slug, {
    String? cursor,
    int limit = 20,
  }) async {
    return CollectionDetailsPage(
      collection: const EditorialCollectionModel(
        id: 'c1',
        slug: 'living-room',
        titleAr: 'أفكار لغرفة المعيشة',
        titleEn: 'Living Room Ideas',
      ),
      items: [_makeProduct('p1')],
      hasMore: false,
    );
  }

  @override
  Future<List<DiscoveryProductItem>> fetchSimilarProducts(
    String productId, {
    int limit = 12,
  }) async {
    return [_makeProduct('p9', title: 'منتج مشابه')];
  }
}

void main() {
  testWidgets('DiscoveryMasonryGrid renders RTL cards, sponsored badge, and tap callback',
      (tester) async {
    DiscoveryProductItem? tapped;
    final items = [
      _makeProduct(
        'p1',
        title: 'ثلاجة انفرتر 450 لتر',
        price: 18000,
        originalPrice: 20000,
        discountPercent: 10,
        aspectRatio: 0.78,
      ),
      _makeProduct(
        'p2',
        title: 'وحدة إضاءة ديكور',
        price: 1200,
        isSponsored: true,
        aspectRatio: 1.1,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(
                child: DiscoveryMasonryGrid(
                  items: items,
                  onItemTap: (item) => tapped = item,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('discovery_masonry_grid')), findsOneWidget);
    expect(find.text('ثلاجة انفرتر 450 لتر'), findsOneWidget);
    expect(find.text('وحدة إضاءة ديكور'), findsOneWidget);
    expect(find.text('-10%'), findsOneWidget);
    expect(find.byKey(const Key('discovery_sponsored_badge_p2')), findsOneWidget);

    await tester.tap(find.byKey(const Key('discovery_masonry_card_p1')));
    await tester.pump();
    expect(tapped?.id, 'p1');
  });

  testWidgets('EditorialCollectionsStrip renders collections and handles tap',
      (tester) async {
    EditorialCollectionModel? tapped;
    const collections = [
      EditorialCollectionModel(
        id: 'c1',
        slug: 'small-spaces',
        titleAr: 'ديكور المساحات الصغيرة',
        titleEn: 'Small Spaces Decor',
        descriptionAr: 'حلول ذكية للمساحات المحدودة',
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: EditorialCollectionsStrip(
              collections: collections,
              onCollectionTap: (c) => tapped = c,
            ),
          ),
        ),
      ),
    );

    expect(find.text('تجميعات مختارة لك'), findsOneWidget);
    expect(find.text('ديكور المساحات الصغيرة'), findsOneWidget);
    await tester.tap(
      find.byKey(const Key('editorial_collection_card_small-spaces')),
    );
    await tester.pump();
    expect(tapped?.slug, 'small-spaces');
  });

  test('AppliancesDiscoveryController paginates without duplicates and handles errors',
      () async {
    final repo = _FakeDiscoveryRepository();
    final controller = AppliancesDiscoveryController(repository: repo);

    // Wait for initial load
    await Future<void>.delayed(Duration.zero);
    expect(controller.state.items.map((e) => e.id).toList(), ['p1', 'p2']);
    expect(controller.state.hasMore, isTrue);

    // Load page 2 (contains duplicate 'p2' which must be deduplicated)
    await controller.loadMore();
    expect(controller.state.items.map((e) => e.id).toList(), ['p1', 'p2', 'p3']);
    expect(controller.state.hasMore, isFalse);

    // Category filter resets and reloads
    await controller.applyFilter(
      const AppliancesDiscoveryFilter(subcategorySlug: 'furniture'),
    );
    expect(controller.state.filter.subcategorySlug, 'furniture');
    expect(controller.state.items.length, 2);

    // Error handling
    repo.shouldFail = true;
    await controller.loadInitial(forceRefresh: true);
    expect(controller.state.error, isNotNull);

    controller.dispose();
  });
}
