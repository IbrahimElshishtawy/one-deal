import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/auth/domain/entities/onboarding_config.dart';

const String _kOnboardingCacheKey = 'deal_one_onboarding_published_v1';

class OnboardingRemoteRepository {
  final Dio _dio;
  final SharedPreferences? _prefs;

  OnboardingRemoteRepository(this._dio, this._prefs);

  Future<RemoteOnboardingConfig?> loadCached() async {
    final raw = _prefs?.getString(_kOnboardingCacheKey);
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
      final res = await _dio.get<dynamic>(ApiEndpoints.onboardingPublished);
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
          await _prefs?.setString(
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
    final dio = ref.watch(dioProvider);
    final prefs = ref.watch(sharedPreferencesProvider);
    return OnboardingRemoteRepository(dio, prefs);
  },
);

final publishedOnboardingProvider = FutureProvider<RemoteOnboardingConfig?>(
  (ref) async {
    final repo = ref.watch(onboardingRemoteRepositoryProvider);
    return repo.fetchPublished();
  },
);
