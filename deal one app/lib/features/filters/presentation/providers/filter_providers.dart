import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:market_space/core/providers/core_providers.dart';
import 'package:market_space/features/filters/data/repositories/filters_repository.dart';
import 'package:market_space/features/filters/domain/models/filter_models.dart';

final filtersRepositoryProvider = Provider<FiltersRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return FiltersRepository(apiClient: apiClient);
});

/// Fetches the latest published filter definitions, groups, options, conditions,
/// universal filters, and category-specific sort options for a category slug.
final publishedFilterConfigProvider =
    FutureProvider.family<PublishedFilterConfigModel, String?>((ref, categorySlug) async {
  final repo = ref.watch(filtersRepositoryProvider);
  return repo.getPublishedConfig(categorySlug: categorySlug);
});

final savedSearchesProvider = FutureProvider<List<SavedSearchModel>>((ref) async {
  final repo = ref.watch(filtersRepositoryProvider);
  return repo.listSavedSearches();
});
