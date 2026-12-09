import 'dart:convert';

import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/core/storage/preferences_service.dart';
import 'package:market_space/features/main_hub/domain/entities/home_cms_config.dart';

const String _kHomeCmsCacheKey = 'deal_one_home_cms_config_v1';

class HomeCmsRepository {
  final ApiClient _apiClient;
  final PreferencesService _prefs;

  HomeCmsRepository(this._apiClient, this._prefs);

  Future<HomeCmsConfigModel?> loadCached() async {
    final raw = await _prefs.getString(_kHomeCmsCacheKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final cfg = HomeCmsConfigModel.fromJson(decoded);
        return cfg.widgets.isNotEmpty ? cfg : null;
      }
    } catch (_) {}
    return null;
  }

  Future<HomeCmsConfigModel> fetchPublishedConfig({
    bool forceRefresh = false,
  }) async {
    try {
      final res = await _apiClient.get<dynamic>(ApiEndpoints.homeConfig);
      final raw = res.data;
      Map<String, dynamic>? payload;
      if (raw is Map<String, dynamic>) {
        payload = raw['data'] is Map<String, dynamic>
            ? raw['data'] as Map<String, dynamic>
            : raw;
      }
      if (payload != null) {
        final config = HomeCmsConfigModel.fromJson(payload);
        if (config.widgets.isNotEmpty) {
          await _prefs.setString(
            _kHomeCmsCacheKey,
            jsonEncode(config.toJson()),
          );
          return config;
        }
      }
    } catch (_) {
      // Graceful fallback to cached or default config when offline
    }
    return (await loadCached()) ?? HomeCmsConfigModel.fallbackDefault();
  }
}
