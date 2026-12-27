import 'package:market_space/features/construction_electrical/domain/entities/materials_home_entities.dart';

/// Safe null-aware JSON DTOs & Mappers for the Building Materials vertical.

class HeroPromoBannerDto {
  final String id;
  final String badgeText;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final String? imageUrl;
  final String? targetRoute;
  final String? targetCategorySlug;

  const HeroPromoBannerDto({
    required this.id,
    required this.badgeText,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    this.imageUrl,
    this.targetRoute,
    this.targetCategorySlug,
  });

  factory HeroPromoBannerDto.fromJson(Map<String, dynamic> json) {
    return HeroPromoBannerDto(
      id: json['id']?.toString() ?? '',
      badgeText: json['badgeAr']?.toString() ??
          json['badgeText']?.toString() ??
          'عرض اليوم الحصري',
      title: json['titleAr']?.toString() ??
          json['title']?.toString() ??
          'باقة تأسيس الكهرباء والسباكة ومواد البناء',
      subtitle: json['subtitleAr']?.toString() ??
          json['description']?.toString() ??
          'خصم حتى 12% للطلبيات الكبيرة • توريد فوري للموقع وضمان شامل',
      ctaLabel: json['ctaLabelAr']?.toString() ??
          json['ctaText']?.toString() ??
          'احصل على العرض',
      imageUrl: json['imageUrl']?.toString() ?? json['bannerUrl']?.toString(),
      targetRoute: json['targetRoute']?.toString() ?? json['link']?.toString(),
      targetCategorySlug: json['categorySlug']?.toString(),
    );
  }

