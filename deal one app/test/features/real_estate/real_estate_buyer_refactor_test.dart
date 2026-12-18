import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/cache/hybrid_cache_manager.dart';
import 'package:market_space/core/marketplace/section_home_repository.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/network_info.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/security/session_state.dart';
import 'package:market_space/core/storage/preferences_service.dart';
import 'package:market_space/core/storage/storage_keys.dart';
import 'package:market_space/features/favorites/data/repositories/favorites_repository_impl.dart';
import 'package:market_space/features/favorites/presentation/providers/favorites_providers.dart';
import 'package:market_space/features/locations/domain/entities/location_entity.dart';
import 'package:market_space/features/locations/presentation/providers/locations_providers.dart';
import 'package:market_space/features/membership/domain/entities/membership_entities.dart';
import 'package:market_space/features/membership/presentation/providers/membership_providers.dart';
import 'package:market_space/features/real_estate/presentation/pages/real_estate_home_page.dart';
import 'package:market_space/features/real_estate/presentation/providers/real_estate_view_mode_provider.dart';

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

class _FakeSessionNotifier extends SessionNotifier {
  final SessionState initial;
  _FakeSessionNotifier(this.initial);

  @override
  SessionState build() => initial;
}

class _CountingRealEstateApiClient implements ApiClient {
  int sectionHomeCalls = 0;
  int listingsCalls = 0;
  Map<String, dynamic>? lastListingsQuery;

  List<Map<String, dynamic>> _makeListings() => List.generate(6, (i) {
    final isRent = i.isOdd;
    return {
      'id': 'prop-$i',
      'title': isRent
          ? 'شقة فاخرة للإيجار $i في طنطا'
          : 'فيلا حديثة للبيع $i بحديقة خاصة',
      'description': 'وصف تفصيلي للعقار رقم $i',
      'price': isRent ? 8500.0 + (i * 500) : 3200000.0 + (i * 250000),
      'currency': 'EGP',
      'condition': 'NEW',
      'listingKind': isRent ? 'rent' : 'sale',
      'categoryId': 'cat-$i',
      'category': {
        'id': 'cat-$i',
        'slug': isRent ? 'apartments-for-rent' : 'villas-for-sale',
        'nameAr': isRent ? 'شقق للإيجار' : 'فلل للبيع',
        'nameEn': isRent ? 'Apartments for Rent' : 'Villas for Sale',
      },
      'governorateName': 'الغربية',
      'cityName': 'طنطا',
      'areaName': 'شارع البحر',
      'media': const [],
      'attributes': {
        'rooms': 3 + (i % 2),
        'baths': 2,
        'area_sqm': 160 + (i * 15),
        'floor': 2 + i,
        'finishing': 'سوبر لوكس',
      },
      'viewsCount': 140,
      'favoritesCount': 12,
      'sellerName': 'شركة ديل ون العقارية',
      'sellerType': 'company',
      'isVerified': true,
      'isFeatured': i == 0,
      'createdAt': DateTime(2026, 12, 18 - i).toIso8601String(),
    };
  });

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    if (path == '/favorites') {
      return Response<T>(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
        data: {'success': true, 'data': []} as T,
      );
    }

