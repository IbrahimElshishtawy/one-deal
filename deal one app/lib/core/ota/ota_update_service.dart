import 'dart:async';

import 'package:shorebird_code_push/shorebird_code_push.dart';

import 'package:market_space/core/logging/app_logger.dart';

/// Abstraction over [ShorebirdUpdater] for deterministic testing.
abstract class ShorebirdUpdaterClient {
  bool get isAvailable;
  Future<Patch?> readCurrentPatch();
  Future<Patch?> readNextPatch();
  Future<UpdateStatus> checkForUpdate({UpdateTrack? track});
  Future<void> update({UpdateTrack? track});
}

class ShorebirdUpdaterClientImpl implements ShorebirdUpdaterClient {
  final ShorebirdUpdater _updater;

  ShorebirdUpdaterClientImpl({ShorebirdUpdater? updater})
    : _updater = updater ?? ShorebirdUpdater();

  @override
  bool get isAvailable => _updater.isAvailable;

  @override
  Future<Patch?> readCurrentPatch() => _updater.readCurrentPatch();

  @override
  Future<Patch?> readNextPatch() => _updater.readNextPatch();

  @override
  Future<UpdateStatus> checkForUpdate({UpdateTrack? track}) =>
      _updater.checkForUpdate(track: track);

  @override
  Future<void> update({UpdateTrack? track}) => _updater.update(track: track);
}

class OtaCheckOutcome {
  final UpdateStatus status;
  final int? currentPatchNumber;
  final int? nextPatchNumber;
  final String? errorMessage;

  const OtaCheckOutcome({
    required this.status,
    this.currentPatchNumber,
    this.nextPatchNumber,
    this.errorMessage,
  });
}

class OtaUpdateService {
  final ShorebirdUpdaterClient client;
  final AppLogger logger;

  OtaUpdateService({required this.client, required this.logger});

  bool get isAvailable => client.isAvailable;

  Future<int?> getCurrentPatchNumber() async {
    try {
      final patch = await client.readCurrentPatch();
      return patch?.number;
    } catch (e) {
      logger.warning('Failed to read current Shorebird patch: $e');
      return null;
    }
  }

  /// Checks for an OTA patch and downloads it in the background if outdated.
  /// Retries transient download failures up to [maxRetries] times.
  /// Never throws uncaught exceptions so app startup/navigation is never disrupted.
  Future<OtaCheckOutcome> checkAndDownloadInBackground({
    UpdateTrack? track,
    int maxRetries = 2,
    Duration retryDelay = const Duration(seconds: 2),
  }) async {
    if (!client.isAvailable) {
      return const OtaCheckOutcome(status: UpdateStatus.unavailable);
    }

    int? currentPatchNumber;
    try {
      currentPatchNumber = (await client.readCurrentPatch())?.number;
    } catch (e) {
      logger.warning('Unable to read current patch: $e');
    }

    UpdateStatus status;
    try {
      status = await client.checkForUpdate(track: track);
    } catch (e) {
      logger.warning('Shorebird checkForUpdate failed: $e');
      return OtaCheckOutcome(
        status: UpdateStatus.unavailable,
        currentPatchNumber: currentPatchNumber,
        errorMessage: e.toString(),
      );
    }

    if (status == UpdateStatus.outdated) {
      Object? lastError;
      for (var attempt = 0; attempt <= maxRetries; attempt++) {
        try {
          await client.update(track: track);
          final nextPatch = await client.readNextPatch();
          return OtaCheckOutcome(
            status: UpdateStatus.restartRequired,
            currentPatchNumber: currentPatchNumber,
            nextPatchNumber: nextPatch?.number,
          );
        } on UpdateException catch (e) {
          lastError = e;
          logger.warning(
            'Shorebird background download attempt ${attempt + 1} failed: ${e.message}',
          );
        } catch (e) {
          lastError = e;
          logger.warning(
            'Shorebird background download attempt ${attempt + 1} failed: $e',
          );
        }

        if (attempt < maxRetries) {
          await Future<void>.delayed(retryDelay * (attempt + 1));
        }
      }

      return OtaCheckOutcome(
        status: UpdateStatus.outdated,
        currentPatchNumber: currentPatchNumber,
        errorMessage: lastError?.toString(),
      );
    }

    if (status == UpdateStatus.restartRequired) {
      int? nextPatchNumber;
      try {
        nextPatchNumber = (await client.readNextPatch())?.number;
      } catch (_) {}
      return OtaCheckOutcome(
        status: UpdateStatus.restartRequired,
        currentPatchNumber: currentPatchNumber,
        nextPatchNumber: nextPatchNumber,
      );
    }

    return OtaCheckOutcome(
      status: status,
      currentPatchNumber: currentPatchNumber,
    );
  }
}
