import 'package:flutter/services.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:market_space/core/logging/app_logger.dart';
import 'package:market_space/core/platform/platform_info.dart';
import 'package:market_space/core/update/app_update_policy.dart';

enum AppUpdateOutcome {
  upToDate,
  optionalUpdate,
  mandatoryUpdate,
  maintenance,
}

enum UpdateFlowResult {
  completed,
  cancelled,
  failed,
  storeOpened,
  storeUrlUnavailable,
}

abstract class PackageMetadataProvider {
  Future<AppVersion> getInstalledVersion();
}

class PackageInfoMetadataProvider implements PackageMetadataProvider {
  @override
  Future<AppVersion> getInstalledVersion() async {
    final info = await PackageInfo.fromPlatform();
    final buildNumber = int.tryParse(info.buildNumber.trim()) ?? 1;
    final parsed = AppVersion.tryParse(
      info.version,
      buildNumber: buildNumber < 1 ? 1 : buildNumber,
    );
    if (parsed == null) {
      throw FormatException(
        'Installed app version "${info.version}+${info.buildNumber}" is invalid',
      );
    }
    return parsed;
  }
}

abstract class StoreLauncher {
  Future<bool> openUrl(String url);
}

class UrlLauncherStoreLauncher implements StoreLauncher {
  @override
  Future<bool> openUrl(String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return false;
    }
    if (!await canLaunchUrl(uri)) {
      return false;
    }
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

enum PlayUpdateAvailability { available, notAvailable, error }

abstract class PlayInAppUpdateClient {
  Future<PlayUpdateAvailability> checkAvailability();
  Future<UpdateFlowResult> performImmediateUpdate();
  Future<UpdateFlowResult> performFlexibleUpdate();
}

class PlayInAppUpdateClientImpl implements PlayInAppUpdateClient {
  @override
  Future<PlayUpdateAvailability> checkAvailability() async {
    try {
      final info = await InAppUpdate.checkForUpdate();
      if (info.updateAvailability == UpdateAvailability.updateAvailable) {
        return PlayUpdateAvailability.available;
      }
      return PlayUpdateAvailability.notAvailable;
    } catch (_) {
      return PlayUpdateAvailability.error;
    }
  }

  @override
  Future<UpdateFlowResult> performImmediateUpdate() async {
    try {
      final result = await InAppUpdate.performImmediateUpdate();
      return _mapAppUpdateResult(result);
    } on PlatformException {
      return UpdateFlowResult.failed;
    } catch (_) {
      return UpdateFlowResult.failed;
    }
  }

  @override
  Future<UpdateFlowResult> performFlexibleUpdate() async {
    try {
      final result = await InAppUpdate.startFlexibleUpdate();
      if (result == AppUpdateResult.success) {
        await InAppUpdate.completeFlexibleUpdate();
        return UpdateFlowResult.completed;
      }
      return _mapAppUpdateResult(result);
    } on PlatformException {
      return UpdateFlowResult.failed;
    } catch (_) {
      return UpdateFlowResult.failed;
    }
  }

  UpdateFlowResult _mapAppUpdateResult(AppUpdateResult result) {
    switch (result) {
      case AppUpdateResult.success:
        return UpdateFlowResult.completed;
      case AppUpdateResult.userDeniedUpdate:
        return UpdateFlowResult.cancelled;
      case AppUpdateResult.inAppUpdateFailed:
        return UpdateFlowResult.failed;
    }
  }
}

class AppUpdateService {
  final PlatformInfo platformInfo;
  final PackageMetadataProvider metadataProvider;
  final StoreLauncher storeLauncher;
  final PlayInAppUpdateClient playClient;
  final AppLogger logger;

  AppUpdateService({
    required this.platformInfo,
    required this.metadataProvider,
    required this.storeLauncher,
    required this.playClient,
    required this.logger,
  });

  String get currentPlatformKey => platformInfo.isIOS ? 'ios' : 'android';

  Future<AppVersion> getInstalledVersion() =>
      metadataProvider.getInstalledVersion();

  AppUpdateOutcome evaluatePolicy(
    AppUpdatePolicy policy,
    AppVersion installedVersion,
  ) {
    if (policy.maintenanceMode) {
      return AppUpdateOutcome.maintenance;
    }
    if (!policy.updateEnabled) {
      return AppUpdateOutcome.upToDate;
    }

    final minimum = AppVersion.tryParse(
      policy.minimumRequiredVersion,
      buildNumber: policy.minimumRequiredBuildNumber,
    );
    final latest = AppVersion.tryParse(
      policy.latestVersion,
      buildNumber: policy.latestBuildNumber,
    );

    if (minimum == null || latest == null) {
      throw const FormatException('Policy contains invalid semantic versions');
    }

    if (installedVersion.compareTo(minimum) < 0) {
      return AppUpdateOutcome.mandatoryUpdate;
    }

    if (installedVersion.compareTo(latest) < 0) {
      return policy.forceUpdate
          ? AppUpdateOutcome.mandatoryUpdate
          : AppUpdateOutcome.optionalUpdate;
    }

    return AppUpdateOutcome.upToDate;
  }

  /// Executes the platform-appropriate update flow:
  /// - Android: tries Google Play In-App Updates (immediate for mandatory, flexible for optional),
  ///   falling back to the Play Store URL when unavailable or failed.
  /// - iOS: opens the App Store URL directly.
  Future<UpdateFlowResult> performUpdate({
    required AppUpdatePolicy policy,
    required bool isMandatory,
  }) async {
    if (platformInfo.isAndroid) {
      final availability = await playClient.checkAvailability();
      if (availability == PlayUpdateAvailability.available) {
        final nativeResult = isMandatory
            ? await playClient.performImmediateUpdate()
            : await playClient.performFlexibleUpdate();

        if (nativeResult == UpdateFlowResult.completed ||
            nativeResult == UpdateFlowResult.cancelled) {
          return nativeResult;
        }
        logger.warning(
          'Play In-App Update failed, falling back to Play Store URL',
        );
      }
      return openStore(policy.androidStoreUrl);
    }

    if (platformInfo.isIOS) {
      return openStore(policy.iosStoreUrl);
    }

    final fallbackUrl = policy.storeUrlForPlatform(currentPlatformKey);
    return openStore(fallbackUrl);
  }

  Future<UpdateFlowResult> openStore(String url) async {
    if (url.trim().isEmpty) {
      return UpdateFlowResult.storeUrlUnavailable;
    }
    final opened = await storeLauncher.openUrl(url);
    return opened
        ? UpdateFlowResult.storeOpened
        : UpdateFlowResult.storeUrlUnavailable;
  }
}
