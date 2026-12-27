import 'package:flutter/foundation.dart';
import 'package:market_space/core/widgets/cards/models/listing_card_view_data.dart';

enum SellerProfileTab {
  listings('الإعلانات'),
  reviews('التقييمات'),
  about('عن المتجر');

  final String labelAr;
  const SellerProfileTab(this.labelAr);
}

@immutable
class SellerSectionChip {
  final String slug;
  final String labelAr;

  const SellerSectionChip({required this.slug, required this.labelAr});

  static const SellerSectionChip all = SellerSectionChip(
    slug: 'all',
    labelAr: 'الكل',
  );
}

@immutable
class SellerProfile {
  final String id;
  final String? ownerUserId;
  final String name;
  final String? avatarUrl;
  final String? coverUrl;
  final bool isVerified;
  final String accountTypeLabel;
  final String locationText;
  final bool isOnline;
  final String responseTimeText;
  final double rating;
  final int reviewsCount;
  final int activeListingsCount;
  final int followersCount;
  final bool isFollowing;
  final String bio;
  final String workingHours;
  final String? phone;
  final double? latitude;
  final double? longitude;
  final List<SellerSectionChip> activeSections;
  final String memberSinceLabel;

  const SellerProfile({
    required this.id,
    this.ownerUserId,
    required this.name,
    this.avatarUrl,
    this.coverUrl,
    this.isVerified = true,
    this.accountTypeLabel = 'شركة معتمدة',
    this.locationText = 'القاهرة، مصر',
    this.isOnline = true,
    this.responseTimeText = 'يرد خلال 15 دقيقة',
    this.rating = 4.9,
    this.reviewsCount = 0,
    this.activeListingsCount = 0,
    this.followersCount = 0,
    this.isFollowing = false,
    this.bio = '',
    this.workingHours = 'السبت – الخميس • 9:00 ص – 9:00 م',
    this.phone,
    this.latitude,
    this.longitude,
    this.activeSections = const [SellerSectionChip.all],
    this.memberSinceLabel = 'عضو منذ 2024',
  });

  SellerProfile copyWith({bool? isFollowing, int? followersCount}) {
    return SellerProfile(
      id: id,
      ownerUserId: ownerUserId,
      name: name,
      avatarUrl: avatarUrl,
      coverUrl: coverUrl,
      isVerified: isVerified,
      accountTypeLabel: accountTypeLabel,
      locationText: locationText,
      isOnline: isOnline,
      responseTimeText: responseTimeText,
      rating: rating,
      reviewsCount: reviewsCount,
      activeListingsCount: activeListingsCount,
      followersCount: followersCount ?? this.followersCount,
      isFollowing: isFollowing ?? this.isFollowing,
      bio: bio,
      workingHours: workingHours,
      phone: phone,
      latitude: latitude,
      longitude: longitude,
      activeSections: activeSections,
      memberSinceLabel: memberSinceLabel,
    );
  }
}

@immutable
class SellerReview {
  final String id;
  final String reviewerName;
  final String? reviewerAvatar;
  final double rating;
  final String comment;
  final String createdAtLabel;

  const SellerReview({
    required this.id,
    required this.reviewerName,
    this.reviewerAvatar,
    required this.rating,
    required this.comment,
    required this.createdAtLabel,
  });
}

@immutable
class SellerListingsPageResult {
  final List<ListingCardViewData> items;
  final int page;
  final bool hasMore;

  const SellerListingsPageResult({
    required this.items,
    required this.page,
    required this.hasMore,
  });
}

@immutable
class SellerReviewsPageResult {
  final List<SellerReview> items;
  final int page;
  final bool hasMore;

  const SellerReviewsPageResult({
    required this.items,
    required this.page,
    required this.hasMore,
  });
}
