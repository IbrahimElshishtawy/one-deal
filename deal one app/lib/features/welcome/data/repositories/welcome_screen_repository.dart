import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/core/storage/preferences_service.dart';
import 'package:market_space/features/welcome/domain/entities/welcome_screen_config.dart';

const String _kWelcomeCachePrefix = 'deal_one_welcome_published_v1:';

class WelcomeScreenRepository {
  final ApiClient apiClient;
  final PreferencesService prefs;

  WelcomeScreenRepository({
    required this.apiClient,
    required this.prefs,
  });

  String _cacheKey(String slug, String? tenantId) =>
      '$_kWelcomeCachePrefix${tenantId ?? 'global'}:$slug';

  Future<WelcomeScreenConfig?> loadCached({
    String slug = 'default',
    String? tenantId,
  }) async {
    final raw = await prefs.getString(_cacheKey(slug, tenantId));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return WelcomeScreenConfig.fromJson(decoded, isFromCache: true);
      }
    } catch (_) {
      // Ignore corrupt cache payload
    }
    return null;
  }

  Future<WelcomeScreenConfig> fetchPublished({
    String slug = 'default',
    String? tenantId,
    bool forceRefresh = false,
  }) async {
    final cached = await loadCached(slug: slug, tenantId: tenantId);
    final queryParams = <String, dynamic>{
      if (slug != 'default') 'slug': slug,
      if (tenantId != null && tenantId.isNotEmpty) 'tenantId': tenantId,
    };

    try {
      final headers = <String, dynamic>{};
      if (!forceRefresh && cached != null && cached.etag.isNotEmpty) {
        headers['If-None-Match'] = '"${cached.etag}"';
      }

      final response = await apiClient.get<dynamic>(
        ApiEndpoints.welcomeScreen,
        queryParameters: queryParams.isEmpty ? null : queryParams,
        options: Options(
          headers: headers.isEmpty ? null : headers,
          validateStatus: (status) =>
              status != null && (status >= 200 && status < 300 || status == 304),
        ),
      );

      if (response.statusCode == 304 && cached != null) {
        return cached;
      }

      final payload = _unwrapMap(response.data);
      if (payload != null) {
        final fresh = WelcomeScreenConfig.fromJson(payload, isFromCache: false);
        await prefs.setString(
          _cacheKey(slug, tenantId),
          jsonEncode(fresh.toJson()),
        );
        return fresh;
      }
    } catch (_) {
      if (cached != null) {
        return cached;
      }
      rethrow;
    }

    if (cached != null) return cached;
    return const WelcomeScreenConfig(
      screenId: '',
      slug: 'default',
      version: 0,
      etag: '',
      components: [],
    );
  }

  Future<WelcomeComponent?> fetchComponent(
    String componentIdOrKey, {
    String slug = 'default',
    String? tenantId,
  }) async {
    final queryParams = <String, dynamic>{
      if (slug != 'default') 'slug': slug,
      if (tenantId != null && tenantId.isNotEmpty) 'tenantId': tenantId,
    };
    final response = await apiClient.get<dynamic>(
      ApiEndpoints.welcomeScreenComponent(componentIdOrKey),
      queryParameters: queryParams.isEmpty ? null : queryParams,
    );
    final payload = _unwrapMap(response.data);
    if (payload == null) return null;
    return WelcomeComponent.fromJson(payload);
  }

  Map<String, dynamic>? _unwrapMap(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      if (raw['data'] is Map<String, dynamic>) {
        return raw['data'] as Map<String, dynamic>;
      }
      if (raw['data'] is Map) {
        return Map<String, dynamic>.from(raw['data'] as Map);
      }
      return raw;
    }
    if (raw is Map) {
      final converted = Map<String, dynamic>.from(raw);
      if (converted['data'] is Map) {
        return Map<String, dynamic>.from(converted['data'] as Map);
      }
      return converted;
    }
    return null;
  }
}
