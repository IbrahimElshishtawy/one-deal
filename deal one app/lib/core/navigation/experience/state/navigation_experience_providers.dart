import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/navigation/domain/account_capabilities.dart';
import 'package:market_space/core/navigation/experience/data/navigation_experience_repository.dart';
import 'package:market_space/core/navigation/experience/domain/navigation_experience_models.dart';
import 'package:market_space/core/navigation/experience/engine/navigation_experience_engine.dart';
import 'package:market_space/core/navigation/experience/engine/navigation_safe_defaults.dart';
import 'package:market_space/core/navigation/providers/section_navigation_provider.dart';
import 'package:market_space/core/providers/core_providers.dart';

@immutable
class NavigationExperienceState {
  final NavigationExperienceConfig config;
  final NavigationLoadStatus status;
  final DateTime? lastSyncedAt;
  final String? errorMessage;
  final bool isStale;

  const NavigationExperienceState({
    required this.config,
    this.status = NavigationLoadStatus.initial,
    this.lastSyncedAt,
    this.errorMessage,
    this.isStale = false,
  });

  NavigationExperienceState copyWith({
    NavigationExperienceConfig? config,
    NavigationLoadStatus? status,
    DateTime? lastSyncedAt,
    String? errorMessage,
    bool clearError = false,
    bool? isStale,
  }) {
    return NavigationExperienceState(
      config: config ?? this.config,
      status: status ?? this.status,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      isStale: isStale ?? this.isStale,
    );
  }
}

final navigationExperienceEngineProvider = Provider<NavigationExperienceEngine>((ref) {
  return NavigationExperienceEngine();
});

final navigationExperienceRepositoryProvider = Provider<NavigationExperienceRepository>((ref) {
  return NavigationExperienceRepository(
    apiClient: ref.watch(apiClientProvider),
    preferencesService: ref.watch(preferencesServiceProvider),
  );
});

final navigationExperienceControllerProvider =
    NotifierProvider<NavigationExperienceController, NavigationExperienceState>(
  NavigationExperienceController.new,
);

class NavigationExperienceController extends Notifier<NavigationExperienceState> {
  static const Duration _refreshTtl = Duration(minutes: 3);
  bool _inFlight = false;
  CancelToken? _activeCancelToken;

  @override
  NavigationExperienceState build() {
    ref.onDispose(() {
      _activeCancelToken?.cancel('disposed');
    });
    unawaited(_hydrateAndRefresh());
    return NavigationExperienceState(
      config: NavigationSafeDefaults.build(),
      status: NavigationLoadStatus.initial,
    );
  }

  Future<void> _hydrateAndRefresh() async {
    final repo = ref.read(navigationExperienceRepositoryProvider);
    final cached = await repo.loadCachedConfig();
    if (cached != null) {
      state = state.copyWith(
        config: cached,
        status: NavigationLoadStatus.offlineCached,
        isStale: true,
      );
    }
    await refresh();
  }

  Future<void> refresh({
    bool force = false,
    String? sectionSlug,
    String? role,
  }) async {
    if (_inFlight) return;
    if (!force && state.lastSyncedAt != null) {
      if (DateTime.now().difference(state.lastSyncedAt!) < _refreshTtl) {
        return;
      }
    }

    _inFlight = true;
    _activeCancelToken?.cancel('superseded');
    _activeCancelToken = CancelToken();

    state = state.copyWith(status: NavigationLoadStatus.loading, clearError: true);

    try {
      final repo = ref.read(navigationExperienceRepositoryProvider);
      final result = await repo.fetchConfig(
        sectionSlug: sectionSlug,
        role: role,
        cancelToken: _activeCancelToken,
      );
      state = state.copyWith(
        config: result.config,
        status: NavigationLoadStatus.ready,
        lastSyncedAt: DateTime.now(),
        isStale: false,
        clearError: true,
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) return;
      final isNetworkError = e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout;
      final hasCached = state.config.version > 0 && state.config.etag != 'local-safe-defaults-v1';
      state = state.copyWith(
        status: hasCached
            ? NavigationLoadStatus.offlineCached
            : (isNetworkError ? NavigationLoadStatus.offlineDefaults : NavigationLoadStatus.error),
        isStale: true,
        errorMessage: isNetworkError
            ? 'لا يوجد اتصال بالإنترنت — يتم استخدام الإعدادات المحلية الآمنة.'
            : 'تعذر تحديث إعدادات التنقل من الخادم.',
      );
      unawaited(
        ref.read(navigationExperienceRepositoryProvider).reportDiagnostic(
              NavigationDiagnosticEvent(
                code: isNetworkError ? 'NETWORK_OFFLINE' : 'CONFIG_FETCH_FAILED',
                message: e.message ?? 'Navigation config fetch error',
                sectionSlug: sectionSlug,
                timestamp: DateTime.now().toUtc(),
              ),
            ),
      );
    } catch (e) {
      state = state.copyWith(
        status: NavigationLoadStatus.offlineDefaults,
        isStale: true,
        errorMessage: 'تم الرجوع إلى الإعدادات الافتراضية الآمنة.',
      );
      unawaited(
        ref.read(navigationExperienceRepositoryProvider).reportDiagnostic(
              NavigationDiagnosticEvent(
                code: 'CONFIG_PARSE_ERROR',
                message: e.toString(),
                sectionSlug: sectionSlug,
                timestamp: DateTime.now().toUtc(),
              ),
            ),
      );
    } finally {
      _inFlight = false;
    }
  }
}

