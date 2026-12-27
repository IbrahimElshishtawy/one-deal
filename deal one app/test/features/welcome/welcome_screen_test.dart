import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/interceptors/auth_interceptor.dart';
import 'package:market_space/core/security/token_provider.dart';
import 'package:market_space/core/storage/preferences_service.dart';
import 'package:market_space/features/welcome/application/providers/welcome_screen_providers.dart';
import 'package:market_space/features/welcome/data/repositories/welcome_screen_repository.dart';
import 'package:market_space/features/welcome/domain/entities/welcome_screen_config.dart';
import 'package:market_space/features/welcome/presentation/pages/welcome_screen_page.dart';

class _InMemoryPrefs implements PreferencesService {
  final Map<String, Object> _store = {};

  @override
  Future<void> clear() async => _store.clear();

  @override
  Future<bool?> getBool(String key) async => _store[key] as bool?;

  @override
  Future<int?> getInt(String key) async => _store[key] as int?;

  @override
  Future<String?> getString(String key) async => _store[key] as String?;

  @override
  Future<double?> getDouble(String key) async => _store[key] as double?;

  @override
  Future<void> setDouble(String key, double value) async => _store[key] = value;

  @override
  Future<void> remove(String key) async => _store.remove(key);

  @override
  Future<void> setBool(String key, bool value) async => _store[key] = value;

  @override
  Future<void> setInt(String key, int value) async => _store[key] = value;

  @override
  Future<void> setString(String key, String value) async => _store[key] = value;
}

class _FakeApiClient implements ApiClient {
  Future<Response<dynamic>> Function(
    String path,
    Map<String, dynamic>? queryParameters,
    Options? options,
  )
  onGet;

