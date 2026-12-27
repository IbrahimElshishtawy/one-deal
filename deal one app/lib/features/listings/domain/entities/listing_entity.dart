class ListingMedia {
  final String id;
  final String mediaType;
  final String publicUrl;
  final int sortOrder;

  const ListingMedia({
    required this.id,
    required this.mediaType,
    required this.publicUrl,
    this.sortOrder = 0,
  });
}

class ListingItem {
  final String id;
  final String title;
  final String description;
  final double price;
  final String currency;
  final String condition;
  final String listingKind;
  final String categoryId;
  final String categoryNameAr;
  final String categoryNameEn;
  final String categorySlug;
  final String areaNameAr;
  final String cityNameAr;
  final String governorateNameAr;
  final List<ListingMedia> media;
  final String sellerName;
  final String? sellerAvatarUrl;
  final String? sellerPhone; // Protected by privacy policy; null in public feeds
  final String sellerType;
  final bool isVerified;
  final double? latitude;
  final double? longitude;
  final Map<String, dynamic> attributes;
  final int viewsCount;
  final int favoritesCount;
  final bool isFeatured;
  final DateTime? createdAt;
  final String? accountId;
  final String? ownerUserId;
  /// Orthogonal lifecycle axis 1: draft, pending, approved, rejected
  final String moderationStatus;
  /// Orthogonal lifecycle axis 2: unpublished, published, hidden, archived, expired
  final String publicationStatus;
  /// Orthogonal lifecycle axis 3: available, reserved, sold, rented, out_of_stock, discontinued
  final String availabilityStatus;

  const ListingItem({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    this.currency = 'EGP',
    this.condition = 'USED',
    this.listingKind = 'sale',
    required this.categoryId,
    required this.categoryNameAr,
    required this.categoryNameEn,
    required this.categorySlug,
    required this.areaNameAr,
    required this.cityNameAr,
    required this.governorateNameAr,
    this.media = const [],
    required this.sellerName,
    this.sellerAvatarUrl,
    this.sellerPhone,
    this.sellerType = 'individual',
    this.isVerified = false,
    this.latitude,
    this.longitude,
    this.attributes = const {},
    this.viewsCount = 0,
    this.favoritesCount = 0,
    this.isFeatured = false,
    this.createdAt,
    this.accountId,
    this.ownerUserId,
    this.moderationStatus = 'approved',
    this.publicationStatus = 'published',
    this.availabilityStatus = 'available',
  });

  String? get primaryImageUrl => media.isNotEmpty ? media.first.publicUrl : null;

  String localizedLocation(String langCode) {
    if (cityNameAr.isNotEmpty) {
      return areaNameAr.isNotEmpty ? '$cityNameAr - $areaNameAr' : cityNameAr;
    }
    return governorateNameAr;
  }
}

class HomePromotion {
  final String id;
  final String badgeAr;
  final String badgeEn;
  final String titleAr;
  final String titleEn;
  final String subtitleAr;
  final String subtitleEn;
  final String ctaAr;
  final String ctaEn;
  final String categorySlug;
  final String imageUrl;

  const HomePromotion({
    required this.id,
    required this.badgeAr,
    required this.badgeEn,
    required this.titleAr,
    required this.titleEn,
    required this.subtitleAr,
    required this.subtitleEn,
    required this.ctaAr,
    required this.ctaEn,
    required this.categorySlug,
    required this.imageUrl,
  });
}

class ListingFeed {
  final List<ListingItem> items;
  final String? nextCursor;
  final bool hasMore;

  const ListingFeed({
    required this.items,
    this.nextCursor,
    this.hasMore = false,
  });
}

class ContactRevealResult {
  final String phone;
  final String sellerName;
  final String? whatsappUrl;
  final int remainingDailyQuota;
  final int dailyLimit;

  const ContactRevealResult({
    required this.phone,
    required this.sellerName,
    this.whatsappUrl,
    required this.remainingDailyQuota,
    required this.dailyLimit,
  });
}
