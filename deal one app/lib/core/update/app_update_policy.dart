import 'package:flutter/foundation.dart';

/// Strict semantic version + build number representation.
@immutable
class AppVersion implements Comparable<AppVersion> {
  static final RegExp _semverRegex = RegExp(
    r'^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)$',
  );

  final int major;
  final int minor;
  final int patch;
  final int buildNumber;

  const AppVersion({
    required this.major,
    required this.minor,
    required this.patch,
    this.buildNumber = 1,
  });

  /// Parses `MAJOR.MINOR.PATCH` (and optionally `+BUILD` if [allowBuildSuffix] is true).
  /// Returns `null` for malformed version strings.
  static AppVersion? tryParse(
    String rawVersion, {
    int buildNumber = 1,
    bool allowBuildSuffix = false,
  }) {
    final trimmed = rawVersion.trim();
    if (trimmed.isEmpty || buildNumber < 1) return null;

    var versionPart = trimmed;
    var resolvedBuild = buildNumber;

    if (allowBuildSuffix && trimmed.contains('+')) {
      final parts = trimmed.split('+');
      if (parts.length != 2) return null;
      versionPart = parts[0];
      final parsedBuild = int.tryParse(parts[1]);
      if (parsedBuild == null || parsedBuild < 1) return null;
      resolvedBuild = parsedBuild;
    }

    final match = _semverRegex.firstMatch(versionPart);
    if (match == null) return null;

    return AppVersion(
      major: int.parse(match.group(1)!),
      minor: int.parse(match.group(2)!),
      patch: int.parse(match.group(3)!),
      buildNumber: resolvedBuild,
    );
  }

  String get semanticString => '$major.$minor.$patch';
  String get fullString => '$major.$minor.$patch+$buildNumber';

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);
    return buildNumber.compareTo(other.buildNumber);
  }

  @override
  bool operator ==(Object other) =>
      other is AppVersion &&
      major == other.major &&
      minor == other.minor &&
      patch == other.patch &&
      buildNumber == other.buildNumber;

  @override
  int get hashCode => Object.hash(major, minor, patch, buildNumber);

  @override
  String toString() => fullString;
}

/// Remotely configurable application update policy.
@immutable
class AppUpdatePolicy {
  final String platform;
  final String latestVersion;
  final String minimumRequiredVersion;
  final int latestBuildNumber;
  final int minimumRequiredBuildNumber;
  final bool forceUpdate;
  final bool updateEnabled;
  final String updateTitle;
  final String updateMessage;
  final String androidStoreUrl;
  final String iosStoreUrl;
  final String releaseNotes;
  final bool maintenanceMode;
  final String maintenanceMessage;
  final DateTime? updatedAt;

  const AppUpdatePolicy({
    required this.platform,
    required this.latestVersion,
    required this.minimumRequiredVersion,
    required this.latestBuildNumber,
    required this.minimumRequiredBuildNumber,
    required this.forceUpdate,
    required this.updateEnabled,
    required this.updateTitle,
    required this.updateMessage,
    required this.androidStoreUrl,
    required this.iosStoreUrl,
    required this.releaseNotes,
    required this.maintenanceMode,
    required this.maintenanceMessage,
    this.updatedAt,
  });

  String storeUrlForPlatform(String targetPlatform) {
    return targetPlatform == 'ios' ? iosStoreUrl : androidStoreUrl;
  }

  /// Validates and parses an untrusted JSON map into [AppUpdatePolicy].
  /// Returns `null` if the payload is malformed or fails security validation.
  static AppUpdatePolicy? tryFromJson(Map<String, dynamic> json) {
    final platform = json['platform']?.toString().trim().toLowerCase();
    if (platform != 'android' && platform != 'ios') {
      return null;
    }

    final latestVersion = json['latestVersion']?.toString().trim() ?? '';
    final minimumVersion =
        json['minimumRequiredVersion']?.toString().trim() ?? '';

    final latestBuild = _parsePositiveInt(json['latestBuildNumber']);
    final minBuild = _parsePositiveInt(json['minimumRequiredBuildNumber']);
    if (latestBuild == null || minBuild == null) {
      return null;
    }

    final parsedLatest = AppVersion.tryParse(
      latestVersion,
      buildNumber: latestBuild,
    );
    final parsedMinimum = AppVersion.tryParse(
      minimumVersion,
      buildNumber: minBuild,
    );
    if (parsedLatest == null || parsedMinimum == null) {
      return null;
    }

    // Reject inconsistent policies where latest < minimum.
    if (parsedLatest.compareTo(parsedMinimum) < 0) {
      return null;
    }

    final androidStoreUrl = json['androidStoreUrl']?.toString().trim() ?? '';
    final iosStoreUrl = json['iosStoreUrl']?.toString().trim() ?? '';
    if (!_isValidOptionalHttpsUrl(androidStoreUrl) ||
        !_isValidOptionalHttpsUrl(iosStoreUrl)) {
      return null;
    }

    final updateTitle = json['updateTitle']?.toString().trim() ?? '';
    final updateMessage = json['updateMessage']?.toString().trim() ?? '';
    if (updateTitle.isEmpty || updateMessage.isEmpty) {
      return null;
    }

    return AppUpdatePolicy(
      platform: platform!,
      latestVersion: latestVersion,
      minimumRequiredVersion: minimumVersion,
      latestBuildNumber: latestBuild,
      minimumRequiredBuildNumber: minBuild,
      forceUpdate: json['forceUpdate'] == true,
      updateEnabled: json['updateEnabled'] != false,
      updateTitle: updateTitle,
      updateMessage: updateMessage,
      androidStoreUrl: androidStoreUrl,
      iosStoreUrl: iosStoreUrl,
      releaseNotes: json['releaseNotes']?.toString().trim() ?? '',
      maintenanceMode: json['maintenanceMode'] == true,
      maintenanceMessage:
          json['maintenanceMessage']?.toString().trim().isNotEmpty == true
          ? json['maintenanceMessage'].toString().trim()
          : 'Deal One is currently undergoing scheduled maintenance. Please check back shortly.',
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'platform': platform,
    'latestVersion': latestVersion,
    'minimumRequiredVersion': minimumRequiredVersion,
    'latestBuildNumber': latestBuildNumber,
    'minimumRequiredBuildNumber': minimumRequiredBuildNumber,
    'forceUpdate': forceUpdate,
    'updateEnabled': updateEnabled,
    'updateTitle': updateTitle,
    'updateMessage': updateMessage,
    'androidStoreUrl': androidStoreUrl,
    'iosStoreUrl': iosStoreUrl,
    'releaseNotes': releaseNotes,
    'maintenanceMode': maintenanceMode,
    'maintenanceMessage': maintenanceMessage,
    if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
  };

  static int? _parsePositiveInt(dynamic raw) {
    if (raw is int) return raw >= 1 ? raw : null;
    if (raw is num) {
      final value = raw.toInt();
      return value >= 1 ? value : null;
    }
    if (raw is String) {
      final parsed = int.tryParse(raw.trim());
      return (parsed != null && parsed >= 1) ? parsed : null;
    }
    return null;
  }

  static bool _isValidOptionalHttpsUrl(String url) {
    if (url.isEmpty) return true;
    final uri = Uri.tryParse(url);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }
}