  _FakeApiClient(this.onGet);

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    final res = await onGet(path, queryParameters, options);
    return Response<T>(
      data: res.data as T,
      statusCode: res.statusCode,
      requestOptions: res.requestOptions,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InMemoryTokenProvider implements TokenProvider {
  String? access;
  String? refresh;
  bool cleared = false;

  _InMemoryTokenProvider({this.access, this.refresh});

  @override
  Future<void> clearTokens() async {
    access = null;
    refresh = null;
    cleared = true;
  }

  @override
  Future<String?> getAccessToken() async => access;

  @override
  Future<String?> getRefreshToken() async => refresh;

  @override
  Future<bool> hasValidToken() async => access != null && access!.isNotEmpty;

  @override
  Future<void> saveTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    access = accessToken;
    if (refreshToken != null) refresh = refreshToken;
  }
}

class _FakeHttpAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;
  _FakeHttpAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonBody(Map<String, dynamic> body, int statusCode) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

final Map<String, dynamic> _samplePayload = {
  'success': true,
  'data': {
    'screenId': 'scr-1',
    'slug': 'default',
    'tenantId': null,
    'version': 2,
    'etag': 'etag-v2',
    'publishedAt': '2026-12-14T12:00:00.000Z',
    'components': [
      {
        'id': 'c-1',
        'stableKey': 'welcome-header',
        'type': 'HEADER',
        'sortOrder': 0,
        'isEnabled': true,
        'isVisible': true,
        'titleEn': 'Deal One Header',
        'titleAr': 'ديل ون',
        'ctaLabelEn': 'Skip',
        'navigationTarget': '/',
        'navigationType': 'route',
        'styleConfig': {},
        'contentConfig': {'showLogo': true, 'showSkip': true},
        'media': [],
      },
      {
        'id': 'c-2',
        'stableKey': 'welcome-hero',
        'type': 'HERO_BANNER',
        'sortOrder': 1,
        'isEnabled': true,
        'isVisible': true,
        'titleEn': 'Discover Verified Deals',
        'subtitleEn': 'Properties, cars, and services',
        'ctaLabelEn': 'Explore',
        'navigationTarget': '/',
        'navigationType': 'route',
        'styleConfig': {},
        'contentConfig': {},
        'media': [
          {
            'id': 'm-1',
            'slot': 'primary',
            'url': 'https://example.invalid/missing.png',
            'sortOrder': 0,
          },
        ],
      },
      {
        'id': 'c-3',
        'stableKey': 'future-unknown-widget',
        'type': 'FUTURE_WIDGET_V99',
        'sortOrder': 2,
        'isEnabled': true,
        'isVisible': true,
        'titleEn': 'Should not crash',
        'styleConfig': {},
        'contentConfig': {},
        'media': [],
      },
      {
        'id': 'c-4',
        'stableKey': 'welcome-cta',
        'type': 'CTA_BUTTONS',
        'sortOrder': 3,
        'isEnabled': true,
        'isVisible': true,
        'titleEn': 'Get Started',
        'styleConfig': {},
        'contentConfig': {
          'showRegister': true,
          'registerLabelEn': 'Create Account',
          'showLogin': true,
          'loginLabelEn': 'Sign In',
          'showGuest': true,
          'guestLabelEn': 'Browse as Guest',
        },
        'media': [],
      },
    ],
  },
};

void main() {
  group('WelcomeScreenRepository (public fetch, ETag 304, offline cache)', () {
    test('fetches published screen publicly and caches it locally', () async {
      final prefs = _InMemoryPrefs();
      final client = _FakeApiClient((path, params, options) async {
        expect(path, '/welcome-screen');
        return Response(
          data: _samplePayload,
          statusCode: 200,
          requestOptions: RequestOptions(path: path),
        );
      });

      final repo = WelcomeScreenRepository(apiClient: client, prefs: prefs);
      final config = await repo.fetchPublished();

      expect(config.version, 2);
      expect(config.etag, 'etag-v2');
      expect(config.isFromCache, false);
      expect(config.components.length, 4);
      expect(config.components[2].type, WelcomeComponentType.unknown);

      // Verify cached version exists
      final cached = await repo.loadCached();
      expect(cached, isNotNull);
      expect(cached!.etag, 'etag-v2');
    });

    test('sends If-None-Match ETag and returns cached config on 304', () async {
      final prefs = _InMemoryPrefs();
      var callCount = 0;
      String? seenIfNoneMatch;

      final client = _FakeApiClient((path, params, options) async {
        callCount++;
        seenIfNoneMatch = options?.headers?['If-None-Match']?.toString();
        if (callCount == 1) {
          return Response(
            data: _samplePayload,
            statusCode: 200,
            requestOptions: RequestOptions(path: path),
          );
        }
        return Response(
          data: null,
          statusCode: 304,
          requestOptions: RequestOptions(path: path),
        );
      });

      final repo = WelcomeScreenRepository(apiClient: client, prefs: prefs);
      await repo.fetchPublished();
      final second = await repo.fetchPublished();

      expect(seenIfNoneMatch, '"etag-v2"');
      expect(second.isFromCache, true);
      expect(second.version, 2);
    });

    test('falls back to cached published config when offline', () async {
      final prefs = _InMemoryPrefs();
      var fail = false;
      final client = _FakeApiClient((path, params, options) async {
        if (fail) throw Exception('SocketException: offline');
        return Response(
          data: _samplePayload,
          statusCode: 200,
          requestOptions: RequestOptions(path: path),
        );
      });

      final repo = WelcomeScreenRepository(apiClient: client, prefs: prefs);
      await repo.fetchPublished();

      fail = true;
      final offlineConfig = await repo.fetchPublished();
      expect(offlineConfig.isFromCache, true);
      expect(offlineConfig.components.length, 4);
    });
  });

  group('WelcomeScreenPage widget tests', () {
    testWidgets(
      'renders independent components, skips unknown types, and handles missing images',
      (tester) async {
        final config = WelcomeScreenConfig.fromJson(
          _samplePayload['data'] as Map<String, dynamic>,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              welcomeScreenProvider.overrideWith(
                () => _StubWelcomeNotifier(config),
              ),
            ],
            child: const MaterialApp(home: WelcomeScreenPage()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Deal One Header'), findsOneWidget);
        expect(find.text('Discover Verified Deals'), findsOneWidget);
        expect(find.text('Create Account'), findsOneWidget);
        expect(find.text('Sign In'), findsOneWidget);
        expect(find.text('Browse as Guest'), findsOneWidget);
        // Unknown component is gracefully omitted
        expect(find.text('Should not crash'), findsNothing);
      },
    );

    testWidgets('renders error state with retry button on failure', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            welcomeScreenProvider.overrideWith(
              () => _ErrorWelcomeNotifier(),
            ),
          ],
          child: const MaterialApp(home: WelcomeScreenPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('welcome_error_state')), findsOneWidget);
      expect(find.byKey(const Key('welcome_retry_button')), findsOneWidget);
    });

    testWidgets(
      'does not render hardcoded fallback copy when backend fields are omitted',
      (tester) async {
        final minimalConfig = WelcomeScreenConfig.fromJson({
          'screenId': 'scr-min',
          'slug': 'default',
          'version': 1,
          'etag': 'etag-min',
          'components': [
            {
              'id': 'c-h',
              'stableKey': 'welcome-header',
              'type': 'HEADER',
              'sortOrder': 0,
              'isEnabled': true,
              'isVisible': true,
              'styleConfig': {},
              'contentConfig': {'showLogo': true, 'showSkip': true},
              'media': [],
            },
            {
              'id': 'c-cta',
              'stableKey': 'welcome-cta',
              'type': 'CTA_BUTTONS',
              'sortOrder': 1,
              'isEnabled': true,
              'isVisible': true,
              'styleConfig': {},
              'contentConfig': {
                'showRegister': true,
                'showLogin': true,
                'showGuest': true,
              },
              'media': [],
            },
            {
              'id': 'c-f',
              'stableKey': 'welcome-footer',
              'type': 'FOOTER',
              'sortOrder': 2,
              'isEnabled': true,
              'isVisible': true,
              'styleConfig': {},
              'contentConfig': {},
              'media': [],
            },
          ],
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              welcomeScreenProvider.overrideWith(
                () => _StubWelcomeNotifier(minimalConfig),
              ),
            ],
            child: const MaterialApp(home: WelcomeScreenPage()),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Deal One'), findsNothing);
        expect(find.text('D1'), findsNothing);
        expect(find.text('© Deal One'), findsNothing);
        expect(find.text('Create Account'), findsNothing);
        expect(find.text('Sign In'), findsNothing);
        expect(find.text('Browse as Guest'), findsNothing);
      },
    );
  });

