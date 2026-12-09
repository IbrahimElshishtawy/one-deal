import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/main_hub/data/repositories/home_cms_repository.dart';
import 'package:market_space/features/main_hub/domain/entities/home_cms_config.dart';

final homeCmsRepositoryProvider = Provider<HomeCmsRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final prefs = ref.watch(preferencesServiceProvider);
  return HomeCmsRepository(apiClient, prefs);
});

class HomeCmsConfigNotifier extends AsyncNotifier<HomeCmsConfigModel> {
  @override
  Future<HomeCmsConfigModel> build() async {
    final repo = ref.watch(homeCmsRepositoryProvider);
    return repo.fetchPublishedConfig();
  }

  Future<void> refresh() async {
    final repo = ref.read(homeCmsRepositoryProvider);
    final updated = await repo.fetchPublishedConfig(forceRefresh: true);
    state = AsyncData(updated);
  }
}

final homeCmsConfigProvider =
    AsyncNotifierProvider<HomeCmsConfigNotifier, HomeCmsConfigModel>(
  HomeCmsConfigNotifier.new,
);
