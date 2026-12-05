import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/logging/app_logger.dart';
import 'package:market_space/core/ota/ota_restart_banner.dart';
import 'package:market_space/core/ota/ota_update_controller.dart';
import 'package:market_space/core/ota/ota_update_service.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

class _FakeShorebirdClient implements ShorebirdUpdaterClient {
  @override
  bool isAvailable = true;

  Patch? currentPatch;
  Patch? nextPatch;
  UpdateStatus checkResult = UpdateStatus.upToDate;
  int checkCalls = 0;
  int updateCalls = 0;
  int failuresBeforeSuccess = 0;
  Completer<UpdateStatus>? checkCompleter;

  @override
  Future<UpdateStatus> checkForUpdate({UpdateTrack? track}) async {
    checkCalls++;
    if (checkCompleter != null) {
      return checkCompleter!.future;
    }
    return checkResult;
  }

  @override
  Future<Patch?> readCurrentPatch() async => currentPatch;

  @override
  Future<Patch?> readNextPatch() async => nextPatch;

  @override
  Future<void> update({UpdateTrack? track}) async {
    updateCalls++;
    if (updateCalls <= failuresBeforeSuccess) {
      throw const UpdateException(
        reason: UpdateFailureReason.downloadFailed,
        message: 'Transient network error',
      );
    }
    nextPatch = const Patch(number: 2);
  }
}

void main() {
  late _FakeShorebirdClient client;
  late OtaUpdateService service;

  setUp(() {
    client = _FakeShorebirdClient();
    service = OtaUpdateService(
      client: client,
      logger: const AppLoggerImpl(isLoggingEnabled: false),
    );
  });

  group('OtaUpdateService & OtaUpdateController', () {
    test(
      'handles unavailable Shorebird engine gracefully (e.g. debug mode)',
      () async {
        client.isAvailable = false;
        final controller = OtaUpdateController(
          service: service,
          logger: const AppLoggerImpl(isLoggingEnabled: false),
        );

        await controller.checkForOtaUpdate();
        expect(controller.state.phase, OtaPhase.unavailable);
        expect(controller.state.shouldShowRestartBanner, isFalse);
        expect(client.checkCalls, 0);
      },
    );

    test(
      'downloads patch in background when outdated and marks restartRequired',
      () async {
        client.currentPatch = const Patch(number: 1);
        client.checkResult = UpdateStatus.outdated;

        final controller = OtaUpdateController(
          service: service,
          logger: const AppLoggerImpl(isLoggingEnabled: false),
        );

        await controller.checkForOtaUpdate();

        expect(client.checkCalls, 1);
        expect(client.updateCalls, 1);
        expect(controller.state.phase, OtaPhase.restartRequired);
        expect(controller.state.currentPatchNumber, 1);
        expect(controller.state.nextPatchNumber, 2);
        expect(controller.state.shouldShowRestartBanner, isTrue);
      },
    );

    test('retries transient download failures and succeeds', () async {
      client.checkResult = UpdateStatus.outdated;
      client.failuresBeforeSuccess = 1;

      final outcome = await service.checkAndDownloadInBackground(
        maxRetries: 2,
        retryDelay: const Duration(milliseconds: 1),
      );

      expect(client.updateCalls, 2);
      expect(outcome.status, UpdateStatus.restartRequired);
      expect(outcome.nextPatchNumber, 2);
    });

    test('handles persistent network failure without crashing', () async {
      client.checkResult = UpdateStatus.outdated;
      client.failuresBeforeSuccess = 5;

      final outcome = await service.checkAndDownloadInBackground(
        maxRetries: 1,
        retryDelay: const Duration(milliseconds: 1),
      );

      expect(client.updateCalls, 2);
      expect(outcome.status, UpdateStatus.outdated);
      expect(outcome.errorMessage, isNotNull);
    });

    test(
      'prevents duplicate simultaneous checks and throttles rapid rechecks',
      () async {
        client.checkCompleter = Completer<UpdateStatus>();
        final controller = OtaUpdateController(
          service: service,
          logger: const AppLoggerImpl(isLoggingEnabled: false),
          minCheckInterval: const Duration(minutes: 15),
        );

        final f1 = controller.checkForOtaUpdate();
        final f2 = controller.checkForOtaUpdate();
        client.checkCompleter!.complete(UpdateStatus.upToDate);
        await Future.wait([f1, f2]);

        expect(client.checkCalls, 1);

        // Subsequent non-forced check within 15 minutes is throttled
        await controller.checkForOtaUpdate();
        expect(client.checkCalls, 1);

        // Forced check bypasses throttle
        await controller.checkForOtaUpdate(force: true);
        expect(client.checkCalls, 2);
      },
    );

    test(
      'prevents duplicate restart banner notifications for same patch',
      () async {
        client.checkResult = UpdateStatus.outdated;
        final controller = OtaUpdateController(
          service: service,
          logger: const AppLoggerImpl(isLoggingEnabled: false),
          minCheckInterval: Duration.zero,
        );

        await controller.checkForOtaUpdate();
        expect(controller.state.shouldShowRestartBanner, isTrue);

        controller.dismissRestartBanner();
        expect(controller.state.shouldShowRestartBanner, isFalse);

        // Same patch number stays dismissed
        client.checkResult = UpdateStatus.restartRequired;
        await controller.checkForOtaUpdate(force: true);
        expect(controller.state.shouldShowRestartBanner, isFalse);

        // Newer patch number re-enables banner
        client.nextPatch = const Patch(number: 3);
        await controller.checkForOtaUpdate(force: true);
        expect(controller.state.shouldShowRestartBanner, isTrue);
      },
    );
  });

  group('OtaRestartBanner Widget', () {
    testWidgets(
      'renders restart message and invokes dismiss and restart callbacks',
      (tester) async {
        var dismissed = false;
        var restarted = false;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: OtaRestartBanner(
                nextPatchNumber: 2,
                onDismiss: () => dismissed = true,
                onCloseToApply: () => restarted = true,
              ),
            ),
          ),
        );

        expect(find.text('Update ready to apply'), findsOneWidget);
        expect(find.text('Later'), findsOneWidget);
        expect(find.text('Restart'), findsOneWidget);

        await tester.tap(find.text('Later'));
        await tester.pump();
        expect(dismissed, isTrue);

        await tester.tap(find.text('Restart'));
        await tester.pump();
        expect(restarted, isTrue);
      },
    );
  });
}
