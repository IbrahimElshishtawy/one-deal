import 'package:flutter/foundation.dart';

/// Immutable domain entity for a Hero promo banner in Home Services & Maintenance.
@immutable
class ServicesHeroBanner {
  final String id;
  final String badgeText;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final String? imageUrl;
  final String? targetRoute;
  final String? targetCategorySlug;

  const ServicesHeroBanner({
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

/// Urgent home service specialty type.
enum UrgentServiceType { plumber, electrician, acMaintenance }

/// Immutable domain entity for an Urgent Home Service quick-action chip.
@immutable
class UrgentServiceOption {
  final UrgentServiceType type;
  final String labelAr;
  final String labelEn;
  final String descriptionAr;
  final String etaMinutesAr;
  final String categorySlug;

  const UrgentServiceOption({
    required this.type,
    required this.labelAr,
    required this.labelEn,
    required this.descriptionAr,
    this.etaMinutesAr = '30 - 45 دقيقة',
    required this.categorySlug,
  });
}

/// Result of submitting an urgent home service booking request.
@immutable
class UrgentServiceBookingResult {
  final String bookingId;
  final UrgentServiceType type;
  final String statusMessageAr;
  final bool isFallbackDispatch;

  const UrgentServiceBookingResult({
    required this.bookingId,
    required this.type,
    required this.statusMessageAr,
    this.isFallbackDispatch = false,
  });
}

/// Immutable domain entity for a verified technician or service company.
@immutable
class VerifiedServiceProvider {
  final String id;
  final String name;
  final String slug;
  final String? avatarUrl;
  final bool isVerified;
  final String specialtyAr;
  final double rating;
  final int completedJobs;

  const VerifiedServiceProvider({
    required this.id,
    required this.name,
    required this.slug,
    this.avatarUrl,
    this.isVerified = true,
    this.specialtyAr = '',
    this.rating = 4.9,
    this.completedJobs = 0,
  });
}

/// Immutable domain entity for a Home Service category tile.
@immutable
class ServiceCategory {
  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final String iconKey;
  final int listingsCount;

  const ServiceCategory({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    required this.iconKey,
    this.listingsCount = 0,
  });
}

/// Immutable domain entity for a Popular Service card.
@immutable
class ServiceItem {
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

  const ServiceItem({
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
}

/// Immutable filter state for Home Services discovery.
@immutable
class ServicesFilterState {
  final String? categorySlug;
  final String searchQuery;
  final double? minPrice;
  final double? maxPrice;
  final bool warrantyIncludedOnly;
  final bool immediateVisitOnly;
  final double? minRating;
  final bool verifiedProvidersOnly;
  final String sortBy; // popular | newest | price_asc | price_desc

  const ServicesFilterState({
    this.categorySlug,
    this.searchQuery = '',
    this.minPrice,
    this.maxPrice,
    this.warrantyIncludedOnly = false,
    this.immediateVisitOnly = false,
    this.minRating,
    this.verifiedProvidersOnly = false,
    this.sortBy = 'popular',
  });

  bool get hasActiveFilters =>
      (categorySlug != null && categorySlug!.isNotEmpty) ||
      searchQuery.trim().isNotEmpty ||
      minPrice != null ||
      maxPrice != null ||
      warrantyIncludedOnly ||
      immediateVisitOnly ||
      minRating != null ||
      verifiedProvidersOnly ||
      sortBy != 'popular';

  int get activeFilterCount {
    int count = 0;
    if (categorySlug != null && categorySlug!.isNotEmpty) count++;
    if (minPrice != null || maxPrice != null) count++;
    if (warrantyIncludedOnly) count++;
    if (immediateVisitOnly) count++;
    if (minRating != null) count++;
    if (verifiedProvidersOnly) count++;
    if (sortBy != 'popular') count++;
    return count;
  }

  ServicesFilterState copyWith({
    String? categorySlug,
    bool clearCategory = false,
    String? searchQuery,
    double? minPrice,
    bool clearMinPrice = false,
    double? maxPrice,
    bool clearMaxPrice = false,
    bool? warrantyIncludedOnly,
    bool? immediateVisitOnly,
    double? minRating,
    bool clearMinRating = false,
    bool? verifiedProvidersOnly,
    String? sortBy,
  }) {
    return ServicesFilterState(
      categorySlug: clearCategory ? null : (categorySlug ?? this.categorySlug),
      searchQuery: searchQuery ?? this.searchQuery,
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      warrantyIncludedOnly: warrantyIncludedOnly ?? this.warrantyIncludedOnly,
      immediateVisitOnly: immediateVisitOnly ?? this.immediateVisitOnly,
      minRating: clearMinRating ? null : (minRating ?? this.minRating),
      verifiedProvidersOnly:
          verifiedProvidersOnly ?? this.verifiedProvidersOnly,
      sortBy: sortBy ?? this.sortBy,
    );
  }
}

/// Paginated services list response entity.
@immutable
class ServicesPageResult {
  final List<ServiceItem> items;
  final String? nextCursor;
  final bool hasMore;

  const ServicesPageResult({
    required this.items,
    this.nextCursor,
    this.hasMore = false,
  });
}

/// Aggregated Home Services & Maintenance Home Feed entity.
@immutable
class ServicesHomeFeed {
  final List<ServicesHeroBanner> banners;
  final List<UrgentServiceOption> urgentOptions;
  final List<VerifiedServiceProvider> providers;
  final List<ServiceCategory> categories;
  final List<ServiceItem> popularServices;
  final bool isFromCache;

  const ServicesHomeFeed({
    required this.banners,
    required this.urgentOptions,
    required this.providers,
    required this.categories,
    required this.popularServices,
    this.isFromCache = false,
  });
}
