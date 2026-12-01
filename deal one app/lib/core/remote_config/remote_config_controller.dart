import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/core/remote_config/remote_app_config.dart';
import 'package:market_space/core/remote_config/remote_config_repository.dart';

class RemoteConfigState {
  final RemoteAppConfig config;
  final bool isRefreshing;
  final DateTime? lastSyncedAt;

  const RemoteConfigState({
    required this.config,
    this.isRefreshing = false,
    this.lastSyncedAt,
  });

  RemoteConfigState copyWith({
    RemoteAppConfig? config,
    bool? isRefreshing,
    DateTime? lastSyncedAt,
  }) {
    return RemoteConfigState(
      config: config ?? this.config,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }
}

final remoteConfigRepositoryProvider = Provider<RemoteConfigRepository>((ref) {
  return RemoteConfigRepository(
    apiClient: ref.watch(apiClientProvider),
    preferencesService: ref.watch(preferencesServiceProvider),
  );
});

final remoteConfigControllerProvider =
    NotifierProvider<RemoteConfigController, RemoteConfigState>(
      RemoteConfigController.new,
    );

class RemoteConfigController extends Notifier<RemoteConfigState> {
  static const Duration _refreshTtl = Duration(minutes: 5);
  bool _inFlight = false;

  @override
  RemoteConfigState build() {
    unawaited(_hydrateFromCache());
    return RemoteConfigState(config: RemoteAppConfig.safeDefaults());
  }

  Future<void> _hydrateFromCache() async {
    final repo = ref.read(remoteConfigRepositoryProvider);
    final cached = await repo.loadCachedConfig();
    final fetchedAt = await repo.getLastFetchedAt();
    state = state.copyWith(config: cached, lastSyncedAt: fetchedAt);
  }

  Future<void> refresh({
    bool force = false,
    String? accountType,
    String? sellerStatus,
  }) async {
    if (_inFlight) return;
    if (!force && state.lastSyncedAt != null) {
      final age = DateTime.now().difference(state.lastSyncedAt!);
      if (age < _refreshTtl) return;
    }

    _inFlight = true;
    state = state.copyWith(isRefreshing: true);
    try {
      final repo = ref.read(remoteConfigRepositoryProvider);
      final fresh = await repo.fetchAndCache(
        accountType: accountType,
        sellerStatus: sellerStatus,
      );
      state = state.copyWith(
        config: fresh,
        isRefreshing: false,
        lastSyncedAt: DateTime.now(),
      );
    } finally {
      _inFlight = false;
      if (state.isRefreshing) {
        state = state.copyWith(isRefreshing: false);
      }
    }
  }
}
