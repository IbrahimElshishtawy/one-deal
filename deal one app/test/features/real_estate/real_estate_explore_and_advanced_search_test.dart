import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/cache/hybrid_cache_manager.dart';
import 'package:market_space/core/marketplace/section_home_repository.dart';
import 'package:market_space/core/navigation/providers/bottom_nav_visibility_provider.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/network_info.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/storage/preferences_service.dart';
import 'package:market_space/features/favorites/data/repositories/favorites_repository_impl.dart';
import 'package:market_space/features/favorites/presentation/providers/favorites_providers.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';
import 'package:market_space/features/locations/domain/entities/location_entity.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/real_estate/data/repositories/reels_repository.dart';
import 'package:market_space/features/real_estate/domain/entities/reel_item_entity.dart';
import 'package:market_space/features/real_estate/domain/models/real_estate_explore_models.dart';
import 'package:market_space/features/real_estate/presentation/pages/real_estate_explore_page.dart';
import 'package:market_space/features/real_estate/presentation/pages/real_estate_home_page.dart';
import 'package:market_space/features/real_estate/presentation/pages/real_estate_reels_page.dart';
import 'package:market_space/features/real_estate/presentation/providers/reels_providers.dart';
import 'package:market_space/features/real_estate/presentation/widgets/real_estate_header.dart';

class _InMemoryPrefs implements PreferencesService {
  final Map<String, Object> store = {};

  @override
  Future<void> clear() async => store.clear();
  @override
  Future<bool?> getBool(String key) async => store[key] as bool?;
  @override
  Future<double?> getDouble(String key) async => store[key] as double?;
  @override
  Future<int?> getInt(String key) async => store[key] as int?;
  @override
  Future<String?> getString(String key) async => store[key] as String?;
  @override
  Future<void> remove(String key) async => store.remove(key);
  @override
  Future<void> setBool(String key, bool value) async => store[key] = value;
  @override
  Future<void> setDouble(String key, double value) async => store[key] = value;
  @override
  Future<void> setInt(String key, int value) async => store[key] = value;
  @override
  Future<void> setString(String key, String value) async => store[key] = value;
}

class _FakeNetworkInfo implements NetworkInfo {
  @override
  Future<bool> get isConnected async => true;
  @override
  Stream<bool> get onConnectivityChanged => Stream.value(true);
}

class _FakeReelsRepository implements ReelsRepository {
  final List<ReelItemEntity> items;
  int fetchCalls = 0;
  String? lastCategorySlug;

  _FakeReelsRepository(this.items);

  @override
  Future<ReelsFeedPageResult> getVideoFeed({
    String? cursor,
    int limit = 10,
    String? categorySlug,
  }) async {
    fetchCalls++;
    lastCategorySlug = categorySlug;
    return ReelsFeedPageResult(items: items);
  }
}

class _ExploreApiClient implements ApiClient {
  int listingsCalls = 0;
  Map<String, dynamic>? lastListingsQuery;

