import 'package:market_space/features/seller_profile/data/datasources/seller_profile_remote_datasource.dart';
import 'package:market_space/features/seller_profile/domain/entities/seller_profile.dart';
import 'package:market_space/features/seller_profile/domain/repositories/seller_profile_repository.dart';

class SellerProfileRepositoryImpl implements SellerProfileRepository {
  final SellerProfileRemoteDataSource remoteDataSource;

  const SellerProfileRepositoryImpl({required this.remoteDataSource});

  @override
  Future<SellerProfile> getProfile(String sellerId) =>
      remoteDataSource.getProfile(sellerId);

  @override
  Future<SellerListingsPageResult> getListings({
    required String sellerId,
    String section = 'all',
    int page = 1,
    int limit = 20,
  }) => remoteDataSource.getListings(
    sellerId: sellerId,
    section: section,
    page: page,
    limit: limit,
  );

  @override
  Future<SellerReviewsPageResult> getReviews({
    required String sellerId,
    int page = 1,
    int limit = 20,
  }) => remoteDataSource.getReviews(
    sellerId: sellerId,
    page: page,
    limit: limit,
  );

  @override
  Future<bool> toggleFollow({
    required String sellerId,
    required bool currentlyFollowing,
  }) => remoteDataSource.toggleFollow(
    sellerId: sellerId,
    currentlyFollowing: currentlyFollowing,
  );

  @override
  Future<void> reportSeller({
    required String sellerId,
    required String reason,
  }) => remoteDataSource.reportSeller(sellerId: sellerId, reason: reason);
}
