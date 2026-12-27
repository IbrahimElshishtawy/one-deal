import 'package:market_space/features/seller_profile/domain/entities/seller_profile.dart';
import 'package:market_space/features/seller_profile/domain/repositories/seller_profile_repository.dart';

class GetSellerProfileUseCase {
  final SellerProfileRepository _repository;
  const GetSellerProfileUseCase(this._repository);

  Future<SellerProfile> call(String sellerId) =>
      _repository.getProfile(sellerId);
}

class GetSellerListingsUseCase {
  final SellerProfileRepository _repository;
  const GetSellerListingsUseCase(this._repository);

  Future<SellerListingsPageResult> call({
    required String sellerId,
    String section = 'all',
    int page = 1,
    int limit = 20,
  }) => _repository.getListings(
    sellerId: sellerId,
    section: section,
    page: page,
    limit: limit,
  );
}

class GetSellerReviewsUseCase {
  final SellerProfileRepository _repository;
  const GetSellerReviewsUseCase(this._repository);

  Future<SellerReviewsPageResult> call({
    required String sellerId,
    int page = 1,
    int limit = 20,
  }) => _repository.getReviews(sellerId: sellerId, page: page, limit: limit);
}

class ToggleFollowSellerUseCase {
  final SellerProfileRepository _repository;
  const ToggleFollowSellerUseCase(this._repository);

  Future<bool> call({
    required String sellerId,
    required bool currentlyFollowing,
  }) => _repository.toggleFollow(
    sellerId: sellerId,
    currentlyFollowing: currentlyFollowing,
  );
}

class ReportSellerUseCase {
  final SellerProfileRepository _repository;
  const ReportSellerUseCase(this._repository);

  Future<void> call({required String sellerId, required String reason}) =>
      _repository.reportSeller(sellerId: sellerId, reason: reason);
}