/// Unified per-section Buyer/Seller role override across all 6 sections.
final sectionRoleModeProvider =
    StateProvider.family<AppUserRole?, String>((ref, sectionSlug) => null);

/// Remembers the last visited route per section so switching sections restores state.
final sectionLastRouteProvider =
    StateProvider.family<String?, String>((ref, sectionSlug) => null);

/// Resolved Global Drawer items (Remote Config + Safe Defaults + Capability Filter).
final resolvedGlobalDrawerProvider = Provider<ResolvedNavigationSlice>((ref) {
  final engine = ref.watch(navigationExperienceEngineProvider);
  final navState = ref.watch(navigationExperienceControllerProvider);
  final capabilities = ref.watch(accountCapabilitiesProvider);
  return engine.resolveGlobalDrawer(
    config: navState.config,
    capabilities: capabilities,
  );
});

/// Resolved Section Drawer items for a given section slug.
final resolvedSectionDrawerProvider =
    Provider.family<ResolvedNavigationSlice, String>((ref, sectionSlug) {
  final section = MarketplaceSection.fromSlug(sectionSlug);
  final engine = ref.watch(navigationExperienceEngineProvider);
  final navState = ref.watch(navigationExperienceControllerProvider);
  final capabilities = ref.watch(accountCapabilitiesProvider);
  final override = ref.watch(sectionRoleModeProvider(section.slug));
  final requestedRole = override ??
      (capabilities.hasCapability(NavigationCapability.verifiedSeller)
          ? AppUserRole.seller
          : AppUserRole.buyer);

  return engine.resolveSectionDrawer(
    config: navState.config,
    section: section,
    requestedRole: requestedRole,
    capabilities: capabilities,
  );
});

/// Resolved Section Bottom Navigation (5 items) for a given section slug.
final resolvedSectionBottomNavProvider =
    Provider.family<ResolvedNavigationSlice, String>((ref, sectionSlug) {
  final section = MarketplaceSection.fromSlug(sectionSlug);
  final engine = ref.watch(navigationExperienceEngineProvider);
  final navState = ref.watch(navigationExperienceControllerProvider);
  final capabilities = ref.watch(accountCapabilitiesProvider);
  final override = ref.watch(sectionRoleModeProvider(section.slug));
  final requestedRole = override ??
      (capabilities.hasCapability(NavigationCapability.verifiedSeller)
          ? AppUserRole.seller
          : AppUserRole.buyer);

  return engine.resolveSectionBottomNav(
    config: navState.config,
    section: section,
    requestedRole: requestedRole,
    capabilities: capabilities,
  );
});

/// Active MaintenanceRule (if any) for a given section slug.
final activeMaintenanceRuleProvider =
    Provider.family<MaintenanceRule?, String>((ref, sectionSlug) {
  final section = MarketplaceSection.fromSlug(sectionSlug);
  final engine = ref.watch(navigationExperienceEngineProvider);
  final navState = ref.watch(navigationExperienceControllerProvider);
  final override = ref.watch(sectionRoleModeProvider(section.slug));
  return engine.resolveActiveMaintenance(
    config: navState.config,
    section: section,
    role: override ?? AppUserRole.buyer,
  );
});