    if (path == '/home/sections/real-estate') {
      sectionHomeCalls++;
      return Response<T>(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'schemaVersion': '1.0',
            'priceFreshnessTtlSeconds': 60,
            'section': {
              'id': 'root-re',
              'slug': 'real-estate',
              'canonicalSlug': 'real-estate',
              'nameAr': 'عقارات وأراضي',
              'nameEn': 'Real Estate',
              'listingsCount': 42,
              'subcategories': [
                {
                  'id': 's1',
                  'slug': 'apartments-for-sale',
                  'nameAr': 'شقق للبيع',
                  'nameEn': 'Apartments for Sale',
                },
                {
                  'id': 's2',
                  'slug': 'apartments-for-rent',
                  'nameAr': 'شقق للإيجار',
                  'nameEn': 'Apartments for Rent',
                },
                {
                  'id': 's3',
                  'slug': 'villas-for-sale',
                  'nameAr': 'فلل للبيع',
                  'nameEn': 'Villas for Sale',
                },
                {
                  'id': 's4',
                  'slug': 'villas-for-rent',
                  'nameAr': 'فلل للإيجار',
                  'nameEn': 'Villas for Rent',
                },
                {
                  'id': 's5',
                  'slug': 'lands-for-sale',
                  'nameAr': 'أراضي للبيع',
                  'nameEn': 'Lands for Sale',
                },
                {
                  'id': 's6',
                  'slug': 'commercial-units',
                  'nameAr': 'محلات ومكاتب تجارية',
                  'nameEn': 'Commercial Units',
                },
              ],
            },
            'promotions': const [],
            'livePreviews': [
              {
                'listingId': 'prop-0',
                'title': 'معاينة فيلا 1',
                'price': 3200000,
                'currency': 'EGP',
                'mediaCount': 3,
                'sellerName': 'شركة ديل ون',
              },
              {
                'listingId': 'prop-1',
                'title': 'معاينة شقة 2',
                'price': 9000,
                'currency': 'EGP',
                'mediaCount': 4,
                'sellerName': 'شركة ديل ون',
              },
            ],
            'featured': const [],
            'latest': _makeListings(),
            'recommended': const [],
            'providers': const [],
            'filterConfig': {
              'sectionSlug': 'real-estate',
              'supportsPriceRange': true,
              'supportsLocation': true,
              'supportsCondition': true,
              'supportsListingKind': true,
              'listingKindOptions': [
                {'value': 'sale', 'labelAr': 'للبيع', 'labelEn': 'For Sale'},
                {'value': 'rent', 'labelAr': 'للإيجار', 'labelEn': 'For Rent'},
              ],
              'sortOptions': [
                {'value': 'newest', 'labelAr': 'الأحدث', 'labelEn': 'Newest'},
                {
                  'value': 'price_asc',
                  'labelAr': 'الأقل سعراً',
                  'labelEn': 'Lowest Price',
                },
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
                  'key': 'area_sqm',
                  'labelAr': 'المساحة (م²)',
                  'labelEn': 'Area (m²)',
                  'type': 'number',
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
      final all = _makeListings();
      final kind = queryParameters?['listingKind']?.toString();
      final filtered = kind == null
          ? all
          : all.where((e) => e['listingKind'] == kind).toList();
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
  }) async {
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: {'success': true, 'data': {'prices': []}} as T,
    );
  }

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

Widget _buildTestApp({
  required _CountingRealEstateApiClient api,
  required _InMemoryPrefs prefs,
  bool isDark = true,
  bool authenticatedWithNotAppliedMembership = false,
}) {
  final cache = HybridCacheManager(preferencesService: prefs);
  final overrides = <Override>[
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
    selectedGovernorateProvider.overrideWith(
      (ref) => const GovernorateEntity(
        id: 1,
        slug: 'gharbia',
        nameAr: 'الغربية',
        nameEn: 'Gharbia',
      ),
    ),
    if (authenticatedWithNotAppliedMembership) ...[
      sessionProvider.overrideWith(
        () => _FakeSessionNotifier(
          const SessionState(
            status: SessionStatus.authenticated,
            userId: 'buyer-1',
          ),
        ),
      ),
      sectionMembershipBySlugProvider('real-estate').overrideWithValue(
        const SectionMembershipItemEntity(
          section: MarketplaceSectionEntity(
            id: 'sec-re',
            slug: 'real-estate',
            nameAr: 'عقارات وأراضي',
            nameEn: 'Real Estate',
            joinCtaAr: 'انضم كتاجر عقارات',
            joinCtaEn: 'Join as Real Estate Seller',
          ),
          status: SectionMembershipStatus.notApplied,
          isApproved: false,
        ),
      ),
    ],
  ];

  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      theme: ThemeData.light(useMaterial3: true),
      darkTheme: ThemeData.dark(useMaterial3: true),
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const RealEstateHomePage(),
    ),
  );
}

