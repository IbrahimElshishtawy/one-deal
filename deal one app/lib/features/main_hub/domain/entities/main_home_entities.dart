import 'package:flutter/foundation.dart';

/// Immutable domain entity for a Hero promotional banner on the Main Super-App Home.
@immutable
class MainHomeHeroBanner {
  final String id;
  final String badgeText;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final String? imageUrl;
  final String targetRoute;

  const MainHomeHeroBanner({
    required this.id,
    required this.badgeText,
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    this.imageUrl,
    required this.targetRoute,
  });
}

/// Immutable domain entity for one of the 6 Super-App verticals.
@immutable
class SuperAppSection {
  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final String route;
  final String iconKey;
  final int listingsCount;

  const SuperAppSection({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    required this.route,
    required this.iconKey,
    this.listingsCount = 0,
  });
}

/// Immutable domain entity for the Seller Verification CTA banner.
@immutable
class VerificationBannerConfig {
  final bool visible;
  final String titleAr;
  final String subtitleAr;
  final String targetRoute;

  const VerificationBannerConfig({
    this.visible = true,
    this.titleAr = 'تداول بأمان مع بائعين موثقين',
    this.subtitleAr =
        'وثّق حسابك كبائع معتمد لزيادة ثقة المشترين ومضاعفة مبيعاتك.',
    this.targetRoute = '/seller-verification',
  });
}

/// Immutable domain entity for a cross-vertical Global Listing card.
@immutable
class GlobalListingItem {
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

  const GlobalListingItem({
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
}

/// Immutable filter state for Global Listings on Main Home.
@immutable
class GlobalFilterState {
  final String? sectionSlug;
  final String searchQuery;
  final double? minPrice;
  final double? maxPrice;
  final bool verifiedSellersOnly;
  final String sortBy; // newest | price_asc | price_desc

  const GlobalFilterState({
    this.sectionSlug,
    this.searchQuery = '',
    this.minPrice,
    this.maxPrice,
    this.verifiedSellersOnly = false,
    this.sortBy = 'newest',
  });

  bool get hasActiveFilters =>
      (sectionSlug != null && sectionSlug!.isNotEmpty) ||
      searchQuery.trim().isNotEmpty ||
      minPrice != null ||
      maxPrice != null ||
      verifiedSellersOnly ||
      sortBy != 'newest';

  int get activeFilterCount {
    int count = 0;
    if (sectionSlug != null && sectionSlug!.isNotEmpty) count++;
    if (minPrice != null || maxPrice != null) count++;
    if (verifiedSellersOnly) count++;
    if (sortBy != 'newest') count++;
    return count;
  }

  GlobalFilterState copyWith({
    String? sectionSlug,
    bool clearSection = false,
    String? searchQuery,
    double? minPrice,
    bool clearMinPrice = false,
    double? maxPrice,
    bool clearMaxPrice = false,
    bool? verifiedSellersOnly,
    String? sortBy,
  }) {
    return GlobalFilterState(
      sectionSlug: clearSection ? null : (sectionSlug ?? this.sectionSlug),
      searchQuery: searchQuery ?? this.searchQuery,
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      verifiedSellersOnly: verifiedSellersOnly ?? this.verifiedSellersOnly,
      sortBy: sortBy ?? this.sortBy,
    );
  }
}

/// Paginated global listings response entity.
@immutable
class GlobalListingsPage {
  final List<GlobalListingItem> items;
  final String? nextCursor;
  final bool hasMore;

  const GlobalListingsPage({
    required this.items,
    this.nextCursor,
    this.hasMore = false,
  });
}

/// Aggregated Flagship Main Home Feed entity.
@immutable
class MainHomeFeed {
  final List<MainHomeHeroBanner> banners;
  final List<SuperAppSection> sections;
  final VerificationBannerConfig verificationBanner;
  final List<GlobalListingItem> latestListings;
  final bool isFromCache;

  const MainHomeFeed({
    required this.banners,
    required this.sections,
    required this.verificationBanner,
    required this.latestListings,
    this.isFromCache = false,
  });
}
