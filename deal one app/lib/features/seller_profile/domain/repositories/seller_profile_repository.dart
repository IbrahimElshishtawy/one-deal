import 'package:market_space/features/seller_profile/domain/entities/seller_profile.dart';

abstract class SellerProfileRepository {
  Future<SellerProfile> getProfile(String sellerId);

  Future<SellerListingsPageResult> getListings({
    required String sellerId,
    String section = 'all',
    int page = 1,
    int limit = 20,
  });

  Future<SellerReviewsPageResult> getReviews({
    required String sellerId,
    int page = 1,
    int limit = 20,
  });

  Future<bool> toggleFollow({
    required String sellerId,
    required bool currentlyFollowing,
  });

  Future<void> reportSeller({
    required String sellerId,
    required String reason,
  });
}
