import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/navigation/config/section_navigation_registry.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/domain/category_scope.dart';
import 'package:market_space/core/navigation/drawer/config/categories/real_estate_drawer.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/security/session_state.dart';
import 'package:market_space/features/accounts/domain/entities/account_entity.dart';
import 'package:market_space/features/accounts/presentation/providers/accounts_providers.dart';
import 'package:market_space/features/activity_hub/application/providers/bookings_provider.dart';
import 'package:market_space/features/activity_hub/application/providers/rfq_provider.dart';
import 'package:market_space/features/activity_hub/data/repositories/bookings_repository_impl.dart';
import 'package:market_space/features/activity_hub/data/repositories/rfq_repository_impl.dart';
import 'package:market_space/features/favorites/data/repositories/favorites_repository_impl.dart';
import 'package:market_space/features/favorites/presentation/providers/favorites_providers.dart';
import 'package:market_space/features/favorites/presentation/screens/favorites_screen.dart';
import 'package:market_space/features/live_viewings/application/providers/live_viewings_providers.dart';
import 'package:market_space/features/live_viewings/data/repositories/live_viewings_repository.dart';
import 'package:market_space/features/live_viewings/domain/models/property_viewing_models.dart';
import 'package:market_space/features/maps/domain/entities/map_category_config.dart';
import 'package:market_space/features/orders/application/providers/orders_providers.dart';
import 'package:market_space/features/orders/data/repositories/orders_repository.dart';
import 'package:market_space/features/purchase_requests/application/providers/purchase_requests_providers.dart';
import 'package:market_space/features/purchase_requests/data/repositories/purchase_requests_repository.dart';
import 'package:market_space/features/real_estate/presentation/pages/real_estate_orders_page.dart';
import 'package:market_space/features/real_estate/presentation/providers/real_estate_orders_provider.dart';

class _TestSessionNotifier extends SessionNotifier {
  final SessionState initial;
  _TestSessionNotifier(this.initial);

  @override
  SessionState build() => initial;
}

class _ScopedBackendApiClient implements ApiClient {
  final List<Map<String, dynamic>> favoritesStore = [
    {
      'id': 'fav-re-1',
      'createdAt': '2026-12-18T10:00:00Z',
      'listing': {
        'id': 're-1',
        'title': 'شقة 180م للبيع في طنطا',
        'description': 'شقة تشطيب سوبر لوكس',
        'price': 3100000,
        'currency': 'EGP',
        'listingKind': 'sale',
        'categoryId': 'cat-re-1',
        'category': {
          'id': 'cat-re-1',
          'slug': 'apartments-for-sale',
          'nameAr': 'شقق للبيع',
          'nameEn': 'Apartments for Sale',
        },
        'governorateName': 'الغربية',
        'cityName': 'طنطا',
        'areaName': 'شارع البحر',
        'sellerName': 'شركة الأهرام العقارية',
      },
    },
    {
      'id': 'fav-car-1',
      'createdAt': '2026-12-18T09:00:00Z',
      'listing': {
        'id': 'car-1',
        'title': 'تويوتا كورولا 2025',
        'description': 'سيارة فابريكا',
        'price': 1350000,
        'currency': 'EGP',
        'listingKind': 'sale',
        'categoryId': 'cat-car-1',
        'category': {
          'id': 'cat-car-1',
          'slug': 'cars',
          'nameAr': 'سيارات',
          'nameEn': 'Cars',
        },
        'governorateName': 'القاهرة',
        'cityName': 'مدينة نصر',
        'areaName': 'الحي السابع',
        'sellerName': 'معرض النيل للسيارات',
      },
    },
  ];

