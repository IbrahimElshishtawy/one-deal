import 'package:market_space/features/cars_maintenance/domain/entities/automotive_home_entities.dart';

/// Safe null-aware JSON DTOs & Mappers for the Cars & Maintenance vertical.

class AutomotiveHeroBannerDto {
  final String id;
  final String badgeText;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final String? imageUrl;
  final String? targetRoute;
  final String? targetCategorySlug;

  const AutomotiveHeroBannerDto({
    required this.id,
    required this.badgeText,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    this.imageUrl,
    this.targetRoute,
    this.targetCategorySlug,
  });

  factory AutomotiveHeroBannerDto.fromJson(Map<String, dynamic> json) {
    return AutomotiveHeroBannerDto(
      id: json['id']?.toString() ?? '',
      badgeText: json['badgeAr']?.toString() ??
          json['badgeText']?.toString() ??
          'تقسيط مرن',
      title: json['titleAr']?.toString() ??
          json['title']?.toString() ??
          'عربية أحلامك بسعر مفيش زيه',
      subtitle: json['subtitleAr']?.toString() ??
          json['description']?.toString() ??
          'أفضل السيارات المستعملة والجديدة مع أنظمة تقسيط مرنة',
      ctaLabel: json['ctaLabelAr']?.toString() ??
          json['ctaText']?.toString() ??
          'تصفح السيارات',
      imageUrl: json['imageUrl']?.toString() ?? json['bannerUrl']?.toString(),
      targetRoute: json['targetRoute']?.toString() ?? json['link']?.toString(),
      targetCategorySlug: json['categorySlug']?.toString(),
    );
  }

  AutomotiveHeroBanner toEntity() => AutomotiveHeroBanner(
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

class AutomotiveCategoryDto {
  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final int listingsCount;

  const AutomotiveCategoryDto({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    this.listingsCount = 0,
  });

  factory AutomotiveCategoryDto.fromJson(Map<String, dynamic> json) {
    return AutomotiveCategoryDto(
      id: json['id']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      nameAr: json['nameAr']?.toString() ?? json['name']?.toString() ?? '',
      nameEn: json['nameEn']?.toString() ?? json['name']?.toString() ?? '',
      listingsCount: (json['listingsCount'] as num?)?.toInt() ?? 0,
    );
  }

  AutomotiveCategory toEntity() => AutomotiveCategory(
    id: id,
    slug: slug,
    nameAr: nameAr,
    nameEn: nameEn,
    iconKey: _resolveIconKey(slug, nameAr),
    listingsCount: listingsCount,
  );

  static String _resolveIconKey(String slug, String nameAr) {
    final s = '${slug.toLowerCase()} $nameAr';
    if (s.contains('rent') || s.contains('إيجار') || s.contains('ايجار')) {
      return 'rental';
    }
    if (s.contains('part') || s.contains('spare') || s.contains('غيار') || s.contains('إكسسوار')) {
      return 'parts';
    }
    if (s.contains('moto') || s.contains('scooter') || s.contains('دراج') || s.contains('سكوتر')) {
      return 'motorcycles';
    }
    if (s.contains('truck') || s.contains('heavy') || s.contains('شاحن') || s.contains('ثقيل')) {
      return 'trucks';
    }
    if (s.contains('workshop') || s.contains('maint') || s.contains('ورش') || s.contains('صيان')) {
      return 'workshops';
    }
    return 'cars_sale';
  }
}

class CarListingDto {
  final String id;
  final String title;
  final String brand;
  final String model;
  final int? year;
  final String transmissionAr;
  final int? mileageKm;
  final double price;
  final String currency;
  final String conditionAr;
  final double rating;
  final String? imageUrl;
  final String categorySlug;
  final bool installmentAvailable;
  final bool isVerifiedSeller;

  const CarListingDto({
    required this.id,
    required this.title,
    this.brand = '',
    this.model = '',
    this.year,
    this.transmissionAr = 'أوتوماتيك',
    this.mileageKm,
    required this.price,
    this.currency = 'EGP',
    this.conditionAr = 'مستعمل',
    this.rating = 4.8,
    this.imageUrl,
    required this.categorySlug,
    this.installmentAvailable = false,
    this.isVerifiedSeller = false,
  });

  factory CarListingDto.fromJson(Map<String, dynamic> json) {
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

    final rawYear = attrs['year'] ?? json['year'];
    final parsedYear = rawYear is num
        ? rawYear.toInt()
        : int.tryParse(rawYear?.toString() ?? '');

    final rawMileage = attrs['mileage'] ?? attrs['mileage_km'] ?? json['mileageKm'];
    final parsedMileage = rawMileage is num
        ? rawMileage.toInt()
        : int.tryParse(rawMileage?.toString() ?? '');

    final rawTrans = (attrs['transmission'] ?? json['transmission'] ?? '')
        .toString()
        .toLowerCase();
    final transmissionAr = rawTrans.contains('manual') || rawTrans.contains('مانيوال')
        ? 'مانيوال'
        : 'أوتوماتيك';

    final rawCond = (json['condition'] ?? attrs['condition'] ?? '')
        .toString()
        .toLowerCase();
    final conditionAr =
        rawCond == 'new' || rawCond.contains('جديد') ? 'جديد' : 'مستعمل';

    final catObj = json['category'] is Map
        ? Map<String, dynamic>.from(json['category'] as Map)
        : null;

    return CarListingDto(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      brand: attrs['brand']?.toString() ?? json['brand']?.toString() ?? '',
      model: attrs['model']?.toString() ?? json['model']?.toString() ?? '',
      year: parsedYear,
      transmissionAr: transmissionAr,
      mileageKm: parsedMileage,
      price: (json['price'] as num?)?.toDouble() ?? 0,
      currency: json['currency']?.toString() ?? 'EGP',
      conditionAr: conditionAr,
      rating: (json['rating'] as num?)?.toDouble() ??
          ((json['isVerified'] == true) ? 4.9 : 4.8),
      imageUrl: img,
      categorySlug: catObj?['slug']?.toString() ??
          json['categorySlug']?.toString() ??
          'cars',
      installmentAvailable: attrs['installment'] == true ||
          attrs['payment_type']?.toString() == 'installment',
      isVerifiedSeller: json['isVerified'] as bool? ?? false,
    );
  }

  CarListing toEntity() => CarListing(
    id: id,
    title: title,
    brand: brand,
    model: model,
    year: year,
    transmissionAr: transmissionAr,
    mileageKm: mileageKm,
    price: price,
    currency: currency,
    conditionAr: conditionAr,
    rating: rating,
    imageUrl: imageUrl,
    categorySlug: categorySlug,
    installmentAvailable: installmentAvailable,
    isVerifiedSeller: isVerifiedSeller,
  );
}
