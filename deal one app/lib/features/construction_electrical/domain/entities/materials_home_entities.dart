import 'package:flutter/foundation.dart';

/// Immutable domain entity for a hero promotional banner in the Building Materials header.
@immutable
class HeroPromoBanner {
  final String id;
  final String badgeText;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final String? imageUrl;
  final String? targetRoute;
  final String? targetCategorySlug;

  const HeroPromoBanner({
    required this.id,
    required this.badgeText,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    this.imageUrl,
    this.targetRoute,
    this.targetCategorySlug,
  });
}

/// Direction of a daily market price movement.
enum PriceTrend { up, down, flat }

/// Immutable domain entity for a single live daily market price item in the ticker bar.
@immutable
class MarketPriceTickerItem {
  final String id;
  final String nameAr;
  final String nameEn;
  final double price;
  final String unitAr;
  final String unitEn;
  final String currencyAr;
  final PriceTrend trend;
  final double changePercent;
  final String? categorySlug;
  final DateTime? updatedAt;

  const MarketPriceTickerItem({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.price,
    required this.unitAr,
    required this.unitEn,
    this.currencyAr = 'ج',
    this.trend = PriceTrend.flat,
    this.changePercent = 0,
    this.categorySlug,
    this.updatedAt,
  });

  String localizedName(bool isArabic) => isArabic ? nameAr : nameEn;
  String localizedUnit(bool isArabic) => isArabic ? unitAr : unitEn;
}

/// Immutable domain entity for a Building Materials subcategory tile.
@immutable
class MaterialCategory {
  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final String? iconUrl;
  final String iconKey;
  final int listingsCount;

  const MaterialCategory({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    this.iconUrl,
    required this.iconKey,
    this.listingsCount = 0,
  });

  String localizedName(bool isArabic) =>
      isArabic && nameAr.isNotEmpty ? nameAr : nameEn;
}

/// Immutable domain entity for a verified supplier or warehouse in the horizontal rail.
@immutable
class VerifiedSupplier {
  final String id;
  final String name;
  final String slug;
  final String? logoUrl;
  final bool isVerified;
  final String specialtyAr;
  final String specialtyEn;
  final int listingsCount;

  const VerifiedSupplier({
    required this.id,
    required this.name,
    required this.slug,
    this.logoUrl,
    this.isVerified = true,
    this.specialtyAr = '',
    this.specialtyEn = '',
    this.listingsCount = 0,
  });
}

/// Immutable domain entity for a Building Material product card.
@immutable
class MaterialProduct {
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

  const MaterialProduct({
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

  String localizedUnit(bool isArabic) => isArabic ? unitAr : unitEn;
}

/// Immutable filter state for Building Materials discovery.
@immutable
class MaterialsFilterState {
  final String? categorySlug;
  final String searchQuery;
  final double? minPrice;
  final double? maxPrice;
  final String? unitType; // طن | شكارة | ألف | متر
  final bool immediateDeliveryOnly;
  final bool verifiedSuppliersOnly;
  final String sortBy; // newest | price_asc | price_desc | popular

  const MaterialsFilterState({
    this.categorySlug,
    this.searchQuery = '',
    this.minPrice,
    this.maxPrice,
    this.unitType,
    this.immediateDeliveryOnly = false,
    this.verifiedSuppliersOnly = false,
    this.sortBy = 'popular',
  });

  bool get hasActiveFilters =>
      (categorySlug != null && categorySlug!.isNotEmpty) ||
      searchQuery.trim().isNotEmpty ||
      minPrice != null ||
      maxPrice != null ||
      (unitType != null && unitType!.isNotEmpty) ||
      immediateDeliveryOnly ||
      verifiedSuppliersOnly ||
      sortBy != 'popular';

  int get activeFilterCount {
    int count = 0;
    if (categorySlug != null && categorySlug!.isNotEmpty) count++;
    if (minPrice != null || maxPrice != null) count++;
    if (unitType != null && unitType!.isNotEmpty) count++;
    if (immediateDeliveryOnly) count++;
    if (verifiedSuppliersOnly) count++;
    if (sortBy != 'popular') count++;
    return count;
  }

  MaterialsFilterState copyWith({
    String? categorySlug,
    bool clearCategory = false,
    String? searchQuery,
    double? minPrice,
    bool clearMinPrice = false,
    double? maxPrice,
    bool clearMaxPrice = false,
    String? unitType,
    bool clearUnitType = false,
    bool? immediateDeliveryOnly,
    bool? verifiedSuppliersOnly,
    String? sortBy,
  }) {
    return MaterialsFilterState(
      categorySlug: clearCategory ? null : (categorySlug ?? this.categorySlug),
      searchQuery: searchQuery ?? this.searchQuery,
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      unitType: clearUnitType ? null : (unitType ?? this.unitType),
      immediateDeliveryOnly:
          immediateDeliveryOnly ?? this.immediateDeliveryOnly,
      verifiedSuppliersOnly:
          verifiedSuppliersOnly ?? this.verifiedSuppliersOnly,
      sortBy: sortBy ?? this.sortBy,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MaterialsFilterState &&
        other.categorySlug == categorySlug &&
        other.searchQuery == searchQuery &&
        other.minPrice == minPrice &&
        other.maxPrice == maxPrice &&
        other.unitType == unitType &&
        other.immediateDeliveryOnly == immediateDeliveryOnly &&
        other.verifiedSuppliersOnly == verifiedSuppliersOnly &&
        other.sortBy == sortBy;
  }

  @override
  int get hashCode => Object.hash(
    categorySlug,
    searchQuery,
    minPrice,
    maxPrice,
    unitType,
    immediateDeliveryOnly,
    verifiedSuppliersOnly,
    sortBy,
  );
}

/// Paginated products response entity.
@immutable
class MaterialsPageResult {
  final List<MaterialProduct> items;
  final String? nextCursor;
  final bool hasMore;

  const MaterialsPageResult({
    required this.items,
    this.nextCursor,
    this.hasMore = false,
  });
}

/// Aggregated Building Materials Home Feed entity.
@immutable
class MaterialsHomeFeed {
  final List<HeroPromoBanner> banners;
  final List<MaterialCategory> categories;
  final List<VerifiedSupplier> suppliers;
  final List<MaterialProduct> mostRequested;
  final bool isFromCache;

  const MaterialsHomeFeed({
    required this.banners,
    required this.categories,
    required this.suppliers,
    required this.mostRequested,
    this.isFromCache = false,
  });
}