  List<Map<String, dynamic>> _listings() => [
    {
      'id': 'p-discount',
      'title': 'شقة لقطة في التجمع الخامس',
      'description': 'وصف',
      'price': 2000000.0,
      'currency': 'EGP',
      'listingKind': 'sale',
      'categoryId': 'c1',
      'category': {
        'id': 'c1',
        'slug': 'apartments-for-sale',
        'nameAr': 'شقق للبيع',
        'nameEn': 'Apartments for Sale',
      },
      'governorateName': 'القاهرة',
      'cityName': 'القاهرة الجديدة',
      'areaName': 'التجمع الخامس',
      'attributes': {
        'rooms': 3,
        'baths': 2,
        'area_sqm': 100,
        'original_price': 2500000,
        'project_name': 'كمبوند النخيل',
        'down_payment': '10%',
        'installment_years': '8 سنوات',
        'delivery_year': '2027',
        'project_status': 'تحت الإنشاء',
        'payment_method': 'كاش',
        'ready_to_move': true,
      },
      'sellerName': 'شركة النخيل للتطوير',
      'sellerType': 'company',
      'isVerified': true,
      'accountId': 'dev-verified',
      'createdAt': DateTime(2026, 12, 18).toIso8601String(),
    },
    {
      'id': 'p-ref-high',
      'title': 'شقة فاخرة في التجمع الخامس',
      'description': 'وصف',
      'price': 3600000.0,
      'currency': 'EGP',
      'listingKind': 'sale',
      'categoryId': 'c1',
      'category': {
        'id': 'c1',
        'slug': 'apartments-for-sale',
        'nameAr': 'شقق للبيع',
        'nameEn': 'Apartments for Sale',
      },
      'governorateName': 'القاهرة',
      'cityName': 'القاهرة الجديدة',
      'areaName': 'التجمع الخامس',
      'attributes': {
        'rooms': 3,
        'baths': 2,
        'area_sqm': 120,
      },
      'sellerName': 'مالك مباشر',
      'sellerType': 'individual',
      'isVerified': false,
      'accountId': 'ind-1',
      'createdAt': DateTime(2026, 12, 17).toIso8601String(),
    },
  ];

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    if (path == '/home/sections/real-estate') {
      return Response<T>(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'schemaVersion': '1.0',
            'priceFreshnessTtlSeconds': 60,
            'section': {
              'id': 'sec-re',
              'slug': 'real-estate',
              'canonicalSlug': 'real-estate',
              'nameAr': 'عقارات وأراضي',
              'nameEn': 'Real Estate',
              'listingsCount': 2,
              'subcategories': const [],
            },
            'promotions': const [],
            'livePreviews': const [],
            'featured': const [],
            'latest': _listings(),
            'recommended': const [],
            'providers': [
              {
                'id': 'dev-verified',
                'displayName': 'شركة النخيل للتطوير',
                'slug': 'palm-dev',
                'accountType': 'company',
                'isVerified': true,
                'specialtyAr': 'تطوير عقاري',
                'specialtyEn': 'Developer',
                'listingsCount': 5,
              },
              {
                'id': 'dev-unverified',
                'displayName': 'مكتب غير موثق',
                'slug': 'unverified',
                'accountType': 'company',
                'isVerified': false,
                'specialtyAr': 'وسيط',
                'specialtyEn': 'Broker',
                'listingsCount': 1,
              },
            ],
            'filterConfig': {
              'sectionSlug': 'real-estate',
              'supportsPriceRange': true,
              'supportsLocation': true,
              'supportsCondition': false,
              'supportsListingKind': true,
              'listingKindOptions': [
                {'value': 'sale', 'labelAr': 'للبيع', 'labelEn': 'For Sale'},
                {'value': 'rent', 'labelAr': 'للإيجار', 'labelEn': 'For Rent'},
              ],
              'sortOptions': [
                {'value': 'newest', 'labelAr': 'الأحدث', 'labelEn': 'Newest'},
              ],
              'fields': [
                {
                  'key': 'rooms',
                  'labelAr': 'عدد الغرف',
                  'labelEn': 'Rooms',
                  'type': 'number',
                },
                {
                  'key': 'baths',
                  'labelAr': 'عدد الحمامات',
                  'labelEn': 'Baths',
                  'type': 'number',
                },
                {
                  'key': 'finishing',
                  'labelAr': 'التشطيب',
                  'labelEn': 'Finishing',
                  'type': 'select',
                  'options': ['نصف تشطيب', 'سوبر لوكس'],
                },
              ],
            },
          },
        } as T,
      );
    }

    if (path == '/listings') {
      listingsCalls++;
      lastListingsQuery = queryParameters == null
          ? null
          : Map<String, dynamic>.from(queryParameters);
      final all = _listings();
      final sub = queryParameters?['categorySlug']?.toString();
      final filtered = sub == 'lands-for-sale' ? <Map<String, dynamic>>[] : all;
      return Response<T>(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
        data: {
          'success': true,
          'data': filtered,
          'meta': {'hasMore': false, 'nextCursor': null},
        } as T,
      );
    }

    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: {'success': true, 'data': []} as T,
    );
  }

  @override
  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async => Response<T>(
    requestOptions: RequestOptions(path: path),
    statusCode: 200,
    data: {'success': true, 'data': {'prices': []}} as T,
  );

  @override
  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async => Response<T>(
    requestOptions: RequestOptions(path: path),
    statusCode: 200,
    data: {'success': true} as T,
  );

  @override
  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async => Response<T>(
    requestOptions: RequestOptions(path: path),
    statusCode: 200,
    data: {'success': true} as T,
  );

  @override
  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async => Response<T>(
    requestOptions: RequestOptions(path: path),
    statusCode: 200,
    data: {'success': true} as T,
  );
}

