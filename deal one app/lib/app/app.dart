import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/constants/app_constants.dart';
import 'package:market_space/core/providers/app_settings_providers.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/routing/route_guards.dart';
import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/core/theme/app_theme_data.dart';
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

class _MarketSpaceAppState extends ConsumerState<MarketSpaceApp> {
  late final GoRouter _router;
  final _SessionRefreshNotifier _refreshNotifier = _SessionRefreshNotifier();
  ProviderSubscription<dynamic>? _sessionSubscription;

  @override
  void initState() {
    super.initState();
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
    _sessionSubscription = ref.listenManual(sessionProvider, (_, _) {
      _refreshNotifier.notify();
    });
    _router =
        widget.customRouter ??
        AppRouter.createRouter(
          routeGuard: routeGuard,
          refreshListenable: _refreshNotifier,
          initialLocation: initialRoute,
        );
    Future<void>.microtask(() async {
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
  void dispose() {
    _sessionSubscription?.close();
    _refreshNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentLocale = ref.watch(appLocaleProvider);
    final currentThemeMode = ref.watch(appThemeModeProvider);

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
              child: child ?? const SizedBox.shrink(),
            ),
          );
        },
        localizationsDelegates: AppLocalization.localizationsDelegates,
        supportedLocales: AppLocalization.supportedLocales,
      ),
    );
  }
}
