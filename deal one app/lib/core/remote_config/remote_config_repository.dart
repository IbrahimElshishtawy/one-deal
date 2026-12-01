import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/core/remote_config/remote_app_config.dart';
import 'package:market_space/core/storage/preferences_service.dart';

const String _kCachedConfigKey = 'deal_one_remote_config_payload_v1';
const String _kCachedEtagKey = 'deal_one_remote_config_etag_v1';
const String _kCachedFetchedAtKey = 'deal_one_remote_config_fetched_at_v1';

class RemoteConfigRepository {
  final ApiClient apiClient;
  final PreferencesService preferencesService;

  RemoteConfigRepository({
    required this.apiClient,
    required this.preferencesService,
  });

  Future<RemoteAppConfig> loadCachedConfig() async {
    try {
      final raw = await preferencesService.getString(_kCachedConfigKey);
      if (raw == null || raw.isEmpty) {
        return RemoteAppConfig.safeDefaults();
      }
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return RemoteAppConfig.fromJson(decoded);
      }
    } catch (_) {
      // Corrupted cache must never crash the app
    }
    return RemoteAppConfig.safeDefaults();
  }

  Future<DateTime?> getLastFetchedAt() async {
    final ms = await preferencesService.getInt(_kCachedFetchedAtKey);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Future<RemoteAppConfig> fetchAndCache({
    String? accountType,
    String? sellerStatus,
  }) async {
    final cached = await loadCachedConfig();
    final cachedEtag = await preferencesService.getString(_kCachedEtagKey);

    String appVersion = '1.0.0';
    try {
      final info = await PackageInfo.fromPlatform();
      appVersion = info.version;
    } catch (_) {
      // Fallback in unit tests or unsupported platforms
    }

    final platform = Platform.isIOS ? 'ios' : 'android';
    final headers = <String, dynamic>{
      'X-App-Version': appVersion,
      'X-Platform': platform,
      'X-Account-Type': ?accountType,
      'X-Seller-Status': ?sellerStatus,
      if (cachedEtag != null && cachedEtag.isNotEmpty)
        'If-None-Match': '"$cachedEtag"',
    };

    try {
      final response = await apiClient.get(
        ApiEndpoints.appConfig,
        options: Options(
          headers: headers,
          validateStatus: (status) =>
              status != null && (status == 200 || status == 304),
        ),
      );

      if (response.statusCode == 304) {
        await preferencesService.setInt(
          _kCachedFetchedAtKey,
          DateTime.now().millisecondsSinceEpoch,
        );
        return cached;
      }

      final body = response.data;
      Map<String, dynamic>? payload;
      if (body is Map<String, dynamic>) {
        payload = body['data'] is Map<String, dynamic>
            ? body['data'] as Map<String, dynamic>
            : body;
      }

      if (payload != null) {
        final parsed = RemoteAppConfig.fromJson(payload);
        await preferencesService.setString(
          _kCachedConfigKey,
          jsonEncode(payload),
        );
        if (parsed.etag.isNotEmpty) {
          await preferencesService.setString(_kCachedEtagKey, parsed.etag);
        }
        await preferencesService.setInt(
          _kCachedFetchedAtKey,
          DateTime.now().millisecondsSinceEpoch,
        );
        return parsed;
      }
    } catch (_) {
      // Offline or transient error: safely return last valid cached config
    }

    return cached;
  }
}
