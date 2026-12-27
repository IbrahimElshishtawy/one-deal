import 'package:market_space/features/fashion_accessories/domain/entities/fashion_home_entities.dart';

/// Safe null-aware JSON DTOs & Mappers for Fashion & Accessories.

class FashionHeroBannerDto {
  final String id;
  final String badgeText;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final String? imageUrl;
  final String? targetRoute;
  final String? targetCategorySlug;

  const FashionHeroBannerDto({
    required this.id,
    required this.badgeText,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    this.imageUrl,
    this.targetRoute,
    this.targetCategorySlug,
  });

  factory FashionHeroBannerDto.fromJson(Map<String, dynamic> json) {
    return FashionHeroBannerDto(
      id: json['id']?.toString() ?? '',
      badgeText: json['badgeAr']?.toString() ??
          json['badgeText']?.toString() ??
          'وصول حديث',
      title: json['titleAr']?.toString() ??
          json['title']?.toString() ??
          'تشكيلة الموسم الجديد وصلت!',
      subtitle: json['subtitleAr']?.toString() ??
          json['description']?.toString() ??
          'أحدث صيحات الموضة والأناقة من أشهر الماركات',
      ctaLabel: json['ctaLabelAr']?.toString() ??
          json['ctaText']?.toString() ??
          'تسوق التشكيلة',
      imageUrl: json['imageUrl']?.toString() ?? json['bannerUrl']?.toString(),
      targetRoute: json['targetRoute']?.toString() ?? json['link']?.toString(),
      targetCategorySlug: json['categorySlug']?.toString(),
    );
  }

  FashionHeroBanner toEntity() => FashionHeroBanner(
    id: id,
    badgeText: badgeText,
    title: title,
    subtitle: subtitle,
    ctaLabel: ctaLabel,
    imageUrl: imageUrl,
    targetRoute: targetRoute,
    targetCategorySlug: targetCategorySlug,
  );
}

class VerifiedFashionBrandDto {
  final String id;
  final String name;
  final String slug;
  final String? logoUrl;
  final bool isVerified;
  final int listingsCount;

  const VerifiedFashionBrandDto({
    required this.id,
    required this.name,
    required this.slug,
    this.logoUrl,
    this.isVerified = true,
    this.listingsCount = 0,
  });

  factory VerifiedFashionBrandDto.fromJson(Map<String, dynamic> json) {
    return VerifiedFashionBrandDto(
      id: json['id']?.toString() ?? '',
      name: json['displayName']?.toString() ?? json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      logoUrl: json['logoUrl']?.toString() ?? json['avatarUrl']?.toString(),
      isVerified: json['isVerified'] as bool? ?? true,
      listingsCount: (json['listingsCount'] as num?)?.toInt() ?? 0,
    );
  }

  VerifiedFashionBrand toEntity() => VerifiedFashionBrand(
    id: id,
    name: name,
    slug: slug,
    logoUrl: logoUrl,
    isVerified: isVerified,
    listingsCount: listingsCount,
  );
}

class FashionCategoryDto {
  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final int listingsCount;

  const FashionCategoryDto({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    this.listingsCount = 0,
  });

  factory FashionCategoryDto.fromJson(Map<String, dynamic> json) {
    return FashionCategoryDto(
      id: json['id']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      nameAr: json['nameAr']?.toString() ?? json['name']?.toString() ?? '',
      nameEn: json['nameEn']?.toString() ?? json['name']?.toString() ?? '',
      listingsCount: (json['listingsCount'] as num?)?.toInt() ?? 0,
    );
  }

  FashionCategory toEntity() => FashionCategory(
    id: id,
    slug: slug,
    nameAr: nameAr,
    nameEn: nameEn,
    iconKey: _resolveIconKey(slug, nameAr),
    listingsCount: listingsCount,
  );

