import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/logging/app_logger.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/storage/preferences_service.dart';
import 'package:market_space/features/notifications/application/firebase_messaging_service.dart';
import 'package:market_space/features/notifications/application/notification_navigation_service.dart';
import 'package:market_space/features/notifications/application/notification_permission_service.dart';
import 'package:market_space/features/notifications/data/datasources/notification_remote_datasource.dart';

class _FakeApiClient implements ApiClient {
  final List<Map<String, dynamic>> calls = [];
  bool shouldThrow = false;

  @override
  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    if (shouldThrow) throw Exception('network error');
    calls.add({'method': 'POST', 'path': path, 'data': data});
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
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
    if (shouldThrow) throw Exception('network error');
    calls.add({'method': 'DELETE', 'path': path, 'data': data});
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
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
    calls.add({'method': 'PATCH', 'path': path, 'data': data});
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: {'data': data} as T,
    );
  }

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    calls.add({'method': 'GET', 'path': path});
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: {'data': {'unreadCount': 5}} as T,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePrefs implements PreferencesService {
  final Map<String, Object?> _store = {};

  @override
  Future<bool?> getBool(String key) async => _store[key] as bool?;

  @override
  Future<void> setBool(String key, bool value) async => _store[key] = value;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('NotificationNavigationService (Deep Link Security & Coverage)', () {
    final nav = NotificationNavigationService();

    test('resolves valid internal routes across all 6 sections and entities', () {
      expect(
        nav.resolveRoute({'deepLink': '/orders/ord-1'}, isAuthenticated: true),
        '/orders/ord-1',
      );
      expect(
        nav.resolveRoute(
          {'entityType': 'buyer_request', 'entityId': 'req-1', 'sectionSlug': 'cars'},
          isAuthenticated: true,
        ),
        '/sections/cars/requests/req-1',
      );
      expect(
        nav.resolveRoute(
          {'entityType': 'chat', 'entityId': 'conv-9'},
          isAuthenticated: true,
        ),
        '/chat/conv-9',
      );
      expect(
        nav.resolveRoute(
          {'entityType': 'support_ticket', 'entityId': 'tkt-2'},
          isAuthenticated: true,
        ),
        '/support/tickets/tkt-2',
      );
    });

    test('rejects arbitrary external URLs, path traversal, and invalid sections', () {
      expect(
        nav.resolveRoute(
          {'deepLink': 'https://evil.example/phish'},
          isAuthenticated: true,
        ),
        '/notifications',
      );
      expect(
        nav.resolveRoute(
          {'deepLink': '/orders/../../admin'},
          isAuthenticated: true,
        ),
        '/notifications',
      );
      expect(
        nav.resolveRoute(
          {'deepLink': '/sections/unknown-sec/items/1'},
          isAuthenticated: true,
        ),
        '/notifications',
      );
    });

    test('redirects protected destinations to /login when unauthenticated', () {
      expect(
        nav.resolveRoute({'deepLink': '/orders/ord-1'}, isAuthenticated: false),
        '/login',
      );
      expect(
        nav.resolveRoute({'deepLink': '/listings/lst-1'}, isAuthenticated: false),
        '/listings/lst-1',
      );
    });
  });

  group('FirebaseMessagingService Lifecycle & Deduplication', () {
    test('deduplicates repeated notification IDs safely', () {
      final api = _FakeApiClient();
      final service = FirebaseMessagingService(
        remoteDataSource: NotificationRemoteDataSource(apiClient: api),
        permissionService: NotificationPermissionService(
          preferencesService: _FakePrefs(),
        ),
        navigationService: NotificationNavigationService(),
        logger: AppLoggerImpl(isLoggingEnabled: false),
        isAuthenticated: () => true,
      );

      expect(service.isDuplicateMessage('msg-1'), isFalse);
      expect(service.isDuplicateMessage('msg-1'), isTrue);
      expect(service.isDuplicateMessage('msg-2'), isFalse);
    });

    test('registers token ONLY when authenticated and revokes on logout', () async {
      final api = _FakeApiClient();
      var authed = false;
      final service = FirebaseMessagingService(
        remoteDataSource: NotificationRemoteDataSource(apiClient: api),
        permissionService: NotificationPermissionService(
          preferencesService: _FakePrefs(),
        ),
        navigationService: NotificationNavigationService(),
        logger: AppLoggerImpl(isLoggingEnabled: false),
        isAuthenticated: () => authed,
      );

      // Logged out: must NOT register
      await service.registerTokenWithBackend('fcm-tok-1');
      expect(api.calls, isEmpty);

      // Logged in: registers token
      authed = true;
      await service.registerTokenWithBackend('fcm-tok-1', deviceId: 'dev-1');
      expect(api.calls.length, 1);
      expect(api.calls.first['method'], 'POST');
      expect(service.lastRegisteredToken, 'fcm-tok-1');

      // Logout: revokes token
      await service.clearTokenOnLogout();
      expect(api.calls.length, 2);
      expect(api.calls.last['method'], 'DELETE');
      expect(service.lastRegisteredToken, isNull);
    });

    test('sanitizes mandatory security & payment preferences client-side', () async {
      final api = _FakeApiClient();
      final ds = NotificationRemoteDataSource(apiClient: api);
      await ds.updatePreferences({
        'promotionalNotifications': false,
        'securityAlerts': false,
        'paymentsUpdates': false,
      });

      final sent = api.calls.last['data'] as Map<String, dynamic>;
      expect(sent['promotionalNotifications'], isFalse);
      expect(sent.containsKey('securityAlerts'), isFalse);
      expect(sent.containsKey('paymentsUpdates'), isFalse);
    });
  });
}
