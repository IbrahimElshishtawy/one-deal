import 'package:market_space/features/main_hub/domain/entities/main_home_entities.dart';
import 'package:market_space/features/main_hub/domain/repositories/main_home_repository.dart';

/// Single-responsibility UseCase: Load Flagship Main Home Feed.
class GetMainHomeFeedUseCase {
  final MainHomeRepository _repository;

  const GetMainHomeFeedUseCase(this._repository);

  Future<MainHomeFeed> call({
    int? governorateId,
    int? cityId,
    bool forceRefresh = false,
  }) {
    return _repository.getMainHomeFeed(
      governorateId: governorateId,
      cityId: cityId,
      forceRefresh: forceRefresh,
    );
  }
}

/// Single-responsibility UseCase: Fetch filtered & paginated latest global listings.
class GetLatestGlobalListingsUseCase {
  final MainHomeRepository _repository;

  const GetLatestGlobalListingsUseCase(this._repository);

  Future<GlobalListingsPage> call({
    required GlobalFilterState filters,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
  }) {
    return _repository.getLatestGlobalListings(
      filters: filters,
      governorateId: governorateId,
      cityId: cityId,
      cursor: cursor,
      limit: limit,
    );
  }
}

/// Single-responsibility UseCase: Search global listings across all verticals.
class SearchGlobalListingsUseCase {
  final MainHomeRepository _repository;

  const SearchGlobalListingsUseCase(this._repository);

  Future<GlobalListingsPage> call({
    required String query,
    String? sectionSlug,
    int? governorateId,
    int? cityId,
    String? cursor,
    int limit = 12,
  }) {
    return _repository.searchGlobalListings(
      query: query,
      sectionSlug: sectionSlug,
      governorateId: governorateId,
      cityId: cityId,
      cursor: cursor,
      limit: limit,
    );
  }
}
