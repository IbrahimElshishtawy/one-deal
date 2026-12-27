import 'package:flutter/foundation.dart';

/// Immutable domain entity for a Hero promotional banner in Fashion & Accessories.
@immutable
class FashionHeroBanner {
  final String id;
  final String badgeText;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final String? imageUrl;
  final String? targetRoute;
  final String? targetCategorySlug;

  const FashionHeroBanner({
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

/// Quick filter pill identifier for Fashion Home.
enum FashionQuickFilterId { all, dealsToday, newArrivals, freeShipping, originalBrands }

/// Immutable domain entity for a quick filter pill.
@immutable
class FashionQuickFilter {
  final FashionQuickFilterId id;
  final String labelAr;
  final String labelEn;

  const FashionQuickFilter({
    required this.id,
    required this.labelAr,
    required this.labelEn,
  });
}

/// Immutable domain entity for a verified fashion store or brand.
@immutable
class VerifiedFashionBrand {
  final String id;
  final String name;
  final String slug;
  final String? logoUrl;
  final bool isVerified;
  final int listingsCount;

  const VerifiedFashionBrand({
    required this.id,
    required this.name,
    required this.slug,
    this.logoUrl,
    this.isVerified = true,
    this.listingsCount = 0,
  });
}

/// Immutable domain entity for a Fashion category tile.
@immutable
class FashionCategory {
  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final String iconKey;
  final int listingsCount;

  const FashionCategory({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    required this.iconKey,
    this.listingsCount = 0,
  });
}

/// Immutable domain entity for a Fashion product card.
@immutable
class FashionProduct {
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

  const FashionProduct({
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

  bool get hasVariants =>
      availableSizes.isNotEmpty || availableColors.isNotEmpty;
}

/// Immutable filter state for Fashion & Accessories discovery.
@immutable
class FashionFilterState {
  final FashionQuickFilterId quickFilter;
  final String? categorySlug;
  final String? brandSlug;
  final String searchQuery;
  final String? size; // S | M | L | XL | EU40..
  final String? color;
  final double? minPrice;
  final double? maxPrice;
  final bool freeShippingOnly;
  final bool discountedOnly;
  final String sortBy; // popular | newest | price_asc | price_desc

  const FashionFilterState({
    this.quickFilter = FashionQuickFilterId.all,
    this.categorySlug,
    this.brandSlug,
    this.searchQuery = '',
    this.size,
    this.color,
    this.minPrice,
    this.maxPrice,
    this.freeShippingOnly = false,
    this.discountedOnly = false,
    this.sortBy = 'popular',
  });

  bool get hasActiveFilters =>
      quickFilter != FashionQuickFilterId.all ||
      (categorySlug != null && categorySlug!.isNotEmpty) ||
      (brandSlug != null && brandSlug!.isNotEmpty) ||
      searchQuery.trim().isNotEmpty ||
      (size != null && size!.isNotEmpty) ||
      (color != null && color!.isNotEmpty) ||
      minPrice != null ||
      maxPrice != null ||
      freeShippingOnly ||
      discountedOnly ||
      sortBy != 'popular';

  int get activeFilterCount {
    int count = 0;
    if (categorySlug != null && categorySlug!.isNotEmpty) count++;
    if (brandSlug != null && brandSlug!.isNotEmpty) count++;
    if (size != null && size!.isNotEmpty) count++;
    if (color != null && color!.isNotEmpty) count++;
    if (minPrice != null || maxPrice != null) count++;
    if (freeShippingOnly) count++;
    if (discountedOnly) count++;
    if (sortBy != 'popular') count++;
    return count;
  }

  FashionFilterState copyWith({
    FashionQuickFilterId? quickFilter,
    String? categorySlug,
    bool clearCategory = false,
    String? brandSlug,
    bool clearBrand = false,
    String? searchQuery,
    String? size,
    bool clearSize = false,
    String? color,
    bool clearColor = false,
    double? minPrice,
    bool clearMinPrice = false,
    double? maxPrice,
    bool clearMaxPrice = false,
    bool? freeShippingOnly,
    bool? discountedOnly,
    String? sortBy,
  }) {
    return FashionFilterState(
      quickFilter: quickFilter ?? this.quickFilter,
      categorySlug: clearCategory ? null : (categorySlug ?? this.categorySlug),
      brandSlug: clearBrand ? null : (brandSlug ?? this.brandSlug),
      searchQuery: searchQuery ?? this.searchQuery,
      size: clearSize ? null : (size ?? this.size),
      color: clearColor ? null : (color ?? this.color),
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      freeShippingOnly: freeShippingOnly ?? this.freeShippingOnly,
      discountedOnly: discountedOnly ?? this.discountedOnly,
      sortBy: sortBy ?? this.sortBy,
    );
  }
}

/// Paginated Fashion products response entity.
@immutable
class FashionProductsPage {
  final List<FashionProduct> items;
  final String? nextCursor;
  final bool hasMore;

  const FashionProductsPage({
    required this.items,
    this.nextCursor,
    this.hasMore = false,
  });
}

/// Aggregated Fashion & Accessories Home Feed entity.
@immutable
class FashionHomeFeed {
  final List<FashionHeroBanner> banners;
  final List<FashionQuickFilter> quickFilters;
  final List<VerifiedFashionBrand> brands;
  final List<FashionCategory> categories;
  final List<FashionProduct> bestSellers;
  final bool isFromCache;

  const FashionHomeFeed({
    required this.banners,
    required this.quickFilters,
    required this.brands,
    required this.categories,
    required this.bestSellers,
    this.isFromCache = false,
  });
}
