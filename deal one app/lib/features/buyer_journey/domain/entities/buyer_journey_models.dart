import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_interest_status.dart';

/// Sub-sections inside the Buyer Journey Center.
enum BuyerJourneySection {
  overview('overview', 'نظرة عامة', 'Overview', Icons.dashboard_rounded),
  saved('saved', 'المحفوظات', 'Saved', Icons.bookmark_rounded),
  collections('collections', 'المجموعات', 'Collections', Icons.folder_special_rounded),
  compare('compare', 'المقارنة', 'Compare', Icons.compare_arrows_rounded);

  final String id;
  final String labelAr;
  final String labelEn;
  final IconData icon;

  const BuyerJourneySection(this.id, this.labelAr, this.labelEn, this.icon);

  String label({required bool isArabic}) => isArabic ? labelAr : labelEn;
}

/// Sorting options for Saved Listings.
enum BuyerSortOption {
  newestSaved('newest', 'الأحدث إضافة', 'Recently Added'),
  oldestSaved('oldest', 'الأقدم إضافة', 'Oldest Added'),
  priceLowToHigh('price_asc', 'السعر: من الأقل للأعلى', 'Price: Low to High'),
  priceHighToLow('price_desc', 'السعر: من الأعلى للأقل', 'Price: High to Low'),
  statusPriority('status_priority', 'أولوية رحلة الشراء', 'Journey Priority'),
  recentlyUpdated('recently_updated', 'آخر تحديث', 'Recently Updated');

  final String apiValue;
  final String labelAr;
  final String labelEn;

  const BuyerSortOption(this.apiValue, this.labelAr, this.labelEn);

  String label({required bool isArabic}) => isArabic ? labelAr : labelEn;
}

/// Availability filter for Favorites Center.
enum BuyerAvailabilityFilter {
  all('all', 'الكل', 'All'),
  available('available', 'متاح', 'Available'),
  unavailable('unavailable', 'غير متاح', 'Unavailable');

  final String id;
  final String labelAr;
  final String labelEn;

  const BuyerAvailabilityFilter(this.id, this.labelAr, this.labelEn);

  String label({required bool isArabic}) => isArabic ? labelAr : labelEn;
}

/// UI view state for async rendering & testability.
enum BuyerViewStateMode { normal, empty, loading, error }

/// Canonical marketplace category metadata reused across Buyer Journey.
@immutable
class BuyerCategoryMeta {
  final String slug;
  final String nameAr;
  final String nameEn;
  final IconData icon;
  final Color accentColor;

  const BuyerCategoryMeta({
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    required this.icon,
    required this.accentColor,
  });

  String label({required bool isArabic}) => isArabic ? nameAr : nameEn;
}

/// Saved listing record inside the Buyer Journey Center (backed by real API).
/// Note: `interestStatus` is nullable per Option A1 (`null` = UNCLASSIFIED).
/// Note: `privateNote` is isolated to the owning buyer's journey model and never stored
/// in shared public listing caches.
@immutable
class BuyerSavedListing {
  final String id;
  final String favoriteId;
  final String title;
  final String subtitle;
  final String categoryId;
  final String? parentCategoryId;
  final String categorySlug; // Canonical root bucket slug for statistics & filtering
  final String rawCategorySlug; // Original leaf category slug from API
  final String? parentCategorySlug;
  final String categoryNameAr;
  final String categoryNameEn;
  final double price;
  final String currency;
  final String priceUnitAr;
  final String listingKind; // 'sale' | 'rent' | 'service' | 'product'
  final String availabilityStatus;
  final bool isAvailable;
  final String conditionAr;
  final String cityAr;
  final String governorateAr;
  final String sellerName;
  final bool isVerifiedSeller;
  final String? imageUrl;
  final BuyerInterestStatus? interestStatus;
  final DateTime savedAt;
  final DateTime lastUpdatedAt;
  final String privateNote;
  final List<String> collectionIds;
  final Map<String, String> specs;
  final int viewsCount;
  final int favoritesCount;
  final Color accentColor;
  final IconData categoryIcon;

  const BuyerSavedListing({
    required this.id,
    this.favoriteId = '',
    required this.title,
    this.subtitle = '',
    this.categoryId = '',
    this.parentCategoryId,
    required this.categorySlug,
    this.rawCategorySlug = '',
    this.parentCategorySlug,
    required this.categoryNameAr,
    required this.categoryNameEn,
    required this.price,
    this.currency = 'EGP',
    this.priceUnitAr = '',
    required this.listingKind,
    this.availabilityStatus = 'available',
    this.isAvailable = true,
    this.conditionAr = '',
    required this.cityAr,
    required this.governorateAr,
    required this.sellerName,
    required this.isVerifiedSeller,
    this.imageUrl,
    this.interestStatus,
    required this.savedAt,
    required this.lastUpdatedAt,
    this.privateNote = '',
    this.collectionIds = const [],
    this.specs = const {},
    this.viewsCount = 0,
    this.favoritesCount = 0,
    required this.accentColor,
    required this.categoryIcon,
  });

