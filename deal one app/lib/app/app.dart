import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/constants/app_constants.dart';
import 'package:market_space/core/providers/app_settings_providers.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_guards.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_theme_data.dart';
import 'package:market_space/core/ota/ota_restart_banner.dart';
import 'package:market_space/core/ota/ota_update_controller.dart';
import 'package:market_space/core/remote_config/remote_config_controller.dart';
import 'package:market_space/core/update/app_update_controller.dart';
import 'package:market_space/core/update/mandatory_update_screen.dart';
import 'package:market_space/core/update/update_dialog.dart';
import 'package:market_space/features/settings/application/providers/user_settings_providers.dart';
import 'package:market_space/app/app_dependencies.dart';
import 'package:market_space/app/app_localization.dart';
import 'package:market_space/app/app_router.dart';
import 'package:market_space/app/safe_vertical_caret_actions.dart';

class MarketSpaceApp extends ConsumerStatefulWidget {
  final AppDependencies dependencies;
  final GoRouter? customRouter;

  const MarketSpaceApp({
    super.key,
    required this.dependencies,
    this.customRouter,
  });

  @override
  ConsumerState<MarketSpaceApp> createState() => _MarketSpaceAppState();
}

class _SessionRefreshNotifier extends ChangeNotifier {
  void notify() => notifyListeners();
}

