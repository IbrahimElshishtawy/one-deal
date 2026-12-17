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
  newestSaved('الأحدث حفظاً', 'Newest Saved'),
  priceLowToHigh('السعر: الأقل أولاً', 'Price: Low to High'),
  priceHighToLow('السعر: الأعلى أولاً', 'Price: High to Low'),
  statusPriority('أولوية رحلة الشراء', 'Journey Priority'),
  recentlyUpdated('آخر تحديث', 'Recently Updated');

  final String labelAr;
  final String labelEn;

  const BuyerSortOption(this.labelAr, this.labelEn);

  String label({required bool isArabic}) => isArabic ? labelAr : labelEn;
}

/// UI state preview mode for QA & resilient state rendering.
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

/// Saved listing record inside the Buyer Journey Center (local mock model).
@immutable
class BuyerSavedListing {
  final String id;
  final String title;
  final String subtitle;
  final String categorySlug;
  final String categoryNameAr;
  final String categoryNameEn;
  final double price;
  final String priceUnitAr;
  final String listingKind; // 'sale' | 'rent' | 'service'
  final String conditionAr;
  final String cityAr;
  final String governorateAr;
  final String sellerName;
  final bool isVerifiedSeller;
  final BuyerInterestStatus interestStatus;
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
    required this.title,
    required this.subtitle,
    required this.categorySlug,
    required this.categoryNameAr,
    required this.categoryNameEn,
    required this.price,
    this.priceUnitAr = '',
    required this.listingKind,
    required this.conditionAr,
    required this.cityAr,
    required this.governorateAr,
    required this.sellerName,
    required this.isVerifiedSeller,
    required this.interestStatus,
    required this.savedAt,
    required this.lastUpdatedAt,
    this.privateNote = '',
    this.collectionIds = const [],
    this.specs = const {},
    required this.viewsCount,
    required this.favoritesCount,
    required this.accentColor,
    required this.categoryIcon,
  });

  String get locationLabelAr => '$cityAr، $governorateAr';

  BuyerSavedListing copyWith({
    BuyerInterestStatus? interestStatus,
    DateTime? lastUpdatedAt,
    String? privateNote,
    List<String>? collectionIds,
  }) {
    return BuyerSavedListing(
      id: id,
      title: title,
      subtitle: subtitle,
      categorySlug: categorySlug,
      categoryNameAr: categoryNameAr,
      categoryNameEn: categoryNameEn,
      price: price,
      priceUnitAr: priceUnitAr,
      listingKind: listingKind,
      conditionAr: conditionAr,
      cityAr: cityAr,
      governorateAr: governorateAr,
      sellerName: sellerName,
      isVerifiedSeller: isVerifiedSeller,
      interestStatus: interestStatus ?? this.interestStatus,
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

/// Custom buyer collection grouping saved listings.
@immutable
class BuyerCollection {
  final String id;
  final String nameAr;
  final String nameEn;
  final String descriptionAr;
  final IconData icon;
  final Color accentColor;

  const BuyerCollection({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.descriptionAr,
    required this.icon,
    required this.accentColor,
  });

  String title({required bool isArabic}) => isArabic ? nameAr : nameEn;
}
