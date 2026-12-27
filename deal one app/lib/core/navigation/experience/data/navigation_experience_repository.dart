import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:market_space/core/navigation/experience/domain/navigation_experience_models.dart';
import 'package:market_space/core/navigation/experience/engine/navigation_safe_defaults.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/storage/preferences_service.dart';

/// Repository responsible for fetching, caching, and reporting diagnostics
/// for the Navigation & App Experience System.
class NavigationExperienceRepository {
  static const String _cacheKey = 'nav_experience_config_cache_v1';
  static const String _etagKey = 'nav_experience_config_etag_v1';
  static const Duration _requestTimeout = Duration(seconds: 6);

  final ApiClient apiClient;
  final PreferencesService preferencesService;

  NavigationExperienceRepository({
    required this.apiClient,
    required this.preferencesService,
  });

  Future<NavigationExperienceConfig?> loadCachedConfig() async {
    try {
      final raw = await preferencesService.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return NavigationExperienceConfig.fromJson(decoded);
      }
    } catch (_) {
      // Corrupted cache is ignored; caller falls back to safe defaults.
    }
    return null;
  }

  Future<({NavigationExperienceConfig config, bool fromCache, bool notModified})>
      fetchConfig({
    String? sectionSlug,
    String? role,
    CancelToken? cancelToken,
  }) async {
    final cachedEtag = await preferencesService.getString(_etagKey);
    final query = <String, dynamic>{
      if (sectionSlug != null && sectionSlug.isNotEmpty) 'section': sectionSlug,
      if (role != null && role.isNotEmpty) 'role': role,
    };

    final response = await apiClient.get<dynamic>(
      '/navigation-experience/config',
      queryParameters: query.isEmpty ? null : query,
      cancelToken: cancelToken,
      options: Options(
        receiveTimeout: _requestTimeout,
        sendTimeout: _requestTimeout,
        headers: {
          if (cachedEtag != null && cachedEtag.isNotEmpty)
            'If-None-Match': cachedEtag,
        },
        validateStatus: (status) =>
            status != null && ((status >= 200 && status < 300) || status == 304),
      ),
    );

    if (response.statusCode == 304) {
      final cached = await loadCachedConfig();
      return (
        config: cached ?? NavigationSafeDefaults.build(),
        fromCache: true,
        notModified: true,
      );
    }

    final data = response.data;
    if (data is Map<String, dynamic>) {
      final parsed = NavigationExperienceConfig.fromJson(data);
      await preferencesService.setString(_cacheKey, jsonEncode(parsed.toJson()));
      if (parsed.etag.isNotEmpty) {
        await preferencesService.setString(_etagKey, '"${parsed.etag}"');
      }
      return (config: parsed, fromCache: false, notModified: false);
    }

    throw const FormatException('Invalid navigation experience payload');
  }

  /// Best-effort diagnostic event reporting (never throws or blocks UX).
  Future<void> reportDiagnostic(NavigationDiagnosticEvent event) async {
    try {
      await apiClient.post<dynamic>(
        '/navigation-experience/diagnostics',
        data: event.toJson(),
        options: Options(
          sendTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );
    } catch (_) {
      // Silently ignore telemetry failures so UX is never impacted.
    }
  }
}
