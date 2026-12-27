import 'package:flutter/foundation.dart';

/// Immutable domain entity for a Hero promotional banner in Cars & Maintenance.
@immutable
class AutomotiveHeroBanner {
  final String id;
  final String badgeText;
  final String title;
  final String subtitle;
  final String ctaLabel;
  final String? imageUrl;
  final String? targetRoute;
  final String? targetCategorySlug;

  const AutomotiveHeroBanner({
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

/// Emergency roadside assistance service type.
enum SosServiceType { towing, fuel, battery }

/// Immutable domain entity for an Emergency SOS quick-action option.
@immutable
class EmergencySosOption {
  final SosServiceType type;
  final String labelAr;
  final String labelEn;
  final String descriptionAr;
  final String etaMinutesAr;

  const EmergencySosOption({
    required this.type,
    required this.labelAr,
    required this.labelEn,
    required this.descriptionAr,
    this.etaMinutesAr = '15 - 25 دقيقة',
  });
}

/// Result of dispatching an Emergency SOS request.
@immutable
class SosDispatchResult {
  final String requestId;
  final SosServiceType type;
  final String statusMessageAr;
  final bool isFallbackDispatch;

  const SosDispatchResult({
    required this.requestId,
    required this.type,
    required this.statusMessageAr,
    this.isFallbackDispatch = false,
  });
}

/// Immutable domain entity for a car brand avatar in the horizontal rail.
@immutable
class CarBrand {
  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final String? logoUrl;
  final bool isVerified;

  const CarBrand({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    this.logoUrl,
    this.isVerified = true,
  });
}

/// Immutable domain entity for an Automotive & Maintenance category tile.
@immutable
class AutomotiveCategory {
  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final String iconKey;
  final int listingsCount;

  const AutomotiveCategory({
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    required this.iconKey,
    this.listingsCount = 0,
  });
}

/// Immutable domain entity for a Car / Vehicle listing card.
@immutable
class CarListing {
  final String id;
  final String title;
  final String brand;
  final String model;
  final int? year;
  final String transmissionAr;
  final int? mileageKm;
  final double price;
  final String currency;
  final String conditionAr; // جديد | مستعمل
  final double rating;
  final String? imageUrl;
  final String categorySlug;
  final bool installmentAvailable;
  final bool isVerifiedSeller;

  const CarListing({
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
}

/// Immutable filter state for Cars & Maintenance discovery.
@immutable
class AutomotiveFilterState {
  final String? categorySlug;
  final String? brandSlug;
  final String searchQuery;
  final int? minYear;
  final int? maxYear;
  final double? minPrice;
  final double? maxPrice;
  final int? maxMileageKm;
  final String? transmission; // أوتوماتيك | مانيوال
  final String? paymentType; // كاش | تقسيط
  final String? condition; // new | used
  final bool verifiedSellersOnly;
  final String sortBy; // newest | price_asc | price_desc

  const AutomotiveFilterState({
    this.categorySlug,
    this.brandSlug,
    this.searchQuery = '',
    this.minYear,
    this.maxYear,
    this.minPrice,
    this.maxPrice,
    this.maxMileageKm,
    this.transmission,
    this.paymentType,
    this.condition,
    this.verifiedSellersOnly = false,
    this.sortBy = 'newest',
  });

  bool get hasActiveFilters =>
      (categorySlug != null && categorySlug!.isNotEmpty) ||
      (brandSlug != null && brandSlug!.isNotEmpty) ||
      searchQuery.trim().isNotEmpty ||
      minYear != null ||
      maxYear != null ||
      minPrice != null ||
      maxPrice != null ||
      maxMileageKm != null ||
      (transmission != null && transmission!.isNotEmpty) ||
      (paymentType != null && paymentType!.isNotEmpty) ||
      (condition != null && condition!.isNotEmpty) ||
      verifiedSellersOnly ||
      sortBy != 'newest';

  int get activeFilterCount {
    int count = 0;
    if (categorySlug != null && categorySlug!.isNotEmpty) count++;
    if (brandSlug != null && brandSlug!.isNotEmpty) count++;
    if (minYear != null || maxYear != null) count++;
    if (minPrice != null || maxPrice != null) count++;
    if (maxMileageKm != null) count++;
    if (transmission != null && transmission!.isNotEmpty) count++;
    if (paymentType != null && paymentType!.isNotEmpty) count++;
    if (condition != null && condition!.isNotEmpty) count++;
    if (verifiedSellersOnly) count++;
    if (sortBy != 'newest') count++;
    return count;
  }

  AutomotiveFilterState copyWith({
    String? categorySlug,
    bool clearCategory = false,
    String? brandSlug,
    bool clearBrand = false,
    String? searchQuery,
    int? minYear,
    bool clearMinYear = false,
    int? maxYear,
    bool clearMaxYear = false,
    double? minPrice,
    bool clearMinPrice = false,
    double? maxPrice,
    bool clearMaxPrice = false,
    int? maxMileageKm,
    bool clearMaxMileage = false,
    String? transmission,
    bool clearTransmission = false,
    String? paymentType,
    bool clearPaymentType = false,
    String? condition,
    bool clearCondition = false,
    bool? verifiedSellersOnly,
    String? sortBy,
  }) {
    return AutomotiveFilterState(
      categorySlug: clearCategory ? null : (categorySlug ?? this.categorySlug),
      brandSlug: clearBrand ? null : (brandSlug ?? this.brandSlug),
      searchQuery: searchQuery ?? this.searchQuery,
      minYear: clearMinYear ? null : (minYear ?? this.minYear),
      maxYear: clearMaxYear ? null : (maxYear ?? this.maxYear),
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      maxMileageKm:
          clearMaxMileage ? null : (maxMileageKm ?? this.maxMileageKm),
      transmission:
          clearTransmission ? null : (transmission ?? this.transmission),
      paymentType: clearPaymentType ? null : (paymentType ?? this.paymentType),
      condition: clearCondition ? null : (condition ?? this.condition),
      verifiedSellersOnly: verifiedSellersOnly ?? this.verifiedSellersOnly,
      sortBy: sortBy ?? this.sortBy,
    );
  }
}

/// Paginated Car listings response entity.
@immutable
class AutomotiveListingsPage {
  final List<CarListing> items;
  final String? nextCursor;
  final bool hasMore;

  const AutomotiveListingsPage({
    required this.items,
    this.nextCursor,
    this.hasMore = false,
  });
}

/// Aggregated Cars & Maintenance Home Feed entity.
@immutable
class AutomotiveHomeFeed {
  final List<AutomotiveHeroBanner> banners;
  final List<EmergencySosOption> sosOptions;
  final List<CarBrand> brands;
  final List<AutomotiveCategory> categories;
  final List<CarListing> recentCars;
  final bool isFromCache;

  const AutomotiveHomeFeed({
    required this.banners,
    required this.sosOptions,
    required this.brands,
    required this.categories,
    required this.recentCars,
    this.isFromCache = false,
  });
}