  final List<Map<String, dynamic>> purchaseRequestsStore = [
    {
      'id': 'pr-re-buy',
      'reference': 'PR-RE-101',
      'listingId': 're-1',
      'buyerUserId': 'buyer-1',
      'sellerAccountId': 'acc-re-1',
      'quantity': 1,
      'unitPrice': 3100000,
      'totalAmount': 3100000,
      'currency': 'EGP',
      'status': 'PENDING_SELLER',
      'buyerNotes': 'طلب شراء مباشر',
      'createdAt': '2026-12-18T11:00:00Z',
      'listing': {
        'id': 're-1',
        'title': 'شقة 180م للبيع في طنطا',
        'listingKind': 'sale',
        'category': {
          'slug': 'apartments-for-sale',
          'parent': {'slug': 'real-estate'},
        },
      },
      'sellerAccount': {'id': 'acc-re-1', 'displayName': 'شركة الأهرام العقارية'},
    },
    {
      'id': 'pr-re-rent',
      'reference': 'PR-RE-102',
      'listingId': 're-2',
      'buyerUserId': 'buyer-1',
      'sellerAccountId': 'acc-re-1',
      'quantity': 1,
      'unitPrice': 9500,
      'totalAmount': 9500,
      'currency': 'EGP',
      'status': 'CONFIRMED',
      'buyerNotes': 'طلب إيجار سنوي',
      'createdAt': '2026-12-17T11:00:00Z',
      'listing': {
        'id': 're-2',
        'title': 'شقة مفروشة للإيجار في المعادي',
        'listingKind': 'rent',
        'category': {
          'slug': 'apartments-for-rent',
          'parent': {'slug': 'real-estate'},
        },
      },
      'sellerAccount': {'id': 'acc-re-1', 'displayName': 'شركة دجلة العقارية'},
    },
    {
      'id': 'pr-re-res',
      'reference': 'PR-RE-103',
      'listingId': 're-3',
      'buyerUserId': 'buyer-1',
      'sellerAccountId': 'acc-re-2',
      'quantity': 1,
      'unitPrice': 50000,
      'totalAmount': 50000,
      'currency': 'EGP',
      'status': 'PENDING_SELLER',
      'buyerNotes': 'حجز وحدة سكنية في المشروع',
      'createdAt': '2026-12-16T11:00:00Z',
      'listing': {
        'id': 're-3',
        'title': 'حجز وحدة سكنية 160م زايد',
        'listingKind': 'sale',
        'category': {
          'slug': 'apartments-for-sale',
          'parent': {'slug': 'real-estate'},
        },
      },
      'sellerAccount': {'id': 'acc-re-2', 'displayName': 'زايد للتطوير العقاري'},
    },
    {
      'id': 'pr-car-1',
      'reference': 'PR-CAR-201',
      'listingId': 'car-1',
      'buyerUserId': 'buyer-1',
      'sellerAccountId': 'acc-car-1',
      'quantity': 1,
      'unitPrice': 1350000,
      'totalAmount': 1350000,
      'currency': 'EGP',
      'status': 'PENDING_SELLER',
      'buyerNotes': 'طلب شراء سيارة',
      'createdAt': '2026-12-18T12:00:00Z',
      'listing': {
        'id': 'car-1',
        'title': 'تويوتا كورولا 2025',
        'listingKind': 'sale',
        'category': {
          'slug': 'cars',
          'parent': {'slug': 'cars'},
        },
      },
      'sellerAccount': {'id': 'acc-car-1', 'displayName': 'معرض النيل للسيارات'},
    },
  ];

  final List<String> recordedFavoriteQueries = [];
  final List<String> cancelledPurchaseRequestIds = [];

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    if (path == '/favorites') {
      final catSlug = queryParameters?['categorySlug']?.toString();
      recordedFavoriteQueries.add(catSlug ?? 'global');
      final scope = CategoryScope.fromSlug(catSlug);
      final filtered = favoritesStore.where((item) {
        final listing = item['listing'] as Map<String, dynamic>;
        final cat = listing['category'] as Map<String, dynamic>;
        return scope.matchesCategorySlug(cat['slug']?.toString());
      }).toList();
      return Response<T>(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
        data: {'success': true, 'data': filtered} as T,
      );
    }

    if (path == '/purchase-requests/my') {
      return Response<T>(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
        data: {'success': true, 'data': purchaseRequestsStore} as T,
      );
    }

