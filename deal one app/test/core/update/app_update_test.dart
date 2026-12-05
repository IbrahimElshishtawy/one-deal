import 'dart:async';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:market_space/core/logging/app_logger.dart';
import 'package:market_space/core/network/api_client.dart';
import 'package:market_space/core/platform/platform_info.dart';
import 'package:market_space/core/storage/preferences_service.dart';
import 'package:market_space/core/update/app_update_controller.dart';
import 'package:market_space/core/update/app_update_policy.dart';
import 'package:market_space/core/update/app_update_repository.dart';
import 'package:market_space/core/update/app_update_service.dart';
import 'package:market_space/core/update/mandatory_update_screen.dart';
import 'package:market_space/core/update/update_dialog.dart';

class _FakePreferencesService implements PreferencesService {
  final Map<String, Object> _store = {};

  @override
  Future<void> clear() async => _store.clear();

  @override
  Future<bool?> getBool(String key) async => _store[key] as bool?;

  @override
  Future<double?> getDouble(String key) async => _store[key] as double?;

  @override
  Future<int?> getInt(String key) async => _store[key] as int?;

  @override
  Future<String?> getString(String key) async => _store[key] as String?;

  @override
  Future<void> remove(String key) async => _store.remove(key);

  @override
  Future<void> setBool(String key, bool value) async => _store[key] = value;

  @override
  Future<void> setDouble(String key, double value) async => _store[key] = value;

  @override
  Future<void> setInt(String key, int value) async => _store[key] = value;

  @override
  Future<void> setString(String key, String value) async => _store[key] = value;
}

class _FakePlatformInfo implements PlatformInfo {
  @override
  final bool isAndroid;
  @override
  final bool isIOS;

  const _FakePlatformInfo({this.isAndroid = true, this.isIOS = false});

  @override
  bool get isDesktop => false;
  @override
  bool get isWeb => false;
}

