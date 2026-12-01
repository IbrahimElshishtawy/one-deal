import 'dart:convert';

import 'package:market_space/core/logging/app_logger.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/network/api_endpoints.dart';
import 'package:market_space/core/storage/preferences_service.dart';
import 'package:market_space/core/storage/storage_keys.dart';
import 'package:market_space/core/update/app_update_policy.dart';

class AppUpdateRepository {
  final ApiClient apiClient;
  final PreferencesService preferencesService;
  final AppLogger logger;

  static const Duration defaultSnoozeDuration = Duration(hours: 24);

  AppUpdateRepository({
    required this.apiClient,
    required this.preferencesService,
    required this.logger,
  });

  /// Fetches and validates the update policy from the backend.
  /// Caches the last valid policy locally on success.
  Future<AppUpdatePolicy> fetchPolicy({
    required String platform,
    required String version,
    required int buildNumber,
  }) async {
    final response = await apiClient.get<dynamic>(
      ApiEndpoints.appUpdatePolicy,
      queryParameters: {
        'platform': platform,
        'version': version,
        'buildNumber': buildNumber,
      },
    );

    final raw = response.data;
    Map<String, dynamic>? payload;
    if (raw is Map<String, dynamic>) {
      if (raw['data'] is Map<String, dynamic>) {
        payload = raw['data'] as Map<String, dynamic>;
      } else {
        payload = raw;
      }
    } else if (raw is Map) {
      final map = Map<String, dynamic>.from(raw);
      payload = map['data'] is Map
          ? Map<String, dynamic>.from(map['data'] as Map)
          : map;
    }

    if (payload == null) {
      throw const FormatException('Empty app update policy response');
    }

    final policy = AppUpdatePolicy.tryFromJson(payload);
    if (policy == null) {
      throw const FormatException('Invalid app update policy payload');
    }

    await cachePolicy(policy);
    return policy;
  }

  Future<void> cachePolicy(AppUpdatePolicy policy) async {
    try {
      await preferencesService.setString(
        StorageKeys.cachedUpdatePolicy,
        jsonEncode(policy.toJson()),
      );
    } catch (e) {
      logger.warning('Failed to cache update policy: $e');
    }
  }

  Future<AppUpdatePolicy?> getCachedPolicy({String? expectedPlatform}) async {
    try {
      final raw = await preferencesService.getString(
        StorageKeys.cachedUpdatePolicy,
      );
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final policy = AppUpdatePolicy.tryFromJson(decoded);
      if (policy == null) return null;
      if (expectedPlatform != null && policy.platform != expectedPlatform) {
        return null;
      }
      return policy;
    } catch (e) {
      logger.warning('Ignoring corrupted cached update policy: $e');
      return null;
    }
  }

  /// Records that the user dismissed an optional update for [versionKey]
  /// (e.g. `1.2.0+12`).
  Future<void> saveSnooze(String versionKey, {DateTime? now}) async {
    final ts = (now ?? DateTime.now()).millisecondsSinceEpoch;
    await preferencesService.setString(
      StorageKeys.updateSnoozeVersion,
      versionKey,
    );
    await preferencesService.setInt(StorageKeys.updateSnoozeTimestamp, ts);
  }

  /// Returns `true` if the optional update prompt should be shown for [versionKey].
  Future<bool> shouldShowOptionalPrompt(
    String versionKey, {
    Duration snoozeDuration = defaultSnoozeDuration,
    DateTime? now,
  }) async {
    final snoozedVersion = await preferencesService.getString(
      StorageKeys.updateSnoozeVersion,
    );
    if (snoozedVersion != versionKey) {
      return true;
    }
    final snoozedAtMs = await preferencesService.getInt(
      StorageKeys.updateSnoozeTimestamp,
    );
    if (snoozedAtMs == null) return true;

    final elapsed = (now ?? DateTime.now()).difference(
      DateTime.fromMillisecondsSinceEpoch(snoozedAtMs),
    );
    return elapsed >= snoozeDuration;
  }
}