void main() {
  group('RealEstateHomePage Buyer UI/UX Refactor', () {
    testWidgets(
      'renders clean header, deduplicated filters, compact live previews, and first property above the fold',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final api = _CountingRealEstateApiClient();
        final prefs = _InMemoryPrefs();

        await tester.pumpWidget(_buildTestApp(api: api, prefs: prefs));
        await tester.pumpAndSettle();

        // 1. Clean Header
        expect(find.byKey(const Key('real_estate_header_title')), findsOneWidget);
        expect(find.text('عقارات وأراضي'), findsOneWidget);
        expect(find.text('الغربية'), findsOneWidget);
        expect(
          find.byKey(const Key('header_notifications_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('real_estate_drawer_button')),
          findsOneWidget,
        );

        // 2. Search & Advanced Filters
        expect(find.text('ابحث بالمنطقة أو نوع العقار...'), findsOneWidget);
        expect(
          find.byKey(const Key('real_estate_advanced_filters_button')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('real_estate_map_button')), findsNothing);

        // 3 & 4. Deduplicated Filter Rows
        expect(find.byKey(const Key('op_filter_all')), findsOneWidget);
        expect(find.byKey(const Key('op_filter_sale')), findsOneWidget);
        expect(find.byKey(const Key('op_filter_rent')), findsOneWidget);
        expect(find.byKey(const Key('type_filter_apartments')), findsOneWidget);
        expect(find.byKey(const Key('type_filter_villas')), findsOneWidget);
        expect(find.byKey(const Key('type_filter_lands')), findsOneWidget);
        expect(find.text('شقق للبيع'), findsNothing);
        expect(find.text('شقق للإيجار'), findsNothing);

        // 5. Compact Live Previews bar
        expect(find.text('معاينات حية'), findsOneWidget);
        expect(find.text('2 متاح'), findsOneWidget);
        expect(find.text('عرض الكل'), findsOneWidget);

        // 6 & 7. Section Title + 3-mode View Switcher
        expect(find.text('أحدث العقارات'), findsOneWidget);
        expect(find.byKey(const Key('view_mode_grid')), findsOneWidget);
        expect(find.byKey(const Key('view_mode_list')), findsOneWidget);
        expect(find.byKey(const Key('view_mode_large')), findsOneWidget);

        // 8. First property card is visible above the fold without scrolling
        final firstCard = find.byKey(const Key('property_card_large_prop-0'));
        expect(firstCard, findsOneWidget);
        final cardTop = tester.getTopLeft(firstCard).dy;
        expect(cardTop, lessThan(480));
      },
    );

    testWidgets(
      'switches between Large, List, and Grid modes without extra API calls and preserves filters & persistence',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final api = _CountingRealEstateApiClient();
        final prefs = _InMemoryPrefs();

        await tester.pumpWidget(_buildTestApp(api: api, prefs: prefs));
        await tester.pumpAndSettle();

        // Apply filter: "للبيع"
        await tester.tap(find.byKey(const Key('op_filter_sale')));
        await tester.pumpAndSettle();
        expect(api.listingsCalls, 1);
        expect(api.lastListingsQuery?['listingKind'], 'sale');

        final sectionCallsBeforeSwitch = api.sectionHomeCalls;
        final listingsCallsBeforeSwitch = api.listingsCalls;

        // Switch to Compact List
        await tester.tap(find.byKey(const Key('view_mode_list')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('property_card_list_prop-0')), findsOneWidget);
        expect(
          await prefs.getString(StorageKeys.realEstateViewMode),
          PropertyViewMode.list.name,
        );

        // Switch to Grid 2x2
        await tester.tap(find.byKey(const Key('view_mode_grid')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('property_card_grid_prop-0')), findsOneWidget);
        expect(
          await prefs.getString(StorageKeys.realEstateViewMode),
          PropertyViewMode.grid.name,
        );

        // Switch back to Large
        await tester.tap(find.byKey(const Key('view_mode_large')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('property_card_large_prop-0')), findsOneWidget);

        // Zero extra API requests triggered during mode switching!
        expect(api.sectionHomeCalls, sectionCallsBeforeSwitch);
        expect(api.listingsCalls, listingsCallsBeforeSwitch);

        // Filter still active (only sale listings shown, rent prop-1 excluded)
        expect(find.byKey(const Key('property_card_large_prop-1')), findsNothing);
      },
    );

    testWidgets(
      'shows dismissible inline seller promo card after listings and persists dismissal',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final api = _CountingRealEstateApiClient();
        final prefs = _InMemoryPrefs();

        await tester.pumpWidget(
          _buildTestApp(
            api: api,
            prefs: prefs,
            authenticatedWithNotAppliedMembership: true,
          ),
        );
        await tester.pumpAndSettle();

        // Switch to compact list so 4 items + inline promo fit easily on scroll
        await tester.tap(find.byKey(const Key('view_mode_list')));
        await tester.pumpAndSettle();

        final dismissBtn = find.byKey(const Key('real_estate_promo_dismiss'));
        await tester.scrollUntilVisible(
          dismissBtn,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        // Drag a bit further so the card clears the floating bottom nav bar.
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -180));
        await tester.pumpAndSettle();
        expect(find.text('انضم كتاجر عقارات'), findsOneWidget);

        await tester.tap(dismissBtn);
        await tester.pumpAndSettle();

        expect(find.text('انضم كتاجر عقارات'), findsNothing);
        expect(await prefs.getBool(StorageKeys.realEstatePromoDismissed), true);
      },
    );

    testWidgets(
      'opens server-driven advanced filter sheet with supported property fields',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final api = _CountingRealEstateApiClient();
        final prefs = _InMemoryPrefs();

        await tester.pumpWidget(_buildTestApp(api: api, prefs: prefs));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('real_estate_advanced_filters_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('البحث المتقدم للعقارات'), findsOneWidget);
        await tester.drag(find.byType(ListView).last, const Offset(0, -420));
        await tester.pumpAndSettle();
        expect(find.text('عدد الغرف'), findsAtLeastNWidgets(1));
        expect(find.text('عدد الحمامات'), findsAtLeastNWidgets(1));
      },
    );

    testWidgets(
      'renders all 3 modes without RenderFlex overflow on small phone (320dp) and tablet (820dp) in Dark & Light themes',
      (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        for (final size in const [Size(320, 568), Size(820, 1180)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;

          for (final isDark in [true, false]) {
            final api = _CountingRealEstateApiClient();
            final prefs = _InMemoryPrefs();

            await tester.pumpWidget(
              _buildTestApp(api: api, prefs: prefs, isDark: isDark),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            await tester.tap(find.byKey(const Key('view_mode_list')));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);

            await tester.tap(find.byKey(const Key('view_mode_grid')));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
        }
      },
    );
  });
}