  HeroPromoBanner toEntity() => HeroPromoBanner(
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

class MarketPriceTickerItemDto {
  final String id;
  final String nameAr;
  final String nameEn;
  final double price;
  final String unitAr;
  final String unitEn;
  final String currencyAr;
  final String trend;
  final double changePercent;
  final String? categorySlug;
  final DateTime? updatedAt;

  const MarketPriceTickerItemDto({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.price,
    required this.unitAr,
    required this.unitEn,
    this.currencyAr = 'ج',
    this.trend = 'flat',
    this.changePercent = 0,
    this.categorySlug,
    this.updatedAt,
  });

  factory MarketPriceTickerItemDto.fromJson(Map<String, dynamic> json) {
    return MarketPriceTickerItemDto(
      id: json['id']?.toString() ?? '',
      nameAr: json['nameAr']?.toString() ?? json['name']?.toString() ?? '',
      nameEn: json['nameEn']?.toString() ?? json['name']?.toString() ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      unitAr: json['unitAr']?.toString() ?? 'طن',
      unitEn: json['unitEn']?.toString() ?? 'Ton',
      currencyAr: json['currencyAr']?.toString() ?? 'ج',
      trend: json['trend']?.toString().toLowerCase() ?? 'flat',
      changePercent: (json['changePercent'] as num?)?.toDouble() ?? 0,
      categorySlug: json['categorySlug']?.toString(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }

  MarketPriceTickerItem toEntity() {
    final parsedTrend = switch (trend) {
      'up' || 'rise' || 'increase' => PriceTrend.up,
      'down' || 'drop' || 'decrease' => PriceTrend.down,
      _ => PriceTrend.flat,
    };
    return MarketPriceTickerItem(
      id: id,
      nameAr: nameAr,
      nameEn: nameEn,
      price: price,
      unitAr: unitAr,
      unitEn: unitEn,
      currencyAr: currencyAr,
      trend: parsedTrend,
      changePercent: changePercent,
      categorySlug: categorySlug,
      updatedAt: updatedAt,
    );
  }
}

class MaterialCategoryDto {
  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final String? iconUrl;
  final int listingsCount;

  const MaterialCategoryDto({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    this.iconUrl,
    this.listingsCount = 0,
  });

  factory MaterialCategoryDto.fromJson(Map<String, dynamic> json) {
    return MaterialCategoryDto(
      id: json['id']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      nameAr: json['nameAr']?.toString() ?? json['name']?.toString() ?? '',
      nameEn: json['nameEn']?.toString() ?? json['name']?.toString() ?? '',
      iconUrl: json['iconUrl']?.toString(),
      listingsCount: (json['listingsCount'] as num?)?.toInt() ?? 0,
    );
  }

  MaterialCategory toEntity() {
    return MaterialCategory(
      id: id,
      slug: slug,
      nameAr: nameAr,
      nameEn: nameEn,
      iconUrl: iconUrl,
      iconKey: _resolveIconKey(slug, nameAr),
      listingsCount: listingsCount,
    );
  }

  static String _resolveIconKey(String slug, String nameAr) {
    final s = '${slug.toLowerCase()} $nameAr';
    if (s.contains('steel') || s.contains('rebar') || s.contains('حديد')) {
      return 'steel';
    }
    if (s.contains('cement') || s.contains('gypsum') || s.contains('أسمنت') || s.contains('اسمنت')) {
      return 'cement';
    }
    if (s.contains('brick') || s.contains('block') || s.contains('طوب') || s.contains('بلوك')) {
      return 'bricks';
    }
    if (s.contains('electr') || s.contains('cable') || s.contains('كهرباء') || s.contains('كابل')) {
      return 'electrical';
    }
    if (s.contains('plumb') || s.contains('pipe') || s.contains('سباك') || s.contains('مواسير')) {
      return 'plumbing';
    }
    if (s.contains('paint') || s.contains('insul') || s.contains('دهان') || s.contains('عوازل')) {
      return 'paints';
    }
    return 'general';
  }
}

class VerifiedSupplierDto {
  final String id;
  final String displayName;
  final String slug;
  final String? logoUrl;
  final bool isVerified;
  final String specialtyAr;
  final String specialtyEn;
  final int listingsCount;

  const VerifiedSupplierDto({
    required this.id,
    required this.displayName,
    required this.slug,
    this.logoUrl,
    this.isVerified = true,
    this.specialtyAr = '',
    this.specialtyEn = '',
    this.listingsCount = 0,
  });

  factory VerifiedSupplierDto.fromJson(Map<String, dynamic> json) {
    return VerifiedSupplierDto(
      id: json['id']?.toString() ?? '',
      displayName: json['displayName']?.toString() ??
          json['name']?.toString() ??
          '',
      slug: json['slug']?.toString() ?? '',
      logoUrl: json['logoUrl']?.toString() ?? json['avatarUrl']?.toString(),
      isVerified: json['isVerified'] as bool? ?? true,
      specialtyAr: json['specialtyAr']?.toString() ?? '',
      specialtyEn: json['specialtyEn']?.toString() ?? '',
      listingsCount: (json['listingsCount'] as num?)?.toInt() ?? 0,
    );
  }

  VerifiedSupplier toEntity() => VerifiedSupplier(
    id: id,
    name: displayName,
    slug: slug,
    logoUrl: logoUrl,
    isVerified: isVerified,
    specialtyAr: specialtyAr,
    specialtyEn: specialtyEn,
    listingsCount: listingsCount,
  );
}

class MaterialProductDto {
  final String id;
  final String title;
  final String brandOrSupplier;
  final String fulfillmentTag;
  final double price;
  final String currency;
  final String unitAr;
  final String unitEn;
  final double rating;
  final String? imageUrl;
  final String categorySlug;
  final bool isVerifiedSupplier;
  final bool immediateDelivery;

  const MaterialProductDto({
    required this.id,
    required this.title,
    required this.brandOrSupplier,
    required this.fulfillmentTag,
    required this.price,
    this.currency = 'EGP',
    required this.unitAr,
    required this.unitEn,
    this.rating = 4.8,
    this.imageUrl,
    required this.categorySlug,
    this.isVerifiedSupplier = false,
    this.immediateDelivery = false,
  });

  factory MaterialProductDto.fromJson(Map<String, dynamic> json) {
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

    final sellerObj = json['seller'] is Map
        ? Map<String, dynamic>.from(json['seller'] as Map)
        : null;
    final accountObj = json['account'] is Map
        ? Map<String, dynamic>.from(json['account'] as Map)
        : null;
    final brand = attrs['brand']?.toString() ??
        accountObj?['displayName']?.toString() ??
        sellerObj?['fullName']?.toString() ??
        json['sellerName']?.toString() ??
        'مورد معتمد';

    final rawUnit = attrs['unit_of_measure']?.toString() ??
        attrs['unitType']?.toString() ??
        json['unitAr']?.toString() ??
        'طن';
    final isImmediate = attrs['immediate_delivery'] == true ||
        attrs['immediateDelivery'] == true ||
        json['immediateDelivery'] == true;
    final fulfillment = isImmediate
        ? 'توريد فوري'
        : (attrs['bulk_available'] == true ? 'متاح كميات' : 'توريد فوري');

    final catObj = json['category'] is Map
        ? Map<String, dynamic>.from(json['category'] as Map)
        : null;

    return MaterialProductDto(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      brandOrSupplier: brand,
      fulfillmentTag: fulfillment,
      price: (json['price'] as num?)?.toDouble() ?? 0,
      currency: json['currency']?.toString() ?? 'EGP',
      unitAr: rawUnit,
      unitEn: _mapUnitToEn(rawUnit),
      rating: (json['rating'] as num?)?.toDouble() ??
          ((json['isVerified'] == true) ? 4.9 : 4.8),
      imageUrl: img,
      categorySlug: catObj?['slug']?.toString() ??
          json['categorySlug']?.toString() ??
          'building-materials',
      isVerifiedSupplier: json['isVerified'] as bool? ??
          accountObj?['isVerified'] as bool? ??
          false,
      immediateDelivery: isImmediate,
    );
  }

  static String _mapUnitToEn(String unitAr) {
    switch (unitAr.trim()) {
      case 'طن':
        return 'Ton';
      case 'شكارة':
        return 'Bag';
      case 'ألف':
        return '1000 pcs';
      case 'متر':
        return 'Meter';
      default:
        return unitAr;
    }
  }

  MaterialProduct toEntity() => MaterialProduct(
    id: id,
    title: title,
    brandOrSupplier: brandOrSupplier,
    fulfillmentTag: fulfillmentTag,
    price: price,
    currency: currency,
    unitAr: unitAr,
    unitEn: unitEn,
    rating: rating,
    imageUrl: imageUrl,
    categorySlug: categorySlug,
    isVerifiedSupplier: isVerifiedSupplier,
    immediateDelivery: immediateDelivery,
  );
}