class _MarketSpaceAppState extends ConsumerState<MarketSpaceApp>
    with WidgetsBindingObserver {
  late final GoRouter _router;
  final _SessionRefreshNotifier _refreshNotifier = _SessionRefreshNotifier();
  ProviderSubscription<dynamic>? _sessionSubscription;
  ProviderSubscription<AppUpdateState>? _updateSubscription;
  bool _isOptionalDialogOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final appConfig = ref.read(appConfigProvider);
    final initialRoute =
        (appConfig.startOnHome || widget.dependencies.hasStoredSession)
        ? RouteNames.root
        : (widget.dependencies.onboardingCompleted
              ? RouteNames.login
              : RouteNames.onboarding);
    final routeGuard = SessionRouteGuard(
      tokenProvider: ref.read(tokenProvider),
      isAuthenticatedProvider: () => ref.read(sessionProvider).isAuthenticated,
    );
    _sessionSubscription = ref.listenManual(sessionProvider, (_, next) {
      _refreshNotifier.notify();
      unawaited(
        ref
            .read(remoteConfigControllerProvider.notifier)
            .refresh(
              force: true,
              accountType: next.isAuthenticated ? 'buyer' : 'guest',
            ),
      );
    });
    _updateSubscription = ref.listenManual(appUpdateControllerProvider, (
      _,
      next,
    ) {
      if (next.shouldPresentOptionalDialog &&
          !next.isBlocking &&
          !_isOptionalDialogOpen &&
          next.policy != null) {
        _presentOptionalUpdateDialog(next);
      }
    });
    _router =
        widget.customRouter ??
        AppRouter.createRouter(
          routeGuard: routeGuard,
          refreshListenable: _refreshNotifier,
          initialLocation: initialRoute,
        );
    Future<void>.microtask(() async {
      unawaited(
        ref.read(otaUpdateControllerProvider.notifier).checkForOtaUpdate(),
      );
      unawaited(
        ref.read(remoteConfigControllerProvider.notifier).refresh(force: true),
      );
      await ref.read(appUpdateControllerProvider.notifier).checkForUpdates();
      if (!mounted) return;
      await ref.read(sessionProvider.notifier).restoreSession();
      if (!mounted) return;
      final isAuthenticated = ref.read(sessionProvider).isAuthenticated;
      if (isAuthenticated) {
        try {
          final remote = await ref
              .read(userSettingsRepositoryProvider)
              .getUserSettings();
          if (mounted) {
            await ref
                .read(appLocaleProvider.notifier)
                .applyFromBackend(remote.preferredLanguage);
            await ref
                .read(appThemeModeProvider.notifier)
                .applyFromBackend(remote.preferredTheme);
          }
        } catch (_) {
          // Keep locally persisted preferences when offline.
        }
      }
      if (!mounted) return;
      if (isAuthenticated && initialRoute != RouteNames.root) {
        _router.go(RouteNames.root);
      } else if (!isAuthenticated &&
          !appConfig.startOnHome &&
          widget.dependencies.hasStoredSession) {
        _router.go(
          widget.dependencies.onboardingCompleted
              ? RouteNames.login
              : RouteNames.onboarding,
        );
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ref.read(appUpdateControllerProvider.notifier).onAppResumed();
      unawaited(ref.read(remoteConfigControllerProvider.notifier).refresh());
      unawaited(
        ref.read(otaUpdateControllerProvider.notifier).checkForOtaUpdate(),
      );
    }
  }

  void _presentOptionalUpdateDialog(AppUpdateState updateState) {
    final policy = updateState.policy;
    if (policy == null) return;
    _isOptionalDialogOpen = true;
    ref.read(appUpdateControllerProvider.notifier).markOptionalDialogShown();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final navContext = _router.routerDelegate.navigatorKey.currentContext;
      if (!mounted || navContext == null) {
        _isOptionalDialogOpen = false;
        return;
      }
      try {
        await showDialog<void>(
          context: navContext,
          barrierDismissible: true,
          builder: (_) => UpdateDialog(
            policy: policy,
            installedVersion: updateState.installedVersion,
            onUpdateNow: () =>
                ref.read(appUpdateControllerProvider.notifier).startUpdate(),
            onLater: () => ref
                .read(appUpdateControllerProvider.notifier)
                .snoozeOptionalUpdate(),
          ),
        );
      } finally {
        _isOptionalDialogOpen = false;
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _updateSubscription?.close();
    _sessionSubscription?.close();
    _refreshNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentLocale = ref.watch(appLocaleProvider);
    final currentThemeMode = ref.watch(appThemeModeProvider);
    final updateState = ref.watch(appUpdateControllerProvider);
    final otaState = ref.watch(otaUpdateControllerProvider);

    return AppDependenciesScope(
      dependencies: widget.dependencies,
      child: MaterialApp.router(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        routerConfig: _router,
        locale: currentLocale,
        themeMode: currentThemeMode,
        theme: AppThemeData.lightTheme,
        darkTheme: AppThemeData.darkTheme,
        builder: (context, child) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle(
              statusBarColor: Colors.transparent,
              statusBarIconBrightness: isDark
                  ? Brightness.light
                  : Brightness.dark,
              statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
              systemNavigationBarColor: isDark
                  ? Theme.of(context).colorScheme.surface
                  : Theme.of(context).scaffoldBackgroundColor,
              systemNavigationBarIconBrightness: isDark
                  ? Brightness.light
                  : Brightness.dark,
            ),
            child: SafeVerticalCaretActions(
              child: updateState.isBlocking && updateState.policy != null
                  ? MandatoryUpdateScreen(
                      policy: updateState.policy!,
                      installedVersion: updateState.installedVersion,
                      isMaintenance:
                          updateState.status == AppUpdateStatus.maintenance,
                      isUpdating: updateState.isUpdating,
                      lastFlowResult: updateState.lastFlowResult,
                      onUpdateNow: () => ref
                          .read(appUpdateControllerProvider.notifier)
                          .startUpdate(),
                      onRecheck: () => ref
                          .read(appUpdateControllerProvider.notifier)
                          .checkForUpdates(force: true),
                    )
                  : Stack(
                      children: [
                        child ?? const SizedBox.shrink(),
                        if (otaState.shouldShowRestartBanner)
                          OtaRestartBanner(
                            nextPatchNumber: otaState.nextPatchNumber,
                            onDismiss: () => ref
                                .read(otaUpdateControllerProvider.notifier)
                                .dismissRestartBanner(),
                            onCloseToApply: OtaRestartBanner.closeAppForRestart,
                          ),
                      ],
                    ),
            ),
          );
        },
        localizationsDelegates: AppLocalization.localizationsDelegates,
        supportedLocales: AppLocalization.supportedLocales,
      ),
    );
  }
}
