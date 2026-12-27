import 'package:market_space/features/services_engineering/domain/entities/services_home_entities.dart';

/// Safe null-aware JSON DTOs & Mappers for Home Services & Maintenance.

class ServicesHeroBannerDto {
  final String id;
  final String badgeText;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final String? imageUrl;
  final String? targetRoute;
  final String? targetCategorySlug;

  const ServicesHeroBannerDto({
    required this.id,
    required this.badgeText,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    this.imageUrl,
    this.targetRoute,
    this.targetCategorySlug,
  });

  factory ServicesHeroBannerDto.fromJson(Map<String, dynamic> json) {
    return ServicesHeroBannerDto(
      id: json['id']?.toString() ?? '',
      badgeText: json['badgeAr']?.toString() ??
          json['badgeText']?.toString() ??
          'خدمة فورية معتمدة',
      title: json['titleAr']?.toString() ??
          json['title']?.toString() ??
          'خصم 20% على صيانة وتأسيس السباكة والتركيبات',
      subtitle: json['subtitleAr']?.toString() ??
          json['description']?.toString() ??
          'فنيين معتمدين وضمان شامل على كل أعمال الصيانة',
      ctaLabel: json['ctaLabelAr']?.toString() ??
          json['ctaText']?.toString() ??
          'احجز فني الآن',
      imageUrl: json['imageUrl']?.toString() ?? json['bannerUrl']?.toString(),
      targetRoute: json['targetRoute']?.toString() ?? json['link']?.toString(),
      targetCategorySlug: json['categorySlug']?.toString(),
    );
  }

  ServicesHeroBanner toEntity() => ServicesHeroBanner(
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

class VerifiedServiceProviderDto {
  final String id;
  final String name;
  final String slug;
  final String? avatarUrl;
  final bool isVerified;
  final String specialtyAr;
  final double rating;
  final int completedJobs;

  const VerifiedServiceProviderDto({
    required this.id,
    required this.name,
    required this.slug,
    this.avatarUrl,
    this.isVerified = true,
    this.specialtyAr = '',
    this.rating = 4.9,
    this.completedJobs = 0,
  });

  factory VerifiedServiceProviderDto.fromJson(Map<String, dynamic> json) {
    return VerifiedServiceProviderDto(
      id: json['id']?.toString() ?? '',
      name: json['displayName']?.toString() ?? json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      avatarUrl: json['logoUrl']?.toString() ?? json['avatarUrl']?.toString(),
      isVerified: json['isVerified'] as bool? ?? true,
      specialtyAr: json['specialtyAr']?.toString() ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 4.9,
      completedJobs: (json['listingsCount'] as num?)?.toInt() ?? 0,
    );
  }

  VerifiedServiceProvider toEntity() => VerifiedServiceProvider(
    id: id,
    name: name,
    slug: slug,
    avatarUrl: avatarUrl,
    isVerified: isVerified,
    specialtyAr: specialtyAr,
    rating: rating,
    completedJobs: completedJobs,
  );
}

class ServiceCategoryDto {
  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final int listingsCount;

  const ServiceCategoryDto({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    this.listingsCount = 0,
  });

  factory ServiceCategoryDto.fromJson(Map<String, dynamic> json) {
    return ServiceCategoryDto(
      id: json['id']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      nameAr: json['nameAr']?.toString() ?? json['name']?.toString() ?? '',
      nameEn: json['nameEn']?.toString() ?? json['name']?.toString() ?? '',
      listingsCount: (json['listingsCount'] as num?)?.toInt() ?? 0,
    );
  }

  ServiceCategory toEntity() => ServiceCategory(
    id: id,
    slug: slug,
    nameAr: nameAr,
    nameEn: nameEn,
    iconKey: _resolveIconKey(slug, nameAr),
    listingsCount: listingsCount,
  );

  static String _resolveIconKey(String slug, String nameAr) {
    final s = '${slug.toLowerCase()} $nameAr';
    if (s.contains('ac') || s.contains('hvac') || s.contains('تكييف')) {
      return 'ac';
    }
    if (s.contains('finish') || s.contains('decor') || s.contains('تشطيب') || s.contains('ديكور')) {
      return 'finishing';
    }
    if (s.contains('plumb') || s.contains('سباك') || s.contains('صحي')) {
      return 'plumbing';
    }
    if (s.contains('electr') || s.contains('كهرباء')) {
      return 'electrical';
    }
    if (s.contains('carpen') || s.contains('نجار') || s.contains('تركيب')) {
      return 'carpentry';
    }
    if (s.contains('mov') || s.contains('نقل') || s.contains('عفش')) {
      return 'moving';
    }
    return 'ac';
  }
}

class ServiceItemDto {
  final String id;
  final String title;
  final String warrantyAndVisitTag;
  final double price;
  final String currency;
  final double rating;
  final String? imageUrl;
  final String categorySlug;
  final bool hasWarranty;
  final bool immediateVisit;
  final bool isVerifiedProvider;

  const ServiceItemDto({
    required this.id,
    required this.title,
    required this.warrantyAndVisitTag,
    required this.price,
    this.currency = 'EGP',
    this.rating = 4.8,
    this.imageUrl,
    required this.categorySlug,
    this.hasWarranty = true,
    this.immediateVisit = true,
    this.isVerifiedProvider = false,
  });

  factory ServiceItemDto.fromJson(Map<String, dynamic> json) {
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

    final hasWarranty = attrs['warranty'] != false;
    final immediateVisit = attrs['immediate_visit'] != false;
    final warrantyLabel = attrs['warranty_label']?.toString() ?? 'ضمان 3 شهور';
    final visitLabel = immediateVisit ? 'زيارة فورية' : 'بحجز مسبق';

    final catObj = json['category'] is Map
        ? Map<String, dynamic>.from(json['category'] as Map)
        : null;

    return ServiceItemDto(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      warrantyAndVisitTag: '$warrantyLabel • $visitLabel',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      currency: json['currency']?.toString() ?? 'EGP',
      rating: (json['rating'] as num?)?.toDouble() ??
          ((json['isVerified'] == true) ? 4.9 : 4.8),
      imageUrl: img,
      categorySlug: catObj?['slug']?.toString() ??
          json['categorySlug']?.toString() ??
          'services',
      hasWarranty: hasWarranty,
      immediateVisit: immediateVisit,
      isVerifiedProvider: json['isVerified'] as bool? ?? false,
    );
  }

  ServiceItem toEntity() => ServiceItem(
    id: id,
    title: title,
    warrantyAndVisitTag: warrantyAndVisitTag,
    price: price,
    currency: currency,
    rating: rating,
    imageUrl: imageUrl,
    categorySlug: categorySlug,
    hasWarranty: hasWarranty,
    immediateVisit: immediateVisit,
    isVerifiedProvider: isVerifiedProvider,
  );
}
