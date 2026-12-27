import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/main_hub/domain/entities/main_home_entities.dart';

/// Safe null-aware JSON DTOs & Mappers for the Flagship Main Super-App Home.

class MainHomeHeroBannerDto {
  final String id;
  final String badgeText;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final String? imageUrl;
  final String targetRoute;

  const MainHomeHeroBannerDto({
    required this.id,
    required this.badgeText,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    this.imageUrl,
    required this.targetRoute,
  });

  factory MainHomeHeroBannerDto.fromJson(Map<String, dynamic> json) {
    final rawRoute = json['targetRoute']?.toString() ??
        json['link']?.toString() ??
        RouteNames.realEstate;
    return MainHomeHeroBannerDto(
      id: json['id']?.toString() ?? '',
      badgeText: json['badgeAr']?.toString() ??
          json['badgeText']?.toString() ??
          'عقارات موثقة',
      title: json['titleAr']?.toString() ??
          json['title']?.toString() ??
          'اكتشف أفضل العقارات الموثقة في مصر',
      subtitle: json['subtitleAr']?.toString() ??
          json['description']?.toString() ??
          'شقق وفلل بمعاينات مباشرة وتواصل فوري مع المالك أو المطور',
      ctaLabel: json['ctaLabelAr']?.toString() ??
          json['ctaText']?.toString() ??
          'تصفح العقارات',
      imageUrl: json['imageUrl']?.toString() ?? json['bannerUrl']?.toString(),
      targetRoute: rawRoute.startsWith('/') ? rawRoute : RouteNames.realEstate,
    );
  }

  MainHomeHeroBanner toEntity() => MainHomeHeroBanner(
    id: id,
    badgeText: badgeText,
    title: title,
    subtitle: subtitle,
    ctaLabel: ctaLabel,
    imageUrl: imageUrl,
    targetRoute: targetRoute,
  );
}

class GlobalListingItemDto {
  final String id;
  final String title;
  final String sectionSlug;
  final String categoryLabelAr;
  final String keySpecsLine;
  final double price;
  final String currency;
  final double rating;
  final String? imageUrl;
  final bool isVerifiedSeller;

  const GlobalListingItemDto({
    required this.id,
    required this.title,
    required this.sectionSlug,
    required this.categoryLabelAr,
    required this.keySpecsLine,
    required this.price,
    this.currency = 'EGP',
    this.rating = 4.8,
    this.imageUrl,
    this.isVerifiedSeller = false,
  });

  factory GlobalListingItemDto.fromJson(Map<String, dynamic> json) {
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

    final catObj = json['category'] is Map
        ? Map<String, dynamic>.from(json['category'] as Map)
        : null;
    final slug = catObj?['slug']?.toString() ??
        json['categorySlug']?.toString() ??
        'real-estate';
    final catNameAr = catObj?['nameAr']?.toString() ??
        json['categoryNameAr']?.toString() ??
        _shortCategoryLabel(slug);

    final cityObj = json['city'] is Map
        ? Map<String, dynamic>.from(json['city'] as Map)
        : null;
    final govObj = json['governorate'] is Map
        ? Map<String, dynamic>.from(json['governorate'] as Map)
        : null;
    final locLabel = cityObj?['nameAr']?.toString() ??
        govObj?['nameAr']?.toString() ??
        json['locationLabel']?.toString() ??
        '';

    final specs = <String>[];
    if (locLabel.isNotEmpty) specs.add(locLabel);
    if (attrs['area'] != null) specs.add('${attrs['area']} م²');
    if (attrs['transmission'] != null) {
      final t = attrs['transmission'].toString().toLowerCase();
      specs.add(t.contains('manual') ? 'مانيوال' : 'أوتوماتيك');
    }
    if (attrs['mileage'] != null) specs.add('${attrs['mileage']} كم');
    if (specs.isEmpty) specs.add(catNameAr);

    return GlobalListingItemDto(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      sectionSlug: slug,
      categoryLabelAr: _shortCategoryLabel(slug),
      keySpecsLine: specs.take(2).join(' • '),
      price: (json['price'] as num?)?.toDouble() ?? 0,
      currency: json['currency']?.toString() ?? 'EGP',
      rating: (json['rating'] as num?)?.toDouble() ??
          ((json['isVerified'] == true) ? 4.9 : 4.8),
      imageUrl: img,
      isVerifiedSeller: json['isVerified'] as bool? ?? false,
    );
  }

  static String _shortCategoryLabel(String slug) {
    final s = slug.toLowerCase();
    if (s.contains('real-estate') || s.contains('property')) return 'عقارات';
    if (s.contains('car') || s.contains('auto') || s.contains('vehicle')) {
      return 'سيارات';
    }
    if (s.contains('service') || s.contains('maint')) return 'خدمات';
    if (s.contains('material') || s.contains('build')) return 'مواد بناء';
    if (s.contains('appliance') || s.contains('decor')) return 'أجهزة';
    if (s.contains('fashion') || s.contains('cloth')) return 'أزياء';
    return 'إعلان';
  }

  GlobalListingItem toEntity() => GlobalListingItem(
    id: id,
    title: title,
    sectionSlug: sectionSlug,
    categoryLabelAr: categoryLabelAr,
    keySpecsLine: keySpecsLine,
    price: price,
    currency: currency,
    rating: rating,
    imageUrl: imageUrl,
    isVerifiedSeller: isVerifiedSeller,
  );
}