    if (path == '/bookings') {
      final catSlug = queryParameters?['categorySlug']?.toString();
      final isRealEstate = catSlug == 'real-estate' || catSlug == null;
      return Response<T>(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
        data: {
          'success': true,
          'data': isRealEstate
              ? [
                  {
                    'id': 'bk-re-1',
                    'referenceCode': 'VW-501',
                    'listingId': 're-1',
                    'title': 'معاينة فيلا بالتجمع الخامس',
                    'providerName': 'شركة الأهرام العقارية',
                    'category': 'real-estate',
                    'bookingType': 'PROPERTY_VIEWING',
                    'scheduledDate': '2026-12-20T14:00:00Z',
                    'scheduledTime': '14:00',
                    'location': 'التجمع الخامس',
                    'status': 'confirmed',
                    'canCancel': true,
                  },
                ]
              : [],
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
    if (path.startsWith('/favorites/')) {
      final id = path.replaceFirst('/favorites/', '').split('/').first;
      if (!favoritesStore.any((e) => (e['listing'] as Map)['id'] == id)) {
        favoritesStore.insert(0, {
          'id': 'fav-$id',
          'createdAt': '2026-12-18T12:00:00Z',
          'listing': {
            'id': id,
            'title': 'فيلا جديدة مضافة للمفضلة',
            'description': 'فيلا فاخرة',
            'price': 6500000,
            'currency': 'EGP',
            'listingKind': 'sale',
            'categoryId': 'cat-re-v',
            'category': {
              'id': 'cat-re-v',
              'slug': 'villas-for-sale',
              'nameAr': 'فلل للبيع',
              'nameEn': 'Villas for Sale',
            },
            'governorateName': 'الجيزة',
            'cityName': 'الشيخ زايد',
            'areaName': 'بيفرلي هيلز',
            'sellerName': 'زايد للتطوير',
          },
        });
      }
    }
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: {'success': true, 'data': {'isFavorite': true}} as T,
    );
  }

  @override
  Future<Response<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    if (path.startsWith('/favorites/')) {
      final id = path.replaceFirst('/favorites/', '');
      favoritesStore.removeWhere((e) => (e['listing'] as Map)['id'] == id);
    }
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: {'success': true} as T,
    );
  }

  @override
  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    if (path.startsWith('/purchase-requests/') && path.endsWith('/cancel')) {
      final id = path
          .replaceFirst('/purchase-requests/', '')
          .replaceFirst('/cancel', '');
      cancelledPurchaseRequestIds.add(id);
      for (final item in purchaseRequestsStore) {
        if (item['id'] == id) {
          item['status'] = 'CANCELLED';
        }
      }
      final updated = purchaseRequestsStore.firstWhere(
        (e) => e['id'] == id,
        orElse: () => {'id': id, 'status': 'CANCELLED'},
      );
      return Response<T>(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
        data: {'success': true, 'data': updated} as T,
      );
    }
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: {'success': true} as T,
    );
  }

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

