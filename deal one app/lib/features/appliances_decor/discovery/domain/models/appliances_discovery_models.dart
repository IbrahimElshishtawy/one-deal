import 'package:market_space/features/listings/domain/entities/listing_entity.dart';

/// Product item returned by the Appliances & Decor Discovery API.
/// Carries natural image aspect ratio and explicit sponsored separation.
class DiscoveryProductItem {
  final ListingItem listing;
  final double? aspectRatio;
  final double? originalPrice;
  final int discountPercent;
  final bool isSponsored;
  final double discoveryScore;

  const DiscoveryProductItem({
    required this.listing,
    this.aspectRatio,
    this.originalPrice,
    this.discountPercent = 0,
    this.isSponsored = false,
    this.discoveryScore = 0,
  });

  String get id => listing.id;

  bool get hasRealDiscount =>
      originalPrice != null && originalPrice! > listing.price && discountPercent > 0;

  /// Natural aspect ratio for Masonry layout:
  /// Uses real media metadata when available; otherwise derives a natural,
  /// deterministic portrait/square/tall ratio per product ID so cards vary
  /// organically without cropping or forcing uniform heights.
  double get effectiveAspectRatio {
    if (aspectRatio != null && aspectRatio! >= 0.65 && aspectRatio! <= 1.45) {
      return aspectRatio!;
    }
    const presets = <double>[0.78, 0.92, 1.0, 0.72, 1.08, 0.85];
    final hash = listing.id.codeUnits.fold<int>(0, (acc, c) => (acc * 31 + c) & 0x7fffffff);
    return presets[hash % presets.length];
  }

  factory DiscoveryProductItem.fromJson(Map<String, dynamic> json) {
    final rawMedia = (json['media'] as List?) ?? const [];
    final media = <ListingMedia>[];
    for (var i = 0; i < rawMedia.length; i++) {
      final m = rawMedia[i];
      if (m is Map<String, dynamic>) {
        final url = (m['publicUrl'] ?? m['url'] ?? '').toString().trim();
        if (url.isNotEmpty) {
          media.add(
            ListingMedia(
              id: (m['id'] ?? 'm_$i').toString(),
              mediaType: (m['mediaType'] ?? 'image').toString(),
              publicUrl: url,
              sortOrder: (m['sortOrder'] as num?)?.toInt() ?? i,
            ),
          );
        }
      }
    }
    final primaryUrl = (json['primaryImageUrl'] ?? '').toString().trim();
    if (media.isEmpty && primaryUrl.isNotEmpty) {
      media.add(
        ListingMedia(
          id: 'primary',
          mediaType: 'image',
          publicUrl: primaryUrl,
        ),
      );
    }

    final cat = (json['category'] as Map<String, dynamic>?) ?? const {};
    final attrs = Map<String, dynamic>.from(
      (json['attributes'] as Map?) ?? const {},
    );
    final origPrice = (json['originalPrice'] as num?)?.toDouble();
    if (origPrice != null && origPrice > 0) {
      attrs['originalPrice'] = origPrice;
    }

    final listing = ListingItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0,
      currency: (json['currency'] ?? 'EGP').toString(),
      condition: (json['condition'] ?? 'NEW').toString(),
      listingKind: 'sale',
      categoryId: (json['categoryId'] ?? cat['id'] ?? '').toString(),
      categoryNameAr: (cat['nameAr'] ?? '').toString(),
      categoryNameEn: (cat['nameEn'] ?? '').toString(),
      categorySlug: (cat['slug'] ?? '').toString(),
      areaNameAr: (json['areaName'] ?? '').toString(),
      cityNameAr: (json['cityName'] ?? '').toString(),
      governorateNameAr: (json['governorateName'] ?? '').toString(),
      media: media,
      sellerName: (json['sellerName'] ?? '').toString(),
      sellerAvatarUrl: json['sellerAvatarUrl']?.toString(),
      sellerType: (json['sellerType'] ?? 'individual').toString(),
      isVerified: json['isVerified'] == true,
      attributes: attrs,
      viewsCount: (json['viewsCount'] as num?)?.toInt() ?? 0,
      favoritesCount: (json['favoritesCount'] as num?)?.toInt() ?? 0,
      isFeatured: json['isSponsored'] == true,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      accountId: json['accountId']?.toString(),
      availabilityStatus: (json['availabilityStatus'] ?? 'available').toString(),
    );

