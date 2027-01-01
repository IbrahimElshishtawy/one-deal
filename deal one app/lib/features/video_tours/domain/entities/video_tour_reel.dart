import 'package:flutter/foundation.dart';

/// Top feed switcher tab ("لك" / "متابعة").
enum ReelFeedTab {
  forYou('for_you', 'لك', 'For You'),
  following('following', 'متابعة', 'Following');

  final String apiValue;
  final String labelAr;
  final String labelEn;

  const ReelFeedTab(this.apiValue, this.labelAr, this.labelEn);
}

/// Quick section filter pills shown below the feed switcher.
enum ReelSectionFilter {
  realEstate('real-estate', 'عقارات', 'Real Estate'),
  cars('cars', 'سيارات', 'Cars'),
  appliancesDecor('home-appliances', 'أجهزة وديكور', 'Appliances & Decor'),
  buildingMaterials('building-materials', 'مواد بناء', 'Materials'),
  services('services', 'خدمات وهندسة', 'Services'),
  fashion('fashion', 'أزياء', 'Fashion'),
  all('', 'الكل', 'All');

  final String categorySlug;
  final String labelAr;
  final String labelEn;

  const ReelSectionFilter(this.categorySlug, this.labelAr, this.labelEn);
}

@immutable
class ReelCreator {
  final String id;
  final String displayName;
  final String handle;
  final String? avatarUrl;
  final bool isVerified;
  final String badgeSubtitle;
  final bool isFollowing;

  const ReelCreator({
    required this.id,
    required this.displayName,
    required this.handle,
    this.avatarUrl,
    this.isVerified = true,
    this.badgeSubtitle = 'شركة معتمدة',
    this.isFollowing = false,
  });

  ReelCreator copyWith({bool? isFollowing}) {
    return ReelCreator(
      id: id,
      displayName: displayName,
      handle: handle,
      avatarUrl: avatarUrl,
      isVerified: isVerified,
      badgeSubtitle: badgeSubtitle,
      isFollowing: isFollowing ?? this.isFollowing,
    );
  }
}

@immutable
class LinkedListingCardData {
  final String listingId;
  final String title;
  final String specsSummary;
  final double price;
  final String currency;
  final String? thumbnailUrl;
  final String categorySlug;
  final String locationLabel;

  const LinkedListingCardData({
    required this.listingId,
    required this.title,
    required this.specsSummary,
    required this.price,
    this.currency = 'EGP',
    this.thumbnailUrl,
    this.categorySlug = 'real-estate',
    this.locationLabel = '',
  });

  /// Dynamic vertical-aware CTA label matching Deal One's verticals.
  String ctaLabel({bool isArabic = true}) {
    final slug = categorySlug.toLowerCase();
    if (slug.contains('car') || slug.contains('auto')) {
      return isArabic ? 'احجز فحص' : 'Book Inspection';
    }
    if (slug.contains('appliance') ||
        slug.contains('decor') ||
        slug.contains('material') ||
        slug.contains('fashion')) {
      return isArabic ? 'اطلب الآن' : 'Order Now';
    }
    return isArabic ? 'احجز معاينة' : 'Book Viewing';
  }
}

@immutable
class VideoTourReel {
  final String id;
  final String listingId;
  final String? videoUrl;
  final String? streamUid;
  final String? posterUrl;
  final String caption;
  final String createdAtLabel;
  final int durationSeconds;
  final ReelCreator creator;
  final LinkedListingCardData linkedListing;
  final int likesCount;
  final int commentsCount;
  final int bookmarksCount;
  final int sharesCount;
  final bool isLiked;
  final bool isBookmarked;
  final bool isCertifiedTour;
  final String sectionSlug;
  final String locationLabel;

  const VideoTourReel({
    required this.id,
    required this.listingId,
    this.videoUrl,
    this.streamUid,
    this.posterUrl,
    required this.caption,
    required this.createdAtLabel,
    this.durationSeconds = 45,
    required this.creator,
    required this.linkedListing,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.bookmarksCount = 0,
    this.sharesCount = 0,
    this.isLiked = false,
    this.isBookmarked = false,
    this.isCertifiedTour = true,
    this.sectionSlug = 'real-estate',
    this.locationLabel = '',
  });

  VideoTourReel copyWith({
    ReelCreator? creator,
    int? likesCount,
    int? commentsCount,
    int? bookmarksCount,
    int? sharesCount,
    bool? isLiked,
    bool? isBookmarked,
  }) {
    return VideoTourReel(
      id: id,
      listingId: listingId,
      videoUrl: videoUrl,
      streamUid: streamUid,
      posterUrl: posterUrl,
      caption: caption,
      createdAtLabel: createdAtLabel,
      durationSeconds: durationSeconds,
      creator: creator ?? this.creator,
      linkedListing: linkedListing,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      bookmarksCount: bookmarksCount ?? this.bookmarksCount,
      sharesCount: sharesCount ?? this.sharesCount,
      isLiked: isLiked ?? this.isLiked,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      isCertifiedTour: isCertifiedTour,
      sectionSlug: sectionSlug,
      locationLabel: locationLabel,
    );
  }
}

@immutable
class VideoToursFeedPage {
  final List<VideoTourReel> items;
  final String? nextCursor;
  final bool hasMore;

  const VideoToursFeedPage({
    required this.items,
    this.nextCursor,
    required this.hasMore,
  });
}

@immutable
class ReelComment {
  final String id;
  final String authorName;
  final String? authorAvatarUrl;
  final String text;
  final String createdAtLabel;
  final int likesCount;

  const ReelComment({
    required this.id,
    required this.authorName,
    this.authorAvatarUrl,
    required this.text,
    required this.createdAtLabel,
    this.likesCount = 0,
  });
}