ListingItem _makeListing({
  required String id,
  required double price,
  String listingKind = 'sale',
  String slug = 'apartments-for-sale',
  String area = 'التجمع الخامس',
  String city = 'القاهرة الجديدة',
  String sellerType = 'company',
  Map<String, dynamic> attrs = const {},
}) {
  return ListingItem(
    id: id,
    title: 'عقار $id',
    description: 'وصف',
    price: price,
    listingKind: listingKind,
    categoryId: 'c1',
    categoryNameAr: 'شقق للبيع',
    categoryNameEn: 'Apartments for Sale',
    categorySlug: slug,
    areaNameAr: area,
    cityNameAr: city,
    governorateNameAr: 'القاهرة',
    sellerName: 'بائع',
    sellerType: sellerType,
    attributes: attrs,
  );
}

void main() {
  group('Domain integrity: Area Price Guide & Hot Deals', () {
    test('computeAreaPriceGuide ignores rent, missing area, and non-positive prices', () {
      final listings = [
        _makeListing(id: 'a1', price: 2000000, attrs: {'area_sqm': 100}), // 20,000/m²
        _makeListing(id: 'a2', price: 3000000, attrs: {'area_sqm': 100}), // 30,000/m²
        _makeListing(
          id: 'rent1',
          price: 10000,
          listingKind: 'rent',
          slug: 'apartments-for-rent',
          attrs: {'area_sqm': 100},
        ),
        _makeListing(id: 'no-area', price: 2000000, attrs: const {}),
        _makeListing(id: 'zero-price', price: 0, attrs: {'area_sqm': 100}),
      ];

      final guide = computeAreaPriceGuide(listings, isArabic: true);
      expect(guide, hasLength(1));
      expect(guide.first.sampleCount, 2);
      expect(guide.first.avgPricePerSqm, 25000);
      expect(guide.first.trendPercent, isNull);
    });

    test('computeHotDeals never fabricates discounts or below-market labels', () {
      final fakeDiscount = _makeListing(
        id: 'fake-disc',
        price: 2000000,
        attrs: {'original_price': 1800000, 'area_sqm': 100},
      );
      final singleArea = _makeListing(
        id: 'single-area',
        price: 1500000,
        area: 'منطقة وحيدة',
        attrs: {'area_sqm': 100},
      );
      final validDiscount = _makeListing(
        id: 'valid-disc',
        price: 2000000,
        attrs: {'original_price': 2500000, 'area_sqm': 100, 'ready_to_move': true},
      );
      final refHigh = _makeListing(
        id: 'ref-high',
        price: 3600000,
        attrs: {'area_sqm': 100},
      );

      final all = [fakeDiscount, singleArea, validDiscount, refHigh];
      final guide = computeAreaPriceGuide(all, isArabic: true);
      final deals = computeHotDeals(all, guide);

      expect(deals.any((d) => d.listing.id == 'fake-disc' && d.hasValidDiscount), isFalse);
      expect(deals.any((d) => d.listing.id == 'single-area' && d.isBelowMarket), isFalse);

      final foundValid = deals.firstWhere((d) => d.listing.id == 'valid-disc');
      expect(foundValid.hasValidDiscount, isTrue);
      expect(foundValid.discountPercent, 20);
      expect(foundValid.isBelowMarket, isTrue);
      expect(foundValid.isImmediateDelivery, isTrue);

      final filters = availableHotDealFilters(deals);
      expect(filters, contains(HotDealFilter.all));
      expect(filters, contains(HotDealFilter.belowMarket));
      expect(filters, contains(HotDealFilter.immediateDelivery));
      expect(filters, isNot(contains(HotDealFilter.cashOnly)));
    });
  });

  group('BottomNavVisibilityController scoped locks', () {
    test('remains hidden until every active scope is released', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(isBottomNavVisibleProvider), isTrue);

      final ctrl = container.read(bottomNavVisibilityControllerProvider.notifier);
      ctrl.hideForScope('scope_a');
      expect(container.read(isBottomNavVisibleProvider), isFalse);

      ctrl.hideForScope('scope_b');
      ctrl.showForScope('scope_a');
      expect(container.read(isBottomNavVisibleProvider), isFalse);

      ctrl.showForScope('scope_b');
      expect(container.read(isBottomNavVisibleProvider), isTrue);
    });
  });

  group('Search badge counter', () {
    testWidgets('hides badge when 0 and shows count when > 0', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: RealEstateSearchRow(
                hintText: 'بحث',
                activeFilterCount: 0,
                onSearchTap: () {},
                onFilterTap: () {},
              ),
            ),
          ),
        ),
      );
      expect(find.byKey(const Key('real_estate_filter_badge')), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: RealEstateSearchRow(
                hintText: 'بحث',
                activeFilterCount: 3,
                onSearchTap: () {},
                onFilterTap: () {},
              ),
            ),
          ),
        ),
      );
      expect(find.byKey(const Key('real_estate_filter_badge')), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });
  });

  group('Explore Page, Reels, Projects, Hot Deals & Nav Stability', () {
    List<ReelItemEntity> sampleReels() => const [
      ReelItemEntity(
        listingId: 'r-1',
        title: 'بنتهاوس بانوراما التجمع',
        price: 5200000,
        cityName: 'القاهرة الجديدة',
        governorateName: 'القاهرة',
        areaName: 'التجمع الخامس',
        listingKind: 'sale',
        sellerName: 'شركة النخيل للتطوير',
        favoritesCount: 18,
        attributes: {'area_sqm': 240, 'rooms': 4, 'baths': 3, 'finishing': 'سوبر لوكس'},
      ),
      ReelItemEntity(
        listingId: 'r-2',
        title: 'فيلا مستقلة للإيجار',
        price: 45000,
        cityName: 'الشيخ زايد',
        governorateName: 'الجيزة',
        listingKind: 'rent',
        sellerName: 'زايد العقارية',
        attributes: {'area_sqm': 350, 'rooms': 5, 'baths': 4},
      ),
    ];

    Widget buildExploreApp({
      required _ExploreApiClient api,
      required _InMemoryPrefs prefs,
      required _FakeReelsRepository reelsRepo,
      required ProviderContainer container,
      RealEstateExploreTab initialTab = RealEstateExploreTab.reels,
    }) {
      final router = GoRouter(
        initialLocation: RouteNames.realEstateExploreFor(tab: initialTab.name),
        routes: [
          GoRoute(
            path: RouteNames.realEstateExplore,
            builder: (context, state) => RealEstateExplorePage(
              initialTab: RealEstateExploreTab.fromQuery(
                state.uri.queryParameters['tab'],
              ),
              initialReels: reelsRepo.items,
            ),
          ),
          GoRoute(
            path: RouteNames.realEstate,
            builder: (_, _) => const RealEstateHomePage(),
          ),
          GoRoute(
            path: RouteNames.realEstateReels,
            builder: (_, _) => RealEstateReelsPage(initialItems: reelsRepo.items),
          ),
          GoRoute(
            path: '/listings/:id',
            builder: (_, state) => Scaffold(
              body: Text('DETAILS:${state.pathParameters['id']}'),
            ),
          ),
        ],
      );

      return UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: ThemeData.dark(useMaterial3: true),
          routerConfig: router,
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      );
    }

    ProviderContainer makeContainer(
      _ExploreApiClient api,
      _InMemoryPrefs prefs,
      _FakeReelsRepository reelsRepo,
    ) {
      final cache = HybridCacheManager(preferencesService: prefs);
      return ProviderContainer(
        overrides: [
          preferencesServiceProvider.overrideWithValue(prefs),
          hybridCacheManagerProvider.overrideWithValue(cache),
          networkInfoProvider.overrideWithValue(_FakeNetworkInfo()),
          apiClientProvider.overrideWithValue(api),
          sectionHomeRepositoryProvider.overrideWithValue(
            SectionHomeRepository(apiClient: api, cache: cache),
          ),
          favoritesRepositoryProvider.overrideWithValue(
            FavoritesRepositoryImpl(apiClient: api),
          ),
          favoriteIdsProvider.overrideWith((ref) => const <String>{}),
          reelsRepositoryProvider.overrideWithValue(reelsRepo),
          governoratesProvider.overrideWith((ref) async => const []),
        ],
      );
    }

    testWidgets(
      'hides bottom nav on Reels tab, shows on Projects & Deals, restores on exit, and preserves state',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final api = _ExploreApiClient();
        final prefs = _InMemoryPrefs();
        final reelsRepo = _FakeReelsRepository(sampleReels());
        final container = makeContainer(api, prefs, reelsRepo);
        addTearDown(container.dispose);

        await tester.pumpWidget(
          buildExploreApp(
            api: api,
            prefs: prefs,
            reelsRepo: reelsRepo,
            container: container,
          ),
        );
        await tester.pumpAndSettle();

        // Tab A (Reels): nav hidden
        expect(container.read(isBottomNavVisibleProvider), isFalse);
        expect(find.text('بنتهاوس بانوراما التجمع'), findsOneWidget);
        expect(find.text('240 م²'), findsOneWidget);
        expect(find.byKey(const Key('reel_action_quick_details')), findsOneWidget);
        expect(find.byKey(const Key('reel_action_book_inspection')), findsOneWidget);
        expect(find.byKey(const Key('reel_action_chat')), findsOneWidget);
        expect(find.byKey(const Key('reel_action_favorite')), findsOneWidget);
        expect(find.byKey(const Key('reel_action_share')), findsOneWidget);

        // Open Quick Property Details sheet without losing reel position
        await tester.tap(find.byKey(const Key('reel_action_quick_details')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('reel_quick_details_sheet')), findsOneWidget);
        expect(find.byKey(const Key('quick_sheet_full_details_btn')), findsOneWidget);
        await tester.tapAt(const Offset(20, 40));
        await tester.pumpAndSettle();
        expect(find.text('بنتهاوس بانوراما التجمع'), findsOneWidget);

        // Swipe vertically to reel 2
        await tester.drag(
          find.byKey(const Key('real_estate_reels_pageview')),
          const Offset(0, -600),
        );
        await tester.pumpAndSettle();
        expect(find.text('فيلا مستقلة للإيجار'), findsOneWidget);

        // Switch to Tab B (Projects & Developers): nav visible, only verified dev shown
        await tester.tap(find.byKey(const Key('explore_tab_projects')));
        await tester.pumpAndSettle();
        expect(container.read(isBottomNavVisibleProvider), isTrue);
        expect(find.text('شركة النخيل للتطوير'), findsAtLeastNWidgets(1));
        expect(find.text('مكتب غير موثق'), findsNothing);
        expect(find.text('دليل أسعار المناطق'), findsOneWidget);
        expect(find.text('كمبوند النخيل'), findsOneWidget);
        expect(find.text('مقدم: 10%'), findsOneWidget);

        // Switch to Tab C (Hot Deals): nav visible, valid discount shown
        await tester.tap(find.byKey(const Key('explore_tab_deals')));
        await tester.pumpAndSettle();
        expect(container.read(isBottomNavVisibleProvider), isTrue);
        expect(find.byKey(const Key('hot_deal_card_p-discount')), findsOneWidget);
        expect(find.text('خصم 20%'), findsOneWidget);
        expect(find.byKey(const Key('hot_deal_original_price_p-discount')), findsOneWidget);

        // Switch back to Tab A: nav hidden AND reel 2 preserved!
        await tester.tap(find.byKey(const Key('explore_tab_reels')));
        await tester.pumpAndSettle();
        expect(container.read(isBottomNavVisibleProvider), isFalse);
        expect(find.text('فيلا مستقلة للإيجار'), findsOneWidget);

        // Dispose Explore: nav lock MUST be released!
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        expect(container.read(isBottomNavVisibleProvider), isTrue);
      },
    );

    testWidgets(
      'Advanced Search sheet hides rooms/baths/finishing for lands and validates price range',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final api = _ExploreApiClient();
        final prefs = _InMemoryPrefs();
        final cache = HybridCacheManager(preferencesService: prefs);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              preferencesServiceProvider.overrideWithValue(prefs),
              hybridCacheManagerProvider.overrideWithValue(cache),
              networkInfoProvider.overrideWithValue(_FakeNetworkInfo()),
              apiClientProvider.overrideWithValue(api),
              sectionHomeRepositoryProvider.overrideWithValue(
                SectionHomeRepository(apiClient: api, cache: cache),
              ),
              favoritesRepositoryProvider.overrideWithValue(
                FavoritesRepositoryImpl(apiClient: api),
              ),
              favoriteIdsProvider.overrideWith((ref) => const <String>{}),
              governoratesProvider.overrideWith((ref) async => const []),
              selectedGovernorateProvider.overrideWith(
                (ref) => const GovernorateEntity(
                  id: 1,
                  slug: 'cairo',
                  nameAr: 'القاهرة',
                  nameEn: 'Cairo',
                ),
              ),
            ],
            child: MaterialApp(
              theme: ThemeData.dark(useMaterial3: true),
              builder: (context, child) => Directionality(
                textDirection: TextDirection.rtl,
                child: child ?? const SizedBox.shrink(),
              ),
              home: const RealEstateHomePage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('real_estate_advanced_filters_button')));
        await tester.pumpAndSettle();

        // Select Lands -> rooms/baths/finishing must disappear
        await tester.tap(find.byKey(const Key('adv_type_lands')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('adv_rooms_section')), findsNothing);
        expect(find.byKey(const Key('adv_baths_section')), findsNothing);
        expect(find.byKey(const Key('adv_finishing_section')), findsNothing);
        expect(api.lastListingsQuery?['categorySlug'], 'lands-for-sale');
        expect(find.text('عرض 0 عقار مطابق'), findsOneWidget);

        // Enter invalid price range -> validation error & apply disabled
        await tester.enterText(find.byKey(const Key('adv_min_price_field')), '5000000');
        await tester.enterText(find.byKey(const Key('adv_max_price_field')), '1000000');
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('adv_price_validation_error')), findsOneWidget);

        // Reset clears error and restores rooms section
        await tester.tap(find.byKey(const Key('advanced_search_sticky_reset_btn')));
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('adv_price_validation_error')), findsNothing);
        await tester.drag(find.byType(ListView).last, const Offset(0, -350));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('adv_rooms_section')), findsOneWidget);
      },
    );

    testWidgets(
      'Explore tabs render cleanly without RenderFlex overflow on 320dp and 820dp',
      (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        for (final size in const [Size(320, 568), Size(820, 1180)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          final api = _ExploreApiClient();
          final prefs = _InMemoryPrefs();
          final reelsRepo = _FakeReelsRepository(sampleReels());
          final container = makeContainer(api, prefs, reelsRepo);

          await tester.pumpWidget(
            buildExploreApp(
              api: api,
              prefs: prefs,
              reelsRepo: reelsRepo,
              container: container,
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await tester.tap(find.byKey(const Key('explore_tab_projects')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await tester.tap(find.byKey(const Key('explore_tab_deals')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          container.dispose();
        }
      },
    );
  });
}