    return DiscoveryProductItem(
      listing: listing,
      aspectRatio: (json['aspectRatio'] as num?)?.toDouble(),
      originalPrice: origPrice,
      discountPercent: (json['discountPercent'] as num?)?.toInt() ?? 0,
      isSponsored: json['isSponsored'] == true,
      discoveryScore: (json['discoveryScore'] as num?)?.toDouble() ?? 0,
    );
  }
}

class DiscoveryFeedPage {
  final List<DiscoveryProductItem> items;
  final String? nextCursor;
  final bool hasMore;
  final int totalCandidates;

  const DiscoveryFeedPage({
    this.items = const [],
    this.nextCursor,
    this.hasMore = false,
    this.totalCandidates = 0,
  });

  factory DiscoveryFeedPage.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List?) ?? const [];
    return DiscoveryFeedPage(
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(DiscoveryProductItem.fromJson)
          .toList(),
      nextCursor: json['nextCursor']?.toString(),
      hasMore: json['hasMore'] == true,
      totalCandidates: (json['totalCandidates'] as num?)?.toInt() ?? 0,
    );
  }
}

class EditorialCollectionModel {
  final String id;
  final String slug;
  final String titleAr;
  final String titleEn;
  final String descriptionAr;
  final String descriptionEn;
  final String? coverImageUrl;
  final int productsCount;
  final List<String> linkedCategorySlugs;

  const EditorialCollectionModel({
    required this.id,
    required this.slug,
    required this.titleAr,
    required this.titleEn,
    this.descriptionAr = '',
    this.descriptionEn = '',
    this.coverImageUrl,
    this.productsCount = 0,
    this.linkedCategorySlugs = const [],
  });

  String localizedTitle(bool isArabic) =>
      isArabic ? (titleAr.isNotEmpty ? titleAr : titleEn) : (titleEn.isNotEmpty ? titleEn : titleAr);

  String localizedDescription(bool isArabic) =>
      isArabic
          ? (descriptionAr.isNotEmpty ? descriptionAr : descriptionEn)
          : (descriptionEn.isNotEmpty ? descriptionEn : descriptionAr);

  factory EditorialCollectionModel.fromJson(Map<String, dynamic> json) {
    return EditorialCollectionModel(
      id: (json['id'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      titleAr: (json['titleAr'] ?? json['nameAr'] ?? '').toString(),
      titleEn: (json['titleEn'] ?? json['nameEn'] ?? '').toString(),
      descriptionAr: (json['descriptionAr'] ?? '').toString(),
      descriptionEn: (json['descriptionEn'] ?? '').toString(),
      coverImageUrl: json['coverImageUrl']?.toString(),
      productsCount: (json['productsCount'] as num?)?.toInt() ?? 0,
      linkedCategorySlugs: ((json['linkedCategorySlugs'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

class CollectionDetailsPage {
  final EditorialCollectionModel collection;
  final List<DiscoveryProductItem> items;
  final String? nextCursor;
  final bool hasMore;

  const CollectionDetailsPage({
    required this.collection,
    this.items = const [],
    this.nextCursor,
    this.hasMore = false,
  });

  factory CollectionDetailsPage.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List?) ?? const [];
    return CollectionDetailsPage(
      collection: EditorialCollectionModel.fromJson(
        (json['collection'] as Map<String, dynamic>?) ?? const {},
      ),
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(DiscoveryProductItem.fromJson)
          .toList(),
      nextCursor: json['nextCursor']?.toString(),
      hasMore: json['hasMore'] == true,
    );
  }
}

class DailyHighlightsModel {
  final String dateKey;
  final List<DiscoveryProductItem> dailyDiscoveries;
  final List<DiscoveryProductItem> trendingProducts;
  final List<DiscoveryProductItem> newArrivals;

  const DailyHighlightsModel({
    this.dateKey = '',
    this.dailyDiscoveries = const [],
    this.trendingProducts = const [],
    this.newArrivals = const [],
  });

  bool get isEmpty =>
      dailyDiscoveries.isEmpty &&
      trendingProducts.isEmpty &&
      newArrivals.isEmpty;

  factory DailyHighlightsModel.fromJson(Map<String, dynamic> json) {
    List<DiscoveryProductItem> parseList(dynamic raw) {
      if (raw is! List) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(DiscoveryProductItem.fromJson)
          .toList();
    }

    return DailyHighlightsModel(
      dateKey: (json['dateKey'] ?? '').toString(),
      dailyDiscoveries: parseList(json['dailyDiscoveries']),
      trendingProducts: parseList(json['trendingProducts']),
      newArrivals: parseList(json['newArrivals']),
    );
  }
}
