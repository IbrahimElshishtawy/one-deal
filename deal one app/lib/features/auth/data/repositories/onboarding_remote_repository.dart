import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/storage/preferences_service.dart';
import 'package:market_space/features/auth/domain/entities/onboarding_config.dart';

const String _kOnboardingCacheKey = 'deal_one_onboarding_published_v1';

class OnboardingRemoteRepository {
  final ApiClient _apiClient;
  final PreferencesService _prefs;

  OnboardingRemoteRepository(this._apiClient, this._prefs);

  Future<RemoteOnboardingConfig?> loadCached() async {
    final raw = await _prefs.getString(_kOnboardingCacheKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final cfg = RemoteOnboardingConfig.fromJson(decoded);
        return cfg.slides.isNotEmpty ? cfg : null;
      }
    } catch (_) {}
    return null;
  }

  Future<RemoteOnboardingConfig?> fetchPublished() async {
    try {
      final res = await _apiClient.get<dynamic>(ApiEndpoints.onboardingPublished);
      final raw = res.data;
      Map<String, dynamic>? payload;
      if (raw is Map<String, dynamic>) {
        if (raw['data'] is Map<String, dynamic>) {
          payload = raw['data'] as Map<String, dynamic>;
        } else {
          payload = raw;
        }
      }
      if (payload != null) {
        final config = RemoteOnboardingConfig.fromJson(payload);
        if (config.slides.isNotEmpty) {
          await _prefs.setString(
            _kOnboardingCacheKey,
            jsonEncode(config.toJson()),
          );
          return config;
        }
      }
    } catch (_) {
      // Fall back silently to cached onboarding content when offline
    }
    return loadCached();
  }
}

final onboardingRemoteRepositoryProvider = Provider<OnboardingRemoteRepository>(
  (ref) {
    final apiClient = ref.watch(apiClientProvider);
    final prefs = ref.watch(preferencesServiceProvider);
    return OnboardingRemoteRepository(apiClient, prefs);
  },
);

final publishedOnboardingProvider = FutureProvider<RemoteOnboardingConfig?>(
  (ref) async {
    final repo = ref.watch(onboardingRemoteRepositoryProvider);
    return repo.fetchPublished();
  },
);
