import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

import 'package:market_space/core/logging/app_logger.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/ota/ota_update_service.dart';

enum OtaPhase {
  idle,
  checking,
  downloading,
  restartRequired,
  upToDate,
  unavailable,
  error,
}

@immutable
class OtaUpdateState {
  final OtaPhase phase;
  final int? currentPatchNumber;
  final int? nextPatchNumber;
  final int? dismissedPatchNumber;
  final bool bannerDismissedForSession;
  final String? errorMessage;
  final DateTime? lastCheckedAt;

  const OtaUpdateState({
    this.phase = OtaPhase.idle,
    this.currentPatchNumber,
    this.nextPatchNumber,
    this.dismissedPatchNumber,
    this.bannerDismissedForSession = false,
    this.errorMessage,
    this.lastCheckedAt,
  });

  bool get shouldShowRestartBanner {
    if (phase != OtaPhase.restartRequired) return false;
    if (bannerDismissedForSession) {
      if (nextPatchNumber != null &&
          dismissedPatchNumber != null &&
          nextPatchNumber != dismissedPatchNumber) {
        return true;
      }
      return false;
    }
    return true;
  }

  OtaUpdateState copyWith({
    OtaPhase? phase,
    int? currentPatchNumber,
    int? nextPatchNumber,
    int? dismissedPatchNumber,
    bool? bannerDismissedForSession,
    String? errorMessage,
    DateTime? lastCheckedAt,
    bool clearError = false,
  }) {
    return OtaUpdateState(
      phase: phase ?? this.phase,
      currentPatchNumber: currentPatchNumber ?? this.currentPatchNumber,
      nextPatchNumber: nextPatchNumber ?? this.nextPatchNumber,
      dismissedPatchNumber: dismissedPatchNumber ?? this.dismissedPatchNumber,
      bannerDismissedForSession:
          bannerDismissedForSession ?? this.bannerDismissedForSession,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
    );
  }
}

class OtaUpdateController extends StateNotifier<OtaUpdateState> {
  final OtaUpdateService service;
  final AppLogger logger;
  final Duration minCheckInterval;

  Future<void>? _inFlightCheck;

  OtaUpdateController({
    required this.service,
    required this.logger,
    this.minCheckInterval = const Duration(minutes: 15),
  }) : super(const OtaUpdateState());

  /// Single-flight background OTA check. Never blocks UI or throws.
  Future<void> checkForOtaUpdate({
    UpdateTrack? track,
    bool force = false,
  }) {
    if (_inFlightCheck != null) {
      return _inFlightCheck!;
    }
    if (!force && state.lastCheckedAt != null) {
      final elapsed = DateTime.now().difference(state.lastCheckedAt!);
      if (elapsed < minCheckInterval) {
        return Future<void>.value();
      }
    }

    final future = _runCheck(track: track);
    _inFlightCheck = future;
    future.whenComplete(() {
      if (identical(_inFlightCheck, future)) {
        _inFlightCheck = null;
      }
    });
    return future;
  }

  Future<void> _runCheck({UpdateTrack? track}) async {
    if (!service.isAvailable) {
      state = state.copyWith(
        phase: OtaPhase.unavailable,
        lastCheckedAt: DateTime.now(),
        clearError: true,
      );
      return;
    }

    state = state.copyWith(phase: OtaPhase.checking, clearError: true);

    final outcome = await service.checkAndDownloadInBackground(track: track);
    if (!mounted) return;

    switch (outcome.status) {
      case UpdateStatus.restartRequired:
        state = state.copyWith(
          phase: OtaPhase.restartRequired,
          currentPatchNumber: outcome.currentPatchNumber,
          nextPatchNumber: outcome.nextPatchNumber,
          lastCheckedAt: DateTime.now(),
          clearError: true,
        );
      case UpdateStatus.upToDate:
        state = state.copyWith(
          phase: OtaPhase.upToDate,
          currentPatchNumber: outcome.currentPatchNumber,
          lastCheckedAt: DateTime.now(),
          clearError: true,
        );
      case UpdateStatus.outdated:
        state = state.copyWith(
          phase: OtaPhase.error,
          currentPatchNumber: outcome.currentPatchNumber,
          errorMessage: outcome.errorMessage ?? 'OTA download failed',
          lastCheckedAt: DateTime.now(),
        );
      case UpdateStatus.unavailable:
        state = state.copyWith(
          phase: outcome.errorMessage != null
              ? OtaPhase.error
              : OtaPhase.unavailable,
          currentPatchNumber: outcome.currentPatchNumber,
          errorMessage: outcome.errorMessage,
          lastCheckedAt: DateTime.now(),
        );
    }
  }

  void dismissRestartBanner() {
    if (!mounted) return;
    state = state.copyWith(
      bannerDismissedForSession: true,
      dismissedPatchNumber: state.nextPatchNumber,
    );
  }
}

final shorebirdUpdaterClientProvider = Provider<ShorebirdUpdaterClient>((ref) {
  return ShorebirdUpdaterClientImpl();
});

final otaUpdateServiceProvider = Provider<OtaUpdateService>((ref) {
  return OtaUpdateService(
    client: ref.watch(shorebirdUpdaterClientProvider),
    logger: ref.watch(appLoggerProvider),
  );
});

final otaUpdateControllerProvider =
    StateNotifierProvider<OtaUpdateController, OtaUpdateState>((ref) {
      return OtaUpdateController(
        service: ref.watch(otaUpdateServiceProvider),
        logger: ref.watch(appLoggerProvider),
      );
    });