  String get locationLabelAr {
    if (cityAr.isNotEmpty && governorateAr.isNotEmpty) {
      return '$cityAr، $governorateAr';
    }
    return governorateAr.isNotEmpty ? governorateAr : cityAr;
  }

  int get statusPriorityRank => interestStatus?.priority ?? 99;

  /// Verified previous price extracted from listing attributes when strictly higher than [price].
  double? get previousPrice {
    for (final k in const [
      'previous_price',
      'previousPrice',
      'original_price',
      'originalPrice',
      'old_price',
      'oldPrice',
    ]) {
      final raw = specs[k];
      if (raw != null) {
        final parsed = double.tryParse(raw.replaceAll(',', '').trim());
        if (parsed != null && parsed > price) return parsed;
      }
    }
    return null;
  }

  /// Verified discount percentage when [previousPrice] is available.
  int? get discountPercent {
    final prev = previousPrice;
    if (prev == null || prev <= price || price <= 0) return null;
    final pct = (((prev - price) / prev) * 100).round();
    return pct > 0 ? pct : null;
  }

  BuyerSavedListing copyWith({
    BuyerInterestStatus? interestStatus,
    bool clearInterestStatus = false,
    DateTime? lastUpdatedAt,
    String? privateNote,
    List<String>? collectionIds,
  }) {
    return BuyerSavedListing(
      id: id,
      favoriteId: favoriteId,
      title: title,
      subtitle: subtitle,
      categoryId: categoryId,
      parentCategoryId: parentCategoryId,
      categorySlug: categorySlug,
      rawCategorySlug: rawCategorySlug,
      parentCategorySlug: parentCategorySlug,
      categoryNameAr: categoryNameAr,
      categoryNameEn: categoryNameEn,
      price: price,
      currency: currency,
      priceUnitAr: priceUnitAr,
      listingKind: listingKind,
      availabilityStatus: availabilityStatus,
      isAvailable: isAvailable,
      conditionAr: conditionAr,
      cityAr: cityAr,
      governorateAr: governorateAr,
      sellerName: sellerName,
      isVerifiedSeller: isVerifiedSeller,
      imageUrl: imageUrl,
      interestStatus:
          clearInterestStatus ? null : (interestStatus ?? this.interestStatus),
      savedAt: savedAt,
      lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
      privateNote: privateNote ?? this.privateNote,
      collectionIds: collectionIds ?? this.collectionIds,
      specs: specs,
      viewsCount: viewsCount,
      favoritesCount: favoritesCount,
      accentColor: accentColor,
      categoryIcon: categoryIcon,
    );
  }
}

/// Custom buyer collection grouping saved listings (persisted via backend API).
@immutable
class BuyerCollection {
  final String id;
  final String nameAr;
  final String nameEn;
  final String descriptionAr;
  final IconData icon;
  final Color accentColor;
  final int itemCount;
  final double totalValue;
  final List<String> listingIds;
  final List<String> previewImages;

  const BuyerCollection({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.descriptionAr = '',
    required this.icon,
    required this.accentColor,
    this.itemCount = 0,
    this.totalValue = 0,
    this.listingIds = const [],
    this.previewImages = const [],
  });

  String title({required bool isArabic}) => isArabic ? nameAr : nameEn;

  BuyerCollection copyWith({
    String? nameAr,
    String? nameEn,
    String? descriptionAr,
    Color? accentColor,
    int? itemCount,
    double? totalValue,
    List<String>? listingIds,
  }) {
    return BuyerCollection(
      id: id,
      nameAr: nameAr ?? this.nameAr,
      nameEn: nameEn ?? this.nameEn,
      descriptionAr: descriptionAr ?? this.descriptionAr,
      icon: icon,
      accentColor: accentColor ?? this.accentColor,
      itemCount: itemCount ?? this.itemCount,
      totalValue: totalValue ?? this.totalValue,
      listingIds: listingIds ?? this.listingIds,
      previewImages: previewImages,
    );
  }
}

/// Category-specific attribute definition returned by POST /favorites/compare.
@immutable
class BuyerComparisonAttributeDef {
  final String fieldKey;
  final String labelAr;
  final String labelEn;
  final String fieldType;

  const BuyerComparisonAttributeDef({
    required this.fieldKey,
    required this.labelAr,
    required this.labelEn,
    required this.fieldType,
  });

  String label({required bool isArabic}) => isArabic ? labelAr : labelEn;
}

/// Live comparison payload from POST /favorites/compare.
@immutable
class BuyerComparisonResult {
  final List<BuyerSavedListing> items;
  final List<String> unavailableIds;
  final List<BuyerComparisonAttributeDef> attributeDefinitions;

  const BuyerComparisonResult({
    required this.items,
    this.unavailableIds = const [],
    this.attributeDefinitions = const [],
  });
}

/// Paginated response wrapper for Buyer Journey favorites.
@immutable
class BuyerFavoritesPage {
  final List<BuyerSavedListing> items;
  final int total;
  final int page;
  final int limit;
  final int totalPages;

  const BuyerFavoritesPage({
    required this.items,
    required this.total,
    required this.page,
    required this.limit,
    required this.totalPages,
  });

  bool get hasMore => page < totalPages;
}
