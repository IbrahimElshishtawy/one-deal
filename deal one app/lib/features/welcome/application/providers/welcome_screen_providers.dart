import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/welcome/data/repositories/welcome_screen_repository.dart';
import 'package:market_space/features/welcome/domain/entities/welcome_screen_config.dart';

final welcomeScreenRepositoryProvider = Provider<WelcomeScreenRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final prefs = ref.watch(preferencesServiceProvider);
  return WelcomeScreenRepository(apiClient: apiClient, prefs: prefs);
});

class WelcomeScreenNotifier extends AsyncNotifier<WelcomeScreenConfig> {
  @override
  Future<WelcomeScreenConfig> build() async {
    final repo = ref.watch(welcomeScreenRepositoryProvider);
    return repo.fetchPublished();
  }

  Future<void> refresh({bool forceRefresh = true}) async {
    final repo = ref.read(welcomeScreenRepositoryProvider);
    state = await AsyncValue.guard(
      () => repo.fetchPublished(forceRefresh: forceRefresh),
    );
  }
}

final welcomeScreenProvider =
    AsyncNotifierProvider<WelcomeScreenNotifier, WelcomeScreenConfig>(
      WelcomeScreenNotifier.new,
    );

final welcomeComponentProvider =
    FutureProvider.family<WelcomeComponent?, String>((ref, componentId) async {
      final repo = ref.watch(welcomeScreenRepositoryProvider);
      return repo.fetchComponent(componentId);
    });
