import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/logging/app_logger.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/update/app_update_policy.dart';
import 'package:market_space/core/update/app_update_repository.dart';
import 'package:market_space/core/update/app_update_service.dart';

enum AppUpdateStatus {
  initial,
  checking,
  upToDate,
  optionalUpdate,
  mandatoryUpdate,
  maintenance,
  error,
}

@immutable
class AppUpdateState {
  final AppUpdateStatus status;
  final AppUpdatePolicy? policy;
  final AppVersion? installedVersion;
  final bool isUpdating;
  final bool shouldPresentOptionalDialog;
  final bool dialogAlreadyShownInSession;
  final UpdateFlowResult? lastFlowResult;
  final String? errorMessage;

  const AppUpdateState({
    this.status = AppUpdateStatus.initial,
    this.policy,
    this.installedVersion,
    this.isUpdating = false,
    this.shouldPresentOptionalDialog = false,
    this.dialogAlreadyShownInSession = false,
    this.lastFlowResult,
    this.errorMessage,
  });

  bool get isBlocking =>
      status == AppUpdateStatus.mandatoryUpdate ||
      status == AppUpdateStatus.maintenance;

  AppUpdateState copyWith({
    AppUpdateStatus? status,
    AppUpdatePolicy? policy,
    AppVersion? installedVersion,
    bool? isUpdating,
    bool? shouldPresentOptionalDialog,
    bool? dialogAlreadyShownInSession,
    UpdateFlowResult? lastFlowResult,
    String? errorMessage,
    bool clearFlowResult = false,
    bool clearError = false,
  }) {
    return AppUpdateState(
      status: status ?? this.status,
      policy: policy ?? this.policy,
      installedVersion: installedVersion ?? this.installedVersion,
      isUpdating: isUpdating ?? this.isUpdating,
      shouldPresentOptionalDialog:
          shouldPresentOptionalDialog ?? this.shouldPresentOptionalDialog,
      dialogAlreadyShownInSession:
          dialogAlreadyShownInSession ?? this.dialogAlreadyShownInSession,
      lastFlowResult: clearFlowResult
          ? null
          : (lastFlowResult ?? this.lastFlowResult),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AppUpdateController extends StateNotifier<AppUpdateState> {
  final AppUpdateRepository repository;
  final AppUpdateService service;
  final AppLogger logger;

  Future<void>? _activeCheck;

  AppUpdateController({
    required this.repository,
    required this.service,
    required this.logger,
  }) : super(const AppUpdateState());

  /// Single-flight update check. Prevents simultaneous duplicate requests.
  Future<void> checkForUpdates({bool force = false}) {
    if (_activeCheck != null && !force) {
      return _activeCheck!;
    }
    if (_activeCheck != null && force) {
      return _activeCheck!;
    }
    final future = _runCheck();
    _activeCheck = future;
    future.whenComplete(() {
      if (identical(_activeCheck, future)) {
        _activeCheck = null;
      }
    });
    return future;
  }

  Future<void> _runCheck() async {
    final previousPolicy = state.policy;
    state = state.copyWith(
      status: state.status == AppUpdateStatus.initial
          ? AppUpdateStatus.checking
          : state.status,
      clearError: true,
    );

    AppVersion installed;
    try {
      installed = await service.getInstalledVersion();
    } catch (e) {
      logger.error('Failed to read installed app version', error: e);
      // Fail open so users are never locked out by metadata read errors.
      state = state.copyWith(
        status: AppUpdateStatus.upToDate,
        errorMessage: 'Unable to read installed app version.',
      );
      return;
    }

    final platform = service.currentPlatformKey;
    try {
      final policy = await repository.fetchPolicy(
        platform: platform,
        version: installed.semanticString,
        buildNumber: installed.buildNumber,
      );
      await _applyPolicy(policy, installed);
    } catch (e) {
      logger.warning('Update policy check failed: $e');
      final cached =
          previousPolicy ??
          await repository.getCachedPolicy(expectedPlatform: platform);
      if (cached != null) {
        final outcome = service.evaluatePolicy(cached, installed);
        if (outcome == AppUpdateOutcome.mandatoryUpdate ||
            outcome == AppUpdateOutcome.maintenance) {
          await _applyPolicy(cached, installed);
          return;
        }
      }
      // Fail open when backend is temporarily unavailable and no cached
      // mandatory/maintenance policy applies.
      state = state.copyWith(
        status: AppUpdateStatus.upToDate,
        installedVersion: installed,
        errorMessage: 'Could not reach update server.',
      );
    }
  }

  Future<void> _applyPolicy(
    AppUpdatePolicy policy,
    AppVersion installed,
  ) async {
    final outcome = service.evaluatePolicy(policy, installed);
    switch (outcome) {
      case AppUpdateOutcome.maintenance:
        state = state.copyWith(
          status: AppUpdateStatus.maintenance,
          policy: policy,
          installedVersion: installed,
          shouldPresentOptionalDialog: false,
        );
      case AppUpdateOutcome.mandatoryUpdate:
        state = state.copyWith(
          status: AppUpdateStatus.mandatoryUpdate,
          policy: policy,
          installedVersion: installed,
          shouldPresentOptionalDialog: false,
        );
      case AppUpdateOutcome.optionalUpdate:
        final versionKey = '${policy.latestVersion}+${policy.latestBuildNumber}';
        final shouldShowBySnooze = await repository.shouldShowOptionalPrompt(
          versionKey,
        );
        final shouldPresent =
            shouldShowBySnooze && !state.dialogAlreadyShownInSession;
        state = state.copyWith(
          status: AppUpdateStatus.optionalUpdate,
          policy: policy,
          installedVersion: installed,
          shouldPresentOptionalDialog: shouldPresent,
        );
      case AppUpdateOutcome.upToDate:
        state = state.copyWith(
          status: AppUpdateStatus.upToDate,
          policy: policy,
          installedVersion: installed,
          shouldPresentOptionalDialog: false,
        );
    }
  }

  void markOptionalDialogShown() {
    if (!mounted) return;
    state = state.copyWith(
      shouldPresentOptionalDialog: false,
      dialogAlreadyShownInSession: true,
    );
  }

  Future<void> snoozeOptionalUpdate() async {
    final policy = state.policy;
    if (policy != null) {
      final versionKey = '${policy.latestVersion}+${policy.latestBuildNumber}';
      await repository.saveSnooze(versionKey);
    }
    if (!mounted) return;
    state = state.copyWith(
      shouldPresentOptionalDialog: false,
      dialogAlreadyShownInSession: true,
    );
  }

  Future<UpdateFlowResult> startUpdate() async {
    final policy = state.policy;
    if (policy == null || state.isUpdating) {
      return UpdateFlowResult.failed;
    }
    final isMandatory = state.status == AppUpdateStatus.mandatoryUpdate;
    state = state.copyWith(isUpdating: true, clearFlowResult: true);
    try {
      final result = await service.performUpdate(
        policy: policy,
        isMandatory: isMandatory,
      );
      if (!mounted) return result;
      state = state.copyWith(isUpdating: false, lastFlowResult: result);
      if (result == UpdateFlowResult.completed) {
        await checkForUpdates(force: true);
      }
      return result;
    } catch (e) {
      logger.error('Update flow error', error: e);
      if (mounted) {
        state = state.copyWith(
          isUpdating: false,
          lastFlowResult: UpdateFlowResult.failed,
        );
      }
      return UpdateFlowResult.failed;
    }
  }

  /// Rechecks policy when the user returns to the app (e.g. from the Store).
  Future<void> onAppResumed() async {
    if (state.isBlocking ||
        state.lastFlowResult == UpdateFlowResult.storeOpened) {
      await checkForUpdates(force: true);
    }
  }
}

final appUpdateRepositoryProvider = Provider<AppUpdateRepository>((ref) {
  return AppUpdateRepository(
    apiClient: ref.watch(apiClientProvider),
    preferencesService: ref.watch(preferencesServiceProvider),
    logger: ref.watch(appLoggerProvider),
  );
});

final appUpdateServiceProvider = Provider<AppUpdateService>((ref) {
  return AppUpdateService(
    platformInfo: ref.watch(platformInfoProvider),
    metadataProvider: PackageInfoMetadataProvider(),
    storeLauncher: UrlLauncherStoreLauncher(),
    playClient: PlayInAppUpdateClientImpl(),
    logger: ref.watch(appLoggerProvider),
  );
});

final appUpdateControllerProvider =
    StateNotifierProvider<AppUpdateController, AppUpdateState>((ref) {
      return AppUpdateController(
        repository: ref.watch(appUpdateRepositoryProvider),
        service: ref.watch(appUpdateServiceProvider),
        logger: ref.watch(appLoggerProvider),
      );
    });