class _NoopLiveViewingsRepo implements LiveViewingsRepository {
  @override
  Future<List<MyBookedViewingItem>> getMyBookedViewings({
    int page = 1,
    int limit = 20,
  }) async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('Real Estate Navigation, Scoped Favorites & Scoped Orders', () {
    test(
      'Real Estate Bottom Nav has 5 RTL slots with Home centered, Orders in slot 2, and role-aware slot 5',
      () {
        final buyerCaps = AccountCapabilities.guest();
        final buyerNav = SectionNavigationRegistry.resolveConfig(
          MapCategoryRegistry.realEstateSlug,
          buyerCaps,
        );
        expect(
          buyerNav.items.map((e) => e.id).toList(),
          ['home', 'map', 'explore', 'my_bookings', 'orders'],
        );
        expect(buyerNav.items[0].destination, RouteNames.realEstate);
        expect(buyerNav.items[1].destination, RouteNames.realEstateMap);
        expect(buyerNav.items[2].destination, RouteNames.realEstateReels);
        expect(buyerNav.items[3].destination, RouteNames.inspectionAppointments);
        expect(buyerNav.items[4].destination, RouteNames.realEstateOrders);

        final sellerCaps = AccountCapabilities(
          isAuthenticated: true,
          approvedSectionSlugs: const {'real-estate'},
          activeAccount: const UserAccountEntity(
            id: 'acc-1',
            accountType: 'company',
            displayName: 'Al Ahram Realty',
            slug: 'al-ahram',
            verificationStatus: 'approved',
            role: 'owner',
          ),
        );
        final sellerNav = SectionNavigationRegistry.resolveConfig(
          MapCategoryRegistry.realEstateSlug,
          sellerCaps,
        );
        expect(
          sellerNav.items.map((e) => e.id).toList(),
          ['home', 'my_listings', 'add_listing', 'orders', 'chat'],
        );
        expect(
          sellerNav.items.map((e) => e.destination).toList(),
          [
            RouteNames.sellerCenterTabFor(
              sectionSlug: MapCategoryRegistry.realEstateSlug,
              tab: 0,
            ),
            RouteNames.sellerCenterTabFor(
              sectionSlug: MapCategoryRegistry.realEstateSlug,
              tab: 1,
            ),
            RouteNames.createListingFor(MapCategoryRegistry.realEstateSlug),
            RouteNames.sellerCenterTabFor(
              sectionSlug: MapCategoryRegistry.realEstateSlug,
              tab: 6,
            ),
            RouteNames.sellerCenterTabFor(
              sectionSlug: MapCategoryRegistry.realEstateSlug,
              tab: 4,
            ),
          ],
        );

        // Switching approved seller to Buyer mode switches slot 5 to Scoped Favorites
        final forcedBuyerNav = SectionNavigationRegistry.resolveConfig(
          MapCategoryRegistry.realEstateSlug,
          sellerCaps,
          forceBuyerMode: true,
        );
        expect(
          forcedBuyerNav.items.map((e) => e.id).toList(),
          ['home', 'map', 'explore', 'my_bookings', 'orders'],
        );
        expect(
          forcedBuyerNav.items[4].destination,
          RouteNames.realEstateOrders,
        );

        // Other categories receive their own scoped favorites path (not Real Estate nav)
        final carsNav = SectionNavigationRegistry.resolveConfig(
          MapCategoryRegistry.carsSlug,
          buyerCaps,
        );
        expect(
          carsNav.items.last.destination,
          '/sections/cars/favorites',
        );
      },
    );

    test(
      'Global vs Category Scoped Favorites share single source of truth without cross-category leaks or duplicates',
      () async {
        final api = _ScopedBackendApiClient();
        final container = ProviderContainer(
          overrides: [
            sessionProvider.overrideWith(
              () => _TestSessionNotifier(
                const SessionState(
                  status: SessionStatus.authenticated,
                  userId: 'buyer-1',
                ),
              ),
            ),
            apiClientProvider.overrideWithValue(api),
            favoritesRepositoryProvider.overrideWithValue(
              FavoritesRepositoryImpl(apiClient: api),
            ),
          ],
        );
        addTearDown(container.dispose);

        // Trigger Global Favorites + Real Estate Scoped Favorites + Cars Scoped Favorites
        await container.read(favoritesProvider.notifier).loadFavorites();
        await container
            .read(scopedFavoritesProvider(CategoryScope.realEstate).notifier)
            .loadInitial();
        await container
            .read(scopedFavoritesProvider(CategoryScope.cars).notifier)
            .loadInitial();

        final globalFavs = container.read(favoritesProvider).valueOrNull ?? [];
        final reFavs = container
            .read(scopedFavoritesProvider(CategoryScope.realEstate))
            .items;
        final carFavs = container
            .read(scopedFavoritesProvider(CategoryScope.cars))
            .items;

        // Global shows BOTH real-estate and cars; scoped shows ONLY its own category
        expect(globalFavs.map((e) => e.listing.id).toList(), ['re-1', 'car-1']);
        expect(reFavs.map((e) => e.listing.id).toList(), ['re-1']);
        expect(carFavs.map((e) => e.listing.id).toList(), ['car-1']);
        expect(api.recordedFavoriteQueries, contains('real-estate'));
        expect(api.recordedFavoriteQueries, contains('cars'));

        // Add a new property from Details -> appears in BOTH Real Estate & Global without duplicates
        await container.read(favoritesProvider.notifier).toggleFavorite('re-new');
        final globalAfterAdd =
            container.read(favoritesProvider).valueOrNull ?? [];
        final reAfterAdd = container
            .read(scopedFavoritesProvider(CategoryScope.realEstate))
            .items;
        expect(
          globalAfterAdd.where((e) => e.listing.id == 're-new').length,
          1,
        );
        expect(reAfterAdd.where((e) => e.listing.id == 're-new').length, 1);

        // Remove from Real Estate Scoped Favorites -> removed from BOTH Scoped & Global
        await container
            .read(scopedFavoritesProvider(CategoryScope.realEstate).notifier)
            .removeFavorite('re-1');
        final globalAfterRemove =
            container.read(favoritesProvider).valueOrNull ?? [];
        final reAfterRemove = container
            .read(scopedFavoritesProvider(CategoryScope.realEstate))
            .items;
        expect(globalAfterRemove.any((e) => e.listing.id == 're-1'), isFalse);
        expect(reAfterRemove.any((e) => e.listing.id == 're-1'), isFalse);
        // Car favorite in Global remains untouched
        expect(globalAfterRemove.any((e) => e.listing.id == 'car-1'), isTrue);
      },
    );

    test(
      'Real Estate Orders Center aggregates purchase, rental, reservation, and viewing strictly scoped (no cars)',
      () async {
        final api = _ScopedBackendApiClient();
        final container = ProviderContainer(
          overrides: [
            sessionProvider.overrideWith(
              () => _TestSessionNotifier(
                const SessionState(
                  status: SessionStatus.authenticated,
                  userId: 'buyer-1',
                ),
              ),
            ),
            apiClientProvider.overrideWithValue(api),
            purchaseRequestsRepositoryProvider.overrideWithValue(
              PurchaseRequestsRepository(apiClient: api),
            ),
            bookingsRepositoryProvider.overrideWithValue(
              BookingsRepositoryImpl(apiClient: api),
            ),
            rfqRepositoryProvider.overrideWithValue(
              RfqRepositoryImpl(apiClient: api),
            ),
            ordersRepositoryProvider.overrideWithValue(
              OrdersRepository(apiClient: api),
            ),
            liveViewingsRepositoryProvider.overrideWithValue(
              _NoopLiveViewingsRepo(),
            ),
          ],
        );
        addTearDown(container.dispose);

        await container
            .read(scopedRealEstateOrdersProvider(CategoryScope.realEstate).notifier)
            .loadInitial();
        await container
            .read(scopedRealEstateOrdersProvider(CategoryScope.cars).notifier)
            .loadInitial();

        final reState = container.read(
          scopedRealEstateOrdersProvider(CategoryScope.realEstate),
        );
        final carsState = container.read(
          scopedRealEstateOrdersProvider(CategoryScope.cars),
        );

        // Real Estate scope contains purchase, rental, reservation, viewing — NEVER car order
        expect(reState.records.any((r) => r.id == 'pr-re-buy'), isTrue);
        expect(reState.records.any((r) => r.id == 'pr-re-rent'), isTrue);
        expect(reState.records.any((r) => r.id == 'pr-re-res'), isTrue);
        expect(reState.records.any((r) => r.id == 'bk-re-1'), isTrue);
        expect(reState.records.any((r) => r.id == 'pr-car-1'), isFalse);

        // Cars scope contains ONLY the car order — NEVER real estate orders
        expect(carsState.records.map((r) => r.id).toList(), ['pr-car-1']);

        // Filter counts match transaction types
        expect(reState.countForFilter(RealEstateOrderFilter.purchase), 1);
        expect(reState.countForFilter(RealEstateOrderFilter.rental), 1);
        expect(reState.countForFilter(RealEstateOrderFilter.reservation), 1);
        expect(reState.countForFilter(RealEstateOrderFilter.viewing), 1);

        // Cancelling a purchase request hits real backend endpoint & updates status
        final buyRecord = reState.records.firstWhere((r) => r.id == 'pr-re-buy');
        await container
            .read(scopedRealEstateOrdersProvider(CategoryScope.realEstate).notifier)
            .cancelRecord(buyRecord);
        expect(api.cancelledPurchaseRequestIds, contains('pr-re-buy'));
      },
    );

    testWidgets(
      'RealEstateOrdersPage and Scoped FavoritesScreen render in RTL Dark Theme with zero overflow',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final api = _ScopedBackendApiClient();
        final overrides = [
          sessionProvider.overrideWith(
            () => _TestSessionNotifier(
              const SessionState(
                status: SessionStatus.authenticated,
                userId: 'buyer-1',
              ),
            ),
          ),
          apiClientProvider.overrideWithValue(api),
          favoritesRepositoryProvider.overrideWithValue(
            FavoritesRepositoryImpl(apiClient: api),
          ),
          purchaseRequestsRepositoryProvider.overrideWithValue(
            PurchaseRequestsRepository(apiClient: api),
          ),
          bookingsRepositoryProvider.overrideWithValue(
            BookingsRepositoryImpl(apiClient: api),
          ),
          rfqRepositoryProvider.overrideWithValue(
            RfqRepositoryImpl(apiClient: api),
          ),
          ordersRepositoryProvider.overrideWithValue(
            OrdersRepository(apiClient: api),
          ),
          liveViewingsRepositoryProvider.overrideWithValue(
            _NoopLiveViewingsRepo(),
          ),
          myAccountsProvider.overrideWith((ref) async => const []),
        ];

        // 1. RealEstateOrdersPage
        await tester.pumpWidget(
          ProviderScope(
            overrides: overrides,
            child: MaterialApp(
              theme: ThemeData.dark(useMaterial3: true),
              builder: (_, child) => Directionality(
                textDirection: TextDirection.rtl,
                child: child ?? const SizedBox.shrink(),
              ),
              home: const RealEstateOrdersPage(scope: CategoryScope.realEstate),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('طلبات العقارات'), findsOneWidget);
        expect(find.text('شقة 180م للبيع في طنطا'), findsOneWidget);
        expect(find.text('تويوتا كورولا 2025'), findsNothing);
        expect(tester.takeException(), isNull);

        // 2. Scoped FavoritesScreen
        await tester.pumpWidget(
          ProviderScope(
            overrides: overrides,
            child: MaterialApp(
              theme: ThemeData.dark(useMaterial3: true),
              builder: (_, child) => Directionality(
                textDirection: TextDirection.rtl,
                child: child ?? const SizedBox.shrink(),
              ),
              home: const FavoritesScreen(
                scope: CategoryScope.realEstate,
                showSectionBottomNav: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('مفضلة العقارات'), findsOneWidget);
        expect(find.text('شقة 180م للبيع في طنطا'), findsOneWidget);
        expect(find.text('تويوتا كورولا 2025'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'RealEstateDrawer renders all 4 organized groups and buyer/seller mode switcher for approved sellers',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final approvedAcc = const UserAccountEntity(
          id: 'acc-re',
          accountType: 'company',
          displayName: 'Al Ahram Realty',
          slug: 'al-ahram',
          verificationStatus: 'approved',
          role: 'owner',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sessionProvider.overrideWith(
                () => _TestSessionNotifier(
                  const SessionState(
                    status: SessionStatus.authenticated,
                    userId: 'seller-1',
                  ),
                ),
              ),
              myAccountsProvider.overrideWith((ref) async => [approvedAcc]),
              accountCapabilitiesProvider.overrideWithValue(
                AccountCapabilities(
                  isAuthenticated: true,
                  activeAccount: approvedAcc,
                  accounts: [approvedAcc],
                  approvedSectionSlugs: const {'real-estate'},
                ),
              ),
            ],
            child: MaterialApp(
              theme: ThemeData.dark(useMaterial3: true),
              builder: (_, child) => Directionality(
                textDirection: TextDirection.rtl,
                child: child ?? const SizedBox.shrink(),
              ),
              home: const Scaffold(body: RealEstateDrawer()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('real_estate_drawer_group_profile')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('real_estate_role_mode_switcher')),
          findsOneWidget,
        );
        expect(find.text('كمشتري'), findsOneWidget);
        expect(find.text('كبائع'), findsOneWidget);
        expect(
          find.byKey(const Key('real_estate_drawer_group_tools')),
          findsOneWidget,
        );
        expect(find.text('المعاينات الحية'), findsOneWidget);
        expect(
          find.byKey(const Key('real_estate_drawer_group_navigation')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('drawer_nav_main_hub')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  });
}