  static String _resolveIconKey(String slug, String nameAr) {
    final s = '${slug.toLowerCase()} $nameAr';
    if (s.contains('women') || s.contains('حريم') || s.contains('نسائ')) {
      return 'women';
    }
    if (s.contains('shoe') || s.contains('bag') || s.contains('أحذي') || s.contains('حقائب')) {
      return 'shoes_bags';
    }
    if (s.contains('kid') || s.contains('أطفال')) {
      return 'kids';
    }
    if (s.contains('sport') || s.contains('رياض')) {
      return 'sports';
    }
    if (s.contains('watch') || s.contains('access') || s.contains('ساعات') || s.contains('إكسسوار')) {
      return 'watches';
    }
    return 'men';
  }
}

class FashionProductDto {
  final String id;
  final String title;
  final String subtitleTag;
  final double price;
  final String currency;
  final double rating;
  final String? imageUrl;
  final String categorySlug;
  final String? brandSlug;
  final List<String> availableSizes;
  final List<String> availableColors;
  final bool freeShipping;
  final bool hasDiscount;

  const FashionProductDto({
    required this.id,
    required this.title,
    required this.subtitleTag,
    required this.price,
    this.currency = 'EGP',
    this.rating = 4.8,
    this.imageUrl,
    required this.categorySlug,
    this.brandSlug,
    this.availableSizes = const [],
    this.availableColors = const [],
    this.freeShipping = false,
    this.hasDiscount = false,
  });

  factory FashionProductDto.fromJson(Map<String, dynamic> json) {
    final attrs = json['attributes'] is Map
        ? Map<String, dynamic>.from(json['attributes'] as Map)
        : const <String, dynamic>{};
    final media = json['media'] as List?;
    String? img = json['primaryImageUrl']?.toString() ??
        json['imageUrl']?.toString() ??
        json['thumbnailUrl']?.toString();
    if ((img == null || img.isEmpty) && media != null && media.isNotEmpty) {
      final first = media.first;
      if (first is Map) {
        img = first['url']?.toString() ?? first['thumbnailUrl']?.toString();
      }
    }

    final rawSizes = attrs['sizes'] ?? attrs['size'];
    final sizes = rawSizes is List
        ? rawSizes.map((e) => e.toString()).toList()
        : (rawSizes is String && rawSizes.isNotEmpty ? [rawSizes] : <String>[]);

    final rawColors = attrs['colors'] ?? attrs['color'];
    final colors = rawColors is List
        ? rawColors.map((e) => e.toString()).toList()
        : (rawColors is String && rawColors.isNotEmpty
              ? [rawColors]
              : <String>[]);

    final freeShip = attrs['free_shipping'] == true ||
        attrs['freeShipping'] == true ||
        json['freeShipping'] == true;
    final hasDiscount = attrs['has_discount'] == true ||
        (json['originalPrice'] is num &&
            (json['originalPrice'] as num) > ((json['price'] as num?) ?? 0));

    final subtitle = freeShip
        ? 'متاح كل المقاسات • شحن مجاني'
        : 'متاح كل المقاسات • شحن سريع';

    final catObj = json['category'] is Map
        ? Map<String, dynamic>.from(json['category'] as Map)
        : null;

    return FashionProductDto(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      subtitleTag: subtitle,
      price: (json['price'] as num?)?.toDouble() ?? 0,
      currency: json['currency']?.toString() ?? 'EGP',
      rating: (json['rating'] as num?)?.toDouble() ??
          ((json['isVerified'] == true) ? 4.9 : 4.8),
      imageUrl: img,
      categorySlug: catObj?['slug']?.toString() ??
          json['categorySlug']?.toString() ??
          'fashion',
      brandSlug: attrs['brand']?.toString() ?? json['brandSlug']?.toString(),
      availableSizes: sizes,
      availableColors: colors,
      freeShipping: freeShip,
      hasDiscount: hasDiscount,
    );
  }

  FashionProduct toEntity() => FashionProduct(
    id: id,
    title: title,
    subtitleTag: subtitleTag,
    price: price,
    currency: currency,
    rating: rating,
    imageUrl: imageUrl,
    categorySlug: categorySlug,
    brandSlug: brandSlug,
    availableSizes: availableSizes,
    availableColors: availableColors,
    freeShipping: freeShipping,
    hasDiscount: hasDiscount,
  );
}
