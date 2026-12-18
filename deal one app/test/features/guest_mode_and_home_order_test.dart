import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:market_space/core/cache/hybrid_cache_manager.dart';
import 'package:market_space/core/marketplace/section_home_repository.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/network_info.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_guards.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/security/auth_action_guard.dart';
import 'package:market_space/core/security/secure_token_provider.dart';
import 'package:market_space/core/storage/preferences_service.dart';
import 'package:market_space/core/storage/secure_storage_service.dart';
import 'package:market_space/features/auth/data/repositories/onboarding_remote_repository.dart';
import 'package:market_space/features/auth/domain/entities/onboarding_config.dart';
import 'package:market_space/features/auth/presentation/pages/onboarding/onboarding_page.dart';
import 'package:market_space/features/favorites/presentation/widgets/favorite_heart_button.dart';
import 'package:market_space/features/main_hub/domain/entities/home_cms_config.dart';
import 'package:market_space/features/main_hub/presentation/pages/main_hub_page.dart';
import 'package:market_space/features/main_hub/presentation/widgets/main_hub_service_card.dart';
import 'package:market_space/l10n/generated/app_localizations.dart';

class _AlwaysConnectedNetworkInfo implements NetworkInfo {
  @override
  Future<bool> get isConnected async => true;

  @override
  Stream<bool> get onConnectivityChanged => Stream.value(true);
}

class _FakeHomeApiClient implements ApiClient {
  Map<String, dynamic> _listingJson({
    required String id,
    required String title,
    String categorySlug = 'home-appliances',
    String listingKind = 'sale',
    bool isFeatured = false,
    int viewsCount = 10,
    String sellerName = 'بائع معتمد',
  }) => {
    'id': id,
    'title': title,
    'description': 'وصف $title',
    'price': 1500,
    'currency': 'EGP',
    'condition': 'NEW',
    'listingKind': listingKind,
    'categoryId': 'cat-$categorySlug',
    'category': {
      'id': 'cat-$categorySlug',
      'slug': categorySlug,
      'nameAr': categorySlug == 'services' ? 'الخدمات' : 'الأجهزة',
      'nameEn': categorySlug == 'services' ? 'Services' : 'Appliances',
    },
    'governorateName': 'القاهرة',
    'cityName': 'مدينة نصر',
    'areaName': 'مدينة نصر',
    'media': const [],
    'attributes': const <String, dynamic>{},
    'viewsCount': viewsCount,
    'favoritesCount': 3,
    'sellerName': sellerName,
    'sellerType': 'company',
    'isVerified': true,
    'isFeatured': isFeatured,
    'createdAt': '2026-01-01T00:00:00.000Z',
  };

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    if (path == '/home/config') {
      return Response<T>(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
        data: {
          'success': true,
          'data': HomeCmsConfigModel.fallbackDefault().toJson(),
        } as T,
      );
    }
    if (path == '/home') {
      return Response<T>(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'schemaVersion': '1.0',
            'generatedAt': '2026-01-01T00:00:00.000Z',
            'priceFreshnessTtlSeconds': 60,
            'categories': [
              {
                'id': 'c1',
                'slug': 'real-estate',
                'nameAr': 'العقارات',
                'nameEn': 'Real Estate',
                'listingsCount': 12,
              },
              {
                'id': 'c2',
                'slug': 'services',
                'nameAr': 'الخدمات',
                'nameEn': 'Services',
                'listingsCount': 8,
              },
            ],
            'featured': [
              _listingJson(
                id: 'feat-1',
                title: 'عرض مميز حقيقي',
                isFeatured: true,
              ),
              _listingJson(
                id: 'non-feat-1',
                title: 'منتج عادي غير مميز',
                isFeatured: false,
              ),
            ],
            'mostRequestedServices': [
              _listingJson(
                id: 'srv-1',
                title: 'خدمة صيانة تكييف',
                categorySlug: 'services',
                listingKind: 'service',
                viewsCount: 85,
              ),
            ],
            'mostRequestedOffers': [
              _listingJson(
                id: 'off-1',
                title: 'غسالة أوتوماتيك الأكثر طلباً',
                categorySlug: 'home-appliances',
                viewsCount: 120,
              ),
            ],
            'latest': [
              _listingJson(id: 'lat-1', title: 'إعلان حديث'),
            ],
            'recommended': const [],
            'promotions': const [],
          },
        } as T,
      );
    }
    if (path == '/listings') {
      return Response<T>(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
        data: {
          'success': true,
          'data': {
            'items': [
              _listingJson(id: 'lat-1', title: 'إعلان حديث'),
            ],
            'meta': {'page': 1, 'limit': 12, 'total': 1, 'totalPages': 1},
          },
        } as T,
      );
    }
    if (path == '/categories/home-sections' || path == '/favorites') {
      return Response<T>(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
        data: {'success': true, 'data': const []} as T,
      );
    }
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: {'success': true, 'data': const []} as T,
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
      data: {'success': true, 'data': const {}} as T,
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
    data: {'success': true, 'data': const {}} as T,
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
    data: {'success': true, 'data': const {}} as T,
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
    data: {'success': true, 'data': const {}} as T,
  );
}