  group('AuthInterceptor single-flight refresh & revocation', () {
    test(
      'deduplicates concurrent 401 requests into a single refresh call and retries once',
      () async {
        final tokenProvider = _InMemoryTokenProvider(
          access: 'expired-token',
          refresh: 'valid-refresh',
        );
        var refreshCalls = 0;

        final dio = Dio(BaseOptions(baseUrl: 'https://api.dealone.eg/api/v1'));
        dio.httpClientAdapter = _FakeHttpAdapter((options) async {
          if (options.path.endsWith('/auth/refresh')) {
            refreshCalls++;
            await Future<void>.delayed(const Duration(milliseconds: 20));
            return _jsonBody({
              'data': {
                'tokens': {
                  'accessToken': 'fresh-token',
                  'refreshToken': 'fresh-refresh',
                },
              },
            }, 200);
          }

          final authHeader = options.headers['Authorization']?.toString();
          if (authHeader == 'Bearer fresh-token') {
            return _jsonBody({'ok': true, 'path': options.path}, 200);
          }
          return _jsonBody({'error': 'Unauthorized'}, 401);
        });

        dio.interceptors.add(
          AuthInterceptor(
            tokenProvider: tokenProvider,
            dio: dio,
            trustedOrigin: 'https://api.dealone.eg/api/v1',
          ),
        );

        final results = await Future.wait([
          dio.get('/users/me'),
          dio.get('/users/me/settings'),
          dio.get('/favorites'),
        ]);

        expect(refreshCalls, 1);
        expect(results.every((r) => r.statusCode == 200), isTrue);
        expect(await tokenProvider.getAccessToken(), 'fresh-token');
      },
    );

    test(
      'clears tokens and invokes onSessionExpired when refresh token is revoked',
      () async {
        final tokenProvider = _InMemoryTokenProvider(
          access: 'expired-token',
          refresh: 'revoked-refresh',
        );
        var sessionExpiredCalled = false;

        final dio = Dio(BaseOptions(baseUrl: 'https://api.dealone.eg/api/v1'));
        dio.httpClientAdapter = _FakeHttpAdapter((options) async {
          if (options.path.endsWith('/auth/refresh')) {
            return _jsonBody({'error': 'Refresh revoked'}, 401);
          }
          return _jsonBody({'error': 'Unauthorized'}, 401);
        });

        dio.interceptors.add(
          AuthInterceptor(
            tokenProvider: tokenProvider,
            dio: dio,
            trustedOrigin: 'https://api.dealone.eg/api/v1',
            onSessionExpired: () => sessionExpiredCalled = true,
          ),
        );

        await expectLater(dio.get('/users/me'), throwsA(isA<DioException>()));
        expect(sessionExpiredCalled, isTrue);
        expect(tokenProvider.cleared, isTrue);
      },
    );
  });
}

class _StubWelcomeNotifier extends WelcomeScreenNotifier {
  final WelcomeScreenConfig _config;
  _StubWelcomeNotifier(this._config);

  @override
  Future<WelcomeScreenConfig> build() async => _config;
}

class _ErrorWelcomeNotifier extends WelcomeScreenNotifier {
  @override
  Future<WelcomeScreenConfig> build() async {
    throw Exception('Network error');
  }
}