class _FakeApiClient implements ApiClient {
  int getCount = 0;
  Future<Response<dynamic>> Function()? onGet;

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    getCount++;
    final res = await onGet!();
    return Response<T>(
      requestOptions: res.requestOptions,
      data: res.data as T,
      statusCode: res.statusCode,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeMetadataProvider implements PackageMetadataProvider {
  AppVersion version;
  _FakeMetadataProvider(this.version);

  @override
  Future<AppVersion> getInstalledVersion() async => version;
}

class _FakeStoreLauncher implements StoreLauncher {
  bool shouldSucceed = true;
  String? lastOpenedUrl;

  @override
  Future<bool> openUrl(String url) async {
    lastOpenedUrl = url;
    return shouldSucceed;
  }
}

class _FakePlayClient implements PlayInAppUpdateClient {
  PlayUpdateAvailability availability = PlayUpdateAvailability.notAvailable;
  UpdateFlowResult immediateResult = UpdateFlowResult.completed;
  UpdateFlowResult flexibleResult = UpdateFlowResult.completed;

  @override
  Future<PlayUpdateAvailability> checkAvailability() async => availability;

  @override
  Future<UpdateFlowResult> performFlexibleUpdate() async => flexibleResult;

  @override
  Future<UpdateFlowResult> performImmediateUpdate() async => immediateResult;
}

Map<String, dynamic> _policyJson({
  String platform = 'android',
  String latestVersion = '1.0.0',
  String minimumRequiredVersion = '1.0.0',
  int latestBuildNumber = 1,
  int minimumRequiredBuildNumber = 1,
  bool forceUpdate = false,
  bool updateEnabled = true,
  String androidStoreUrl =
      'https://play.google.com/store/apps/details?id=com.example.market_space',
  String iosStoreUrl = 'https://apps.apple.com/app/id123456',
  bool maintenanceMode = false,
}) {
  return {
    'success': true,
    'data': {
      'platform': platform,
      'latestVersion': latestVersion,
      'minimumRequiredVersion': minimumRequiredVersion,
      'latestBuildNumber': latestBuildNumber,
      'minimumRequiredBuildNumber': minimumRequiredBuildNumber,
      'forceUpdate': forceUpdate,
      'updateEnabled': updateEnabled,
      'updateTitle': 'Update Available',
      'updateMessage': 'Please update Deal One to the latest version.',
      'androidStoreUrl': androidStoreUrl,
      'iosStoreUrl': iosStoreUrl,
      'releaseNotes': '- Bug fixes and speed improvements',
      'maintenanceMode': maintenanceMode,
      'maintenanceMessage': 'Scheduled maintenance in progress.',
    },
  };
}

void main() {
  late _FakePreferencesService prefs;
  late AppLogger logger;
  late _FakeApiClient apiClient;
  late _FakeMetadataProvider metadata;
  late _FakeStoreLauncher storeLauncher;
  late _FakePlayClient playClient;
  late AppUpdateRepository repository;

  setUp(() {
    prefs = _FakePreferencesService();
    logger = const AppLoggerImpl(isLoggingEnabled: false);
    apiClient = _FakeApiClient();
    metadata = _FakeMetadataProvider(
      const AppVersion(major: 1, minor: 0, patch: 0, buildNumber: 1),
    );
    storeLauncher = _FakeStoreLauncher();
    playClient = _FakePlayClient();
    repository = AppUpdateRepository(
      apiClient: apiClient,
      preferencesService: prefs,
      logger: logger,
    );
  });

  AppUpdateController createController({bool isIOS = false}) {
    final service = AppUpdateService(
      platformInfo: _FakePlatformInfo(isAndroid: !isIOS, isIOS: isIOS),
      metadataProvider: metadata,
      storeLauncher: storeLauncher,
      playClient: playClient,
      logger: logger,
    );
    return AppUpdateController(
      repository: repository,
      service: service,
      logger: logger,
    );
  }

  group('Version & Policy Validation', () {
    test('rejects invalid version strings', () {
      expect(AppVersion.tryParse('1.0'), isNull);
      expect(AppVersion.tryParse('v1.0.0'), isNull);
      expect(AppVersion.tryParse('01.0.0'), isNull);
      expect(AppVersion.tryParse('1.0.0', buildNumber: 0), isNull);

      final badPolicy = AppUpdatePolicy.tryFromJson({
        'platform': 'android',
        'latestVersion': 'invalid',
        'minimumRequiredVersion': '1.0.0',
        'latestBuildNumber': 1,
        'minimumRequiredBuildNumber': 1,
        'updateTitle': 'Title',
        'updateMessage': 'Message',
      });
      expect(badPolicy, isNull);
    });

    test('detects build number changes when semantic versions match', () async {
      apiClient.onGet = () async => Response(
        requestOptions: RequestOptions(path: '/app-update/policy'),
        data: _policyJson(
          latestVersion: '1.0.0',
          latestBuildNumber: 5,
          minimumRequiredVersion: '1.0.0',
          minimumRequiredBuildNumber: 3,
        ),
        statusCode: 200,
      );

      final controller = createController();
      await controller.checkForUpdates();

      expect(controller.state.status, AppUpdateStatus.mandatoryUpdate);
      expect(controller.state.isBlocking, isTrue);
    });
  });

  group('Update Modes & Lifecycle', () {
    test('no update available when installed matches latest', () async {
      apiClient.onGet = () async => Response(
        requestOptions: RequestOptions(path: '/app-update/policy'),
        data: _policyJson(latestVersion: '1.0.0', latestBuildNumber: 1),
        statusCode: 200,
      );

      final controller = createController();
      await controller.checkForUpdates();

      expect(controller.state.status, AppUpdateStatus.upToDate);
      expect(controller.state.isBlocking, isFalse);
      expect(controller.state.shouldPresentOptionalDialog, isFalse);
    });

    test(
      'optional update available and snooze prevents repeat prompt',
      () async {
        apiClient.onGet = () async => Response(
          requestOptions: RequestOptions(path: '/app-update/policy'),
          data: _policyJson(latestVersion: '1.2.0', latestBuildNumber: 2),
          statusCode: 200,
        );

        final controller = createController();
        await controller.checkForUpdates();

        expect(controller.state.status, AppUpdateStatus.optionalUpdate);
        expect(controller.state.shouldPresentOptionalDialog, isTrue);

        await controller.snoozeOptionalUpdate();
        expect(controller.state.shouldPresentOptionalDialog, isFalse);

        // Rechecking same version stays snoozed
        await controller.checkForUpdates(force: true);
        expect(controller.state.shouldPresentOptionalDialog, isFalse);

        // Newer version resets snooze
        apiClient.onGet = () async => Response(
          requestOptions: RequestOptions(path: '/app-update/policy'),
          data: _policyJson(latestVersion: '1.3.0', latestBuildNumber: 3),
          statusCode: 200,
        );
        final controller2 = createController();
        await controller2.checkForUpdates();
        expect(controller2.state.shouldPresentOptionalDialog, isTrue);
      },
    );

    test('mandatory update required blocks navigation', () async {
      apiClient.onGet = () async => Response(
        requestOptions: RequestOptions(path: '/app-update/policy'),
        data: _policyJson(
          latestVersion: '2.0.0',
          minimumRequiredVersion: '1.5.0',
        ),
        statusCode: 200,
      );

      final controller = createController();
      await controller.checkForUpdates();

      expect(controller.state.status, AppUpdateStatus.mandatoryUpdate);
      expect(controller.state.isBlocking, isTrue);
    });

    test('maintenance mode blocks app', () async {
      apiClient.onGet = () async => Response(
        requestOptions: RequestOptions(path: '/app-update/policy'),
        data: _policyJson(maintenanceMode: true),
        statusCode: 200,
      );

      final controller = createController();
      await controller.checkForUpdates();

      expect(controller.state.status, AppUpdateStatus.maintenance);
      expect(controller.state.isBlocking, isTrue);
    });

    test(
      'backend unavailable fails open when no cached mandatory policy',
      () async {
        apiClient.onGet = () async => throw DioException(
          requestOptions: RequestOptions(path: '/app-update/policy'),
          type: DioExceptionType.connectionError,
        );

        final controller = createController();
        await controller.checkForUpdates();

        expect(controller.state.status, AppUpdateStatus.upToDate);
        expect(controller.state.isBlocking, isFalse);
        expect(controller.state.errorMessage, isNotNull);
      },
    );

    test('prevents multiple simultaneous update check requests', () async {
      final completer = Completer<Response<dynamic>>();
      apiClient.onGet = () => completer.future;

      final controller = createController();
      final f1 = controller.checkForUpdates();
      final f2 = controller.checkForUpdates();

      completer.complete(
        Response(
          requestOptions: RequestOptions(path: '/app-update/policy'),
          data: _policyJson(),
          statusCode: 200,
        ),
      );

      await Future.wait([f1, f2]);
      expect(apiClient.getCount, 1);
    });
  });

  group('Platform Store & In-App Update Flows', () {
    test('store URL unavailable returns storeUrlUnavailable', () async {
      apiClient.onGet = () async => Response(
        requestOptions: RequestOptions(path: '/app-update/policy'),
        data: _policyJson(
          platform: 'ios',
          latestVersion: '2.0.0',
          minimumRequiredVersion: '2.0.0',
          iosStoreUrl: '',
        ),
        statusCode: 200,
      );

      final controller = createController(isIOS: true);
      await controller.checkForUpdates();
      final result = await controller.startUpdate();

      expect(result, UpdateFlowResult.storeUrlUnavailable);
    });

    test('Android update cancelled returns cancelled', () async {
      playClient.availability = PlayUpdateAvailability.available;
      playClient.immediateResult = UpdateFlowResult.cancelled;

      apiClient.onGet = () async => Response(
        requestOptions: RequestOptions(path: '/app-update/policy'),
        data: _policyJson(
          latestVersion: '2.0.0',
          minimumRequiredVersion: '2.0.0',
        ),
        statusCode: 200,
      );

      final controller = createController();
      await controller.checkForUpdates();
      final result = await controller.startUpdate();

      expect(result, UpdateFlowResult.cancelled);
      expect(controller.state.isBlocking, isTrue);
    });

    test('Android update completed rechecks and unblocks', () async {
      playClient.availability = PlayUpdateAvailability.available;
      playClient.immediateResult = UpdateFlowResult.completed;

      apiClient.onGet = () async => Response(
        requestOptions: RequestOptions(path: '/app-update/policy'),
        data: _policyJson(
          latestVersion: '2.0.0',
          minimumRequiredVersion: '2.0.0',
        ),
        statusCode: 200,
      );

      final controller = createController();
      await controller.checkForUpdates();
      expect(controller.state.isBlocking, isTrue);

      // Simulate installed version updated before recheck
      metadata.version = const AppVersion(
        major: 2,
        minor: 0,
        patch: 0,
        buildNumber: 1,
      );
      final result = await controller.startUpdate();

      expect(result, UpdateFlowResult.completed);
      expect(controller.state.status, AppUpdateStatus.upToDate);
      expect(controller.state.isBlocking, isFalse);
    });

    test(
      'app returning from store rechecks and unblocks when updated',
      () async {
        apiClient.onGet = () async => Response(
          requestOptions: RequestOptions(path: '/app-update/policy'),
          data: _policyJson(
            platform: 'ios',
            latestVersion: '2.0.0',
            minimumRequiredVersion: '2.0.0',
          ),
          statusCode: 200,
        );

        final controller = createController(isIOS: true);
        await controller.checkForUpdates();
        final result = await controller.startUpdate();
        expect(result, UpdateFlowResult.storeOpened);
        expect(
          storeLauncher.lastOpenedUrl,
          'https://apps.apple.com/app/id123456',
        );

        // User updates in App Store and returns to app
        metadata.version = const AppVersion(
          major: 2,
          minor: 0,
          patch: 0,
          buildNumber: 1,
        );
        await controller.onAppResumed();

        expect(controller.state.status, AppUpdateStatus.upToDate);
        expect(controller.state.isBlocking, isFalse);
      },
    );
  });

  group('UI Widgets', () {
    testWidgets('UpdateDialog shows Update Now and Later buttons', (
      tester,
    ) async {
      var laterCalled = false;
      var updateCalled = false;
      final policy = AppUpdatePolicy.tryFromJson(
        _policyJson(latestVersion: '1.2.0')['data'] as Map<String, dynamic>,
      )!;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UpdateDialog(
              policy: policy,
              installedVersion: const AppVersion(major: 1, minor: 0, patch: 0),
              onUpdateNow: () async {
                updateCalled = true;
                return UpdateFlowResult.storeOpened;
              },
              onLater: () async {
                laterCalled = true;
              },
            ),
          ),
        ),
      );

      expect(find.text('Update Available'), findsOneWidget);
      expect(find.text('Update Now'), findsOneWidget);
      expect(find.text('Later'), findsOneWidget);

      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();
      expect(laterCalled, isTrue);
      expect(updateCalled, isFalse);
    });

    testWidgets(
      'MandatoryUpdateScreen blocks back navigation and renders Update Now',
      (tester) async {
        var updateTapped = false;
        final policy = AppUpdatePolicy.tryFromJson(
          _policyJson(
                latestVersion: '2.0.0',
                minimumRequiredVersion: '2.0.0',
              )['data']
              as Map<String, dynamic>,
        )!;

        await tester.pumpWidget(
          MaterialApp(
            home: MandatoryUpdateScreen(
              policy: policy,
              installedVersion: const AppVersion(major: 1, minor: 0, patch: 0),
              onUpdateNow: () async {
                updateTapped = true;
                return UpdateFlowResult.storeOpened;
              },
              onRecheck: () async {},
            ),
          ),
        );

        expect(find.text('Update Now'), findsOneWidget);
        expect(find.text('Check Again'), findsOneWidget);
        expect(find.text('Later'), findsNothing);

        final popScope = tester.widget<PopScope>(find.byType(PopScope));
        expect(popScope.canPop, isFalse);

        await tester.tap(find.text('Update Now'));
        await tester.pump();
        expect(updateTapped, isTrue);
      },
    );
  });
}
