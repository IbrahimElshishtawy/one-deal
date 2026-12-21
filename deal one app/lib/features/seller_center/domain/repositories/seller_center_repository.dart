import 'package:market_space/features/seller_center/domain/entities/my_ads_models.dart';
import 'package:market_space/features/seller_center/domain/entities/property_workspace_models.dart';
import 'package:market_space/features/seller_center/domain/entities/seller_center_entities.dart';

abstract class SellerCenterRepository {
  Future<SellerDashboardEntity> getDashboard({String? categorySlug});

  Future<({List<SellerListingItemEntity> items, int total, int totalPages})>
      getSellerListings({
    String? status,
    String? availability,
    String? categoryId,
    String? categorySlug,
    String? subcategoryId,
    double? minPrice,
    double? maxPrice,
    String? createdFrom,
    String? createdTo,
    String? expiresBefore,
    String? search,
    String? sort,
    int page = 1,
    int limit = 20,
  });

  Future<SellerListingDetailEntity> getSellerListingDetail(String listingId);
  Future<PropertyWorkspaceEntity> getPropertyWorkspace(String listingId);
  Future<PropertyInterestedEntity> getPropertyInterested(
    String listingId, {
    String section = 'all',
    int limit = 20,
  });
  Future<String> initiatePropertyOutreach(
    String listingId, {
    required String buyerUserId,
    required String message,
    double? offerPrice,
    String? idempotencyKey,
  });
  Future<CloseDealResultEntity> closePropertyDeal(
    String listingId, {
    required String dealType,
    required bool viaDealOne,
    required double finalPrice,
    String? buyerUserId,
    String? buyerName,
    String? notes,
    String? idempotencyKey,
  });
  Future<MyAdsStatusCounts> getSellerListingsStats({String? categorySlug});
  Future<ListingAnalyticsEntity> getListingAnalytics(String listingId);
  Future<String> duplicateListingAsDraft(String listingId);
  Future<void> renewListing(String listingId);
  Future<({int succeeded, int failed})> bulkListingAction({
    required String action,
    required List<String> listingIds,
  });

  Future<void> updateListingPublicationStatus(String listingId, String status);
  Future<void> updateListingAvailability(String listingId, String availability);
  Future<void> submitListingForModeration(String listingId);
  Future<void> updateListingDetails(
    String listingId, {
    String? title,
    String? description,
    double? price,
    List<String>? mediaKeys,
    String? city,
    String? governorate,
    String? district,
    String? fullAddress,
    int? availableQuantity,
    Map<String, dynamic>? attributes,
  });
  Future<void> deleteListing(String listingId);

  Future<SellerInteractionsResultEntity> getInteractions({
    String? listingId,
    String? categorySlug,
    String? type,
    int page = 1,
    int limit = 20,
  });

  Future<List<SellerInboxConversationEntity>> getSellerConversations({
    String? listingId,
    String? categorySlug,
    String? search,
    bool unreadOnly = false,
    int page = 1,
    int limit = 20,
  });

  Future<List<SellerDealEntity>> getDeals({
    SellerDealStatus? status,
    String? categorySlug,
    String? search,
    int page = 1,
    int limit = 20,
  });

  Future<SellerDealEntity> createDeal({
    required String listingId,
    required String customerName,
    String? customerReference,
    double? agreedPrice,
    SellerDealStatus status = SellerDealStatus.newInquiry,
    String? notes,
  });

  Future<SellerDealEntity> updateDeal(
    String dealId, {
    SellerDealStatus? status,
    double? agreedPrice,
    String? notes,
  });

  Future<void> deleteDeal(String dealId);

  Future<SellerAnalyticsEntity> getAnalytics({
    String range = '30d',
    String? categorySlug,
  });
}
