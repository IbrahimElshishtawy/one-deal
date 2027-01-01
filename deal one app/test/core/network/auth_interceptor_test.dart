import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:market_space/core/network/api_headers.dart';
import 'package:market_space/core/network/interceptors/auth_interceptor.dart';
import 'package:market_space/core/security/token_provider.dart';

class _MemoryTokenProvider implements TokenProvider {
  String? accessToken = 'access-token';
  String? refreshToken = 'refresh-token';
  int clearCount = 0;

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<bool> hasValidToken() async => accessToken?.isNotEmpty ?? false;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }

  @override
  Future<void> clearTokens() async {
    clearCount++;
    accessToken = null;
    refreshToken = null;
  }
}

class _UnauthorizedAdapter implements HttpClientAdapter {
  int requestCount = 0;
  Map<String, dynamic>? requestHeaders;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requestCount++;
    requestHeaders = options.headers;
    return ResponseBody.fromString(
      '{"message":"Unauthorized"}',
      401,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('AuthInterceptor trusted origin', () {
    test(
      'does not attach tokens or refresh on an untrusted-origin 401',
      () async {
        final tokens = _MemoryTokenProvider();
        final adapter = _UnauthorizedAdapter();
        final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api/v1'))
          ..httpClientAdapter = adapter;
        dio.interceptors.add(
          AuthInterceptor(
            dio: dio,
            tokenProvider: tokens,
            trustedOrigin: 'https://api.example.test/api/v1',
          ),
        );

        await expectLater(
          dio.get<void>('https://cdn.example.test/image'),
          throwsA(isA<DioException>()),
        );

        expect(adapter.requestCount, 1);
        expect(adapter.requestHeaders?[ApiHeaders.authorization], isNull);
        expect(tokens.clearCount, 0);
        expect(tokens.refreshToken, 'refresh-token');
      },
    );

    test(
      'does not attach tokens to the trusted host on a different port',
      () async {
        final tokens = _MemoryTokenProvider();
        final adapter = _UnauthorizedAdapter();
        final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test/api/v1'))
          ..httpClientAdapter = adapter;
        dio.interceptors.add(
          AuthInterceptor(
            dio: dio,
            tokenProvider: tokens,
            trustedOrigin: 'https://api.example.test/api/v1',
          ),
        );

        await expectLater(
          dio.get<void>('https://api.example.test:8443/private'),
          throwsA(isA<DioException>()),
        );

        expect(adapter.requestCount, 1);
        expect(adapter.requestHeaders?[ApiHeaders.authorization], isNull);
        expect(tokens.clearCount, 0);
      },
    );
  });
}