void main() {
  group('Guest Mode Entry & Onboarding', () {
    testWidgets(
      'Skipping onboarding completes onboarding and navigates to Home (/) as guest',
      (tester) async {
        final prefs = InMemoryPreferencesService();
        final visited = <String>[];

        final router = GoRouter(
          initialLocation: RouteNames.onboarding,
          routes: [
            GoRoute(
              path: RouteNames.onboarding,
              builder: (_, _) => const OnboardingPage(),
            ),
            GoRoute(
              path: RouteNames.root,
              builder: (_, _) {
                visited.add(RouteNames.root);
                return const Scaffold(body: Text('HOME_GUEST_SCREEN'));
              },
            ),
            GoRoute(
              path: RouteNames.signUp,
              builder: (_, _) {
                visited.add(RouteNames.signUp);
                return const Scaffold(body: Text('SIGNUP_SCREEN'));
              },
            ),
            GoRoute(
              path: RouteNames.login,
              builder: (_, _) {
                visited.add(RouteNames.login);
                return const Scaffold(body: Text('LOGIN_SCREEN'));
              },
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              preferencesServiceProvider.overrideWithValue(prefs),
              publishedOnboardingProvider.overrideWith((_) async => null),
            ],
            child: MaterialApp.router(
              locale: const Locale('ar'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('onboarding_skip_button')));
        await tester.pumpAndSettle();

        expect(find.text('HOME_GUEST_SCREEN'), findsOneWidget);
        expect(visited, contains(RouteNames.root));
        expect(visited, isNot(contains(RouteNames.login)));
        expect(visited, isNot(contains(RouteNames.signUp)));
      },
    );

    testWidgets(
      'Completing final onboarding slide navigates to Home (/) even if remote CTA says login',
      (tester) async {
        final prefs = InMemoryPreferencesService();
        const remoteConfig = RemoteOnboardingConfig(
          version: 1,
          etag: 'v1',
          slides: [
            RemoteOnboardingSlide(
              id: 's1',
              sortOrder: 0,
              titleAr: 'مرحباً بك في ديل ون',
              titleEn: 'Welcome to Deal One',
              descriptionAr: 'تصفح كل العروض والخدمات بسهولة',
              descriptionEn: 'Browse all offers and services easily',
              ctaLabelAr: 'ابدأ الآن',
              ctaLabelEn: 'Get Started',
              ctaAction: 'login',
              showSkip: true,
              imageUrl: '',
            ),
          ],
        );

        final router = GoRouter(
          initialLocation: RouteNames.onboarding,
          routes: [
            GoRoute(
              path: RouteNames.onboarding,
              builder: (_, _) => const OnboardingPage(),
            ),
            GoRoute(
              path: RouteNames.root,
              builder: (_, _) =>
                  const Scaffold(body: Text('HOME_GUEST_SCREEN')),
            ),
            GoRoute(
              path: RouteNames.login,
              builder: (_, _) => const Scaffold(body: Text('LOGIN_SCREEN')),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              preferencesServiceProvider.overrideWithValue(prefs),
              publishedOnboardingProvider.overrideWith(
                (_) async => remoteConfig,
              ),
            ],
            child: MaterialApp.router(
              locale: const Locale('ar'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('ابدأ الآن'));
        await tester.pumpAndSettle();

        expect(find.text('HOME_GUEST_SCREEN'), findsOneWidget);
        expect(find.text('LOGIN_SCREEN'), findsNothing);
      },
    );
  });

  group('SessionRouteGuard — Public vs Protected Routes & Redirect Safety', () {
    late SecureTokenProvider tokenProvider;

    setUp(() {
      tokenProvider = SecureTokenProvider(
        secureStorageService: InMemorySecureStorageService(),
      );
    });

    testWidgets(
      'Allows guests on public routes and redirects protected routes to login with return target',
      (tester) async {
        var isAuthenticated = false;
        final guard = SessionRouteGuard(
          tokenProvider: tokenProvider,
          isAuthenticatedProvider: () => isAuthenticated,
        );

        late BuildContext capturedContext;
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (ctx) {
                capturedContext = ctx;
                return const SizedBox.shrink();
              },
            ),
          ),
        );

        for (final publicRoute in [
          RouteNames.root,
          RouteNames.search,
          '/listings/lst-123',
          RouteNames.realEstate,
          RouteNames.homeServices,
          '/categories/cars',
        ]) {
          expect(
            await guard.evaluateRedirect(capturedContext, publicRoute),
            isNull,
            reason: 'Public route $publicRoute should be open to guests',
          );
        }

        for (final protectedRoute in [
          RouteNames.favorites,
          RouteNames.activityHub,
          RouteNames.conversations,
          RouteNames.myOrders,
          RouteNames.createListing,
          RouteNames.sellerCenter,
          RouteNames.requestInspection,
        ]) {
          final redirect = await guard.evaluateRedirect(
            capturedContext,
            protectedRoute,
          );
          expect(
            redirect,
            '${RouteNames.login}?redirect=${Uri.encodeComponent(protectedRoute)}',
            reason: 'Protected route $protectedRoute must require login',
          );
        }

        isAuthenticated = true;
        expect(
          await guard.evaluateRedirect(
            capturedContext,
            '/login?redirect=%2Flistings%2Flst-123',
          ),
          '/listings/lst-123',
        );

        expect(
          await guard.evaluateRedirect(
            capturedContext,
            '/login?redirect=%2Flogin',
          ),
          RouteNames.root,
        );
        expect(
          await guard.evaluateRedirect(
            capturedContext,
            '/login?redirect=%2F%2Fevil.example',
          ),
          RouteNames.root,
        );
      },
    );
  });

  group('Centralized AuthActionGuard', () {
    testWidgets(
      'Blocks guest action, shows Arabic sign-in prompt, preserves route, and navigates with redirect',
      (tester) async {
        String? pushedLoginUri;

        final router = GoRouter(
          initialLocation: '/listings/prod-42',
          routes: [
            GoRoute(
              path: '/listings/:id',
              builder: (_, _) => Consumer(
                builder: (context, ref, _) {
                  return Scaffold(
                    body: Column(
                      children: [
                        ElevatedButton(
                          key: const Key('protected_action_btn'),
                          onPressed: () {
                            AuthActionGuard.requireAuth(context, ref);
                          },
                          child: const Text('إجراء محمي'),
                        ),
                        const FavoriteHeartButton(listingId: 'prod-42'),
                      ],
                    ),
                  );
                },
              ),
            ),
            GoRoute(
              path: RouteNames.login,
              builder: (_, state) {
                pushedLoginUri = state.uri.toString();
                return const Scaffold(body: Text('LOGIN_PAGE'));
              },
            ),
            GoRoute(
              path: RouteNames.signUp,
              builder: (_, _) => const Scaffold(body: Text('SIGNUP_PAGE')),
            ),
          ],
        );

        final container = ProviderContainer();
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              locale: const Locale('ar'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Guest taps protected action -> sees Arabic prompt sheet
        await tester.tap(find.byKey(const Key('protected_action_btn')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('guest_auth_prompt_sheet')), findsOneWidget);
        expect(find.text('سجّل دخولك للاستفادة من هذه الخدمة'), findsOneWidget);
        expect(find.text('تسجيل الدخول'), findsOneWidget);
        expect(find.text('إنشاء حساب جديد'), findsOneWidget);

        // 2. Dismissing keeps guest on the exact same product page
        await tester.tap(
          find.byKey(const Key('guest_auth_prompt_dismiss_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('protected_action_btn')), findsOneWidget);

        // 3. Guest tapping FavoriteHeartButton also shows centralized prompt
        await tester.tap(find.byType(FavoriteHeartButton));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('guest_auth_prompt_sheet')), findsOneWidget);

        // 4. Tapping Login navigates to /login?redirect=/listings/prod-42
        await tester.tap(
          find.byKey(const Key('guest_auth_prompt_login_button')),
        );
        await tester.pumpAndSettle();
        expect(find.text('LOGIN_PAGE'), findsOneWidget);
        expect(pushedLoginUri, '/login?redirect=%2Flistings%2Fprod-42');
      },
    );
  });

  group('Homepage Sections Reordering & Real Data Integrity', () {
    test(
      'HomeCmsConfigModel.orderedWidgets enforces commercial priority order and upgrades legacy configs',
      () {
        final defaultKeys = HomeCmsConfigModel.fallbackDefault()
            .orderedWidgets
            .map((w) => w.widgetKey)
            .toList();

        expect(
          defaultKeys.take(6).toList(),
          [
            'header',
            'search',
            'categories',
            'featured_listings',
            'most_requested_services',
            'most_requested_offers',
          ],
        );
        expect(defaultKeys, contains('promo_banners'));
        expect(defaultKeys, contains('showcase_categories'));
        expect(defaultKeys, contains('trust_verification'));
        expect(defaultKeys, contains('latest_listings'));
        expect(defaultKeys, isNot(contains('recommended_listings')));

        final legacyConfig = HomeCmsConfigModel(
          version: 1,
          etag: 'legacy',
          widgets: const [
            HomeWidgetConfigModel(
              id: 'w0',
              widgetKey: 'header',
              titleAr: 'رأس الصفحة',
              titleEn: 'Header',
              sortOrder: 0,
            ),
            HomeWidgetConfigModel(
              id: 'w1',
              widgetKey: 'search',
              titleAr: 'بحث',
              titleEn: 'Search',
              sortOrder: 1,
            ),
            HomeWidgetConfigModel(
              id: 'w2',
              widgetKey: 'promo_banners',
              titleAr: 'العروض الترويجية',
              titleEn: 'Promos',
              sortOrder: 2,
            ),
            HomeWidgetConfigModel(
              id: 'w3',
              widgetKey: 'categories',
              titleAr: 'الأقسام الرئيسية',
              titleEn: 'Categories',
              sortOrder: 3,
            ),
            HomeWidgetConfigModel(
              id: 'w4',
              widgetKey: 'recommended_listings',
              titleAr: 'مقترحة',
              titleEn: 'Recommended',
              sortOrder: 4,
            ),
            HomeWidgetConfigModel(
              id: 'w5',
              widgetKey: 'featured_listings',
              titleAr: 'العروض المميزة',
              titleEn: 'Featured',
              sortOrder: 5,
            ),
            HomeWidgetConfigModel(
              id: 'w6',
              widgetKey: 'latest_listings',
              titleAr: 'أحدث الإعلانات',
              titleEn: 'Latest',
              sortOrder: 6,
            ),
          ],
          shortcuts: const [],
          banners: const [],
        );

        final normalizedKeys = legacyConfig.orderedWidgets
            .map((w) => w.widgetKey)
            .toList();
        expect(
          normalizedKeys,
          [
            'header',
            'search',
            'categories',
            'featured_listings',
            'most_requested_services',
            'most_requested_offers',
            'promo_banners',
            'latest_listings',
          ],
        );
      },
    );

    testWidgets(
      'MainHubPage renders sections in exact top-to-bottom order and filters non-featured items',
      (tester) async {
        tester.view.physicalSize = const Size(430, 3200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final prefs = InMemoryPreferencesService();
        final api = _FakeHomeApiClient();
        final cache = HybridCacheManager(preferencesService: prefs);

        final router = GoRouter(
          initialLocation: RouteNames.root,
          routes: [
            GoRoute(
              path: RouteNames.root,
              builder: (_, _) => const MainHubPage(),
            ),
            GoRoute(
              path: RouteNames.search,
              builder: (_, _) => const Scaffold(body: Text('SEARCH')),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              preferencesServiceProvider.overrideWithValue(prefs),
              networkInfoProvider.overrideWithValue(
                _AlwaysConnectedNetworkInfo(),
              ),
              apiClientProvider.overrideWithValue(api),
              hybridCacheManagerProvider.overrideWithValue(cache),
              sectionHomeRepositoryProvider.overrideWithValue(
                SectionHomeRepository(apiClient: api, cache: cache),
              ),
              isOfflineProvider.overrideWith((_) => Stream.value(false)),
            ],
            child: MaterialApp.router(
              locale: const Locale('ar'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));

        double topYForSliverKey(String key) {
          final sliverFinder = find.byKey(Key(key));
          expect(sliverFinder, findsOneWidget);
          final childBox = find
              .descendant(of: sliverFinder, matching: find.byType(SizedBox))
              .first;
          return tester.getTopLeft(childBox).dy;
        }

        final categoriesY = tester.getTopLeft(find.text('الأقسام الرئيسية')).dy;
        final featuredY = tester.getTopLeft(find.text('العروض المميزة')).dy;
        final servicesY =
            tester.getTopLeft(find.text('الخدمات الأكثر طلبًا')).dy;
        final offersY = tester.getTopLeft(find.text('العروض الأكثر طلبًا')).dy;
        final latestY = tester.getTopLeft(find.text('أحدث الإعلانات')).dy;

        expect(find.byKey(const Key('home_widget_header')), findsOneWidget);
        expect(find.byKey(const Key('home_widget_search')), findsOneWidget);
        expect(topYForSliverKey('home_widget_header'), lessThan(categoriesY));
        expect(categoriesY, lessThan(featuredY));
        expect(featuredY, lessThan(servicesY));
        expect(servicesY, lessThan(offersY));
        expect(offersY, lessThan(latestY));

        // Featured section displays only genuinely featured items
        expect(find.text('عرض مميز حقيقي'), findsOneWidget);
        expect(find.text('منتج عادي غير مميز'), findsNothing);

        // Most Requested Services & Offers display their distinct real items
        expect(find.text('خدمة صيانة تكييف'), findsOneWidget);
        expect(find.text('غسالة أوتوماتيك الأكثر طلباً'), findsOneWidget);

        // No hardcoded fake ratings or +115 reviewer count on MainHubPopularCard
        expect(find.byType(MainHubPopularCard), findsOneWidget);
        expect(find.text('4.9'), findsNothing);
        expect(find.text('+115'), findsNothing);
      },
    );
  });
}
