import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:market_space/core/media/image_variant_url_builder.dart';

class RetryInterceptor extends Interceptor {
  final Dio dio;
  final int maxRetries;
  final Duration retryDelay;
  final Duration maxRetryDelay;
  final Future<void> Function(Duration)? delayFn;

  RetryInterceptor({
    required this.dio,
    this.maxRetries = 2,
    this.retryDelay = const Duration(milliseconds: 600),
    this.maxRetryDelay = const Duration(seconds: 8),
    this.delayFn,
  });

  /// Determines whether an HTTP status code represents a transient failure
  /// that is safe to retry for idempotent requests. Never retries permanent 4xx.
  static bool isRetryableStatusCode(int? statusCode) {
    if (statusCode == null) return false;
    return statusCode == 408 ||
        statusCode == 429 ||
        statusCode == 502 ||
        statusCode == 503 ||
        statusCode == 504;
  }

  /// Computes exponential backoff duration capped at [maxRetryDelay] with
  /// bounded jitter to prevent thundering-herd retries.
  Duration computeBackoff(int attempt) {
    final multiplier = math.pow(2, attempt).toInt();
    final baseMs = retryDelay.inMilliseconds * multiplier;
    final cappedMs = math.min(baseMs, maxRetryDelay.inMilliseconds);
    final jitterMs = (cappedMs * 0.15).round();
    final delta = jitterMs > 0 ? (attempt * 37) % jitterMs : 0;
    return Duration(milliseconds: cappedMs + delta);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final requestOptions = err.requestOptions;
    final isIdempotentMethod =
        requestOptions.method.toUpperCase() == 'GET' ||
        requestOptions.method.toUpperCase() == 'HEAD';

    final statusCode = err.response?.statusCode;
    final isTransientError =
        err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError ||
        (err.type == DioExceptionType.badResponse &&
            isRetryableStatusCode(statusCode));

    // Never retry permanent client errors (400, 401, 403, 404, 422, etc.).
    final isPermanentClientError =
        statusCode != null &&
        statusCode >= 400 &&
        statusCode < 500 &&
        !isRetryableStatusCode(statusCode);

    // Android Emulator automatic bridge fallback:
    // If localhost/127.0.0.1 refuses connection (when adb reverse is not set),
    // transparently switch to 10.0.2.2 (host loopback on Android Emulator) and retry immediately.
    if (err.type == DioExceptionType.connectionError &&
        requestOptions.extra['emulator_host_fallback_tried'] != true) {
      final base = requestOptions.baseUrl;
      String? fallbackBase;
      if (base.contains('://localhost:')) {
        fallbackBase = base.replaceFirst('://localhost:', '://10.0.2.2:');
      } else if (base.contains('://127.0.0.1:')) {
        fallbackBase = base.replaceFirst('://127.0.0.1:', '://10.0.2.2:');
      } else if (base.contains('://10.0.2.2:')) {
        fallbackBase = base.replaceFirst('://10.0.2.2:', '://localhost:');
      }

      if (fallbackBase != null) {
        requestOptions.extra['emulator_host_fallback_tried'] = true;
        requestOptions.baseUrl = fallbackBase;
        dio.options.baseUrl = fallbackBase;
        ImageVariantUrlBuilder.configureBaseOrigin(fallbackBase);
        try {
          final response = await dio.fetch(requestOptions);
          return handler.resolve(response);
        } on DioException catch (fallbackErr) {
          err = fallbackErr;
        }
      }
    }

    final currentRetryCount = requestOptions.extra['retry_count'] as int? ?? 0;

    if (isIdempotentMethod &&
        isTransientError &&
        !isPermanentClientError &&
        currentRetryCount < maxRetries) {
      requestOptions.extra['retry_count'] = currentRetryCount + 1;
      final waitDuration = computeBackoff(currentRetryCount);
      if (delayFn != null) {
        await delayFn!(waitDuration);
      } else {
        await Future.delayed(waitDuration);
      }

      try {
        final response = await dio.fetch(requestOptions);
        return handler.resolve(response);
      } on DioException catch (retryError) {
        return handler.next(retryError);
      }
    }

    return handler.next(err);
  }
}
