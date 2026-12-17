import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_interest_status.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';

/// Canonical category visual metadata (icons & accent colors) for real API categories.
class BuyerCategoryCatalog {
  static const List<BuyerCategoryMeta> canonical = [
    BuyerCategoryMeta(
      slug: 'real-estate',
      nameAr: 'عقارات',
      nameEn: 'Real Estate',
      icon: Icons.apartment_rounded,
      accentColor: Color(0xFF3B82F6),
    ),
    BuyerCategoryMeta(
      slug: 'cars',
      nameAr: 'سيارات',
      nameEn: 'Cars',
      icon: Icons.directions_car_filled_rounded,
      accentColor: Color(0xFF06B6D4),
    ),
    BuyerCategoryMeta(
      slug: 'home-appliances',
      nameAr: 'أجهزة منزلية',
      nameEn: 'Home Appliances',
      icon: Icons.kitchen_rounded,
      accentColor: Color(0xFF8B5CF6),
    ),
    BuyerCategoryMeta(
      slug: 'services',
      nameAr: 'خدمات',
      nameEn: 'Services',
      icon: Icons.handyman_rounded,
      accentColor: Color(0xFFF59E0B),
    ),
    BuyerCategoryMeta(
      slug: 'building-materials',
      nameAr: 'مواد بناء',
      nameEn: 'Building Materials',
      icon: Icons.construction_rounded,
      accentColor: Color(0xFF22C55E),
    ),
    BuyerCategoryMeta(
      slug: 'fashion',
      nameAr: 'موضة وأزياء',
      nameEn: 'Fashion',
      icon: Icons.checkroom_rounded,
      accentColor: Color(0xFFEC4899),
    ),
  ];

  static BuyerCategoryMeta resolve(String? slug) {
    final normalized = (slug ?? '').trim().toLowerCase();
    for (final meta in canonical) {
      if (meta.slug == normalized) return meta;
    }
    return const BuyerCategoryMeta(
      slug: 'other',
      nameAr: 'أخرى',
      nameEn: 'Other',
      icon: Icons.category_rounded,
      accentColor: Color(0xFF64748B),
    );
  }
}

Color parseHexColor(String? hex, {Color fallback = const Color(0xFF3B82F6)}) {
  if (hex == null || hex.trim().isEmpty) return fallback;
  final cleaned = hex.trim().replaceFirst('#', '');
  if (cleaned.length == 6) {
    final parsed = int.tryParse('FF$cleaned', radix: 16);
    if (parsed != null) return Color(parsed);
  }
  return fallback;
}

Map<String, String> mapListingAttributes(dynamic rawAttributes) {
  if (rawAttributes is! Map) return const {};
  final result = <String, String>{};
  rawAttributes.forEach((key, value) {
    if (key == null || value == null) return;
    final str = value is List ? value.join(', ') : value.toString().trim();
    if (str.isNotEmpty) {
      result[key.toString()] = str;
    }
  });
  return result;
}

class BuyerJourneyMapper {
  static BuyerSavedListing favoriteItemFromJson(Map<String, dynamic> json) {
    final listing = (json['listing'] as Map<String, dynamic>?) ?? json;
    final category = listing['category'] as Map<String, dynamic>?;
    final slug = (category?['slug'] as String?) ?? 'other';
    final catMeta = BuyerCategoryCatalog.resolve(slug);

    final media = listing['media'];
    String? primaryImage = listing['primaryImageUrl'] as String?;
    if ((primaryImage == null || primaryImage.isEmpty) &&
        media is List &&
        media.isNotEmpty &&
        media.first is Map) {
      primaryImage = (media.first as Map)['publicUrl'] as String?;
    }

    final savedAt =
        DateTime.tryParse((json['savedAt'] ?? json['createdAt'] ?? '').toString()) ??
            DateTime.now();
    final updatedAt =
        DateTime.tryParse((json['updatedAt'] ?? '').toString()) ?? savedAt;

    final rawCollections = json['collectionIds'];
    final collectionIds = rawCollections is List
        ? rawCollections.map((e) => e.toString()).toList(growable: false)
        : const <String>[];

    final listingKind = (listing['listingKind'] as String?) ?? 'sale';
    final priceUnitAr = listingKind == 'rent' ? 'شهرياً' : '';

    return BuyerSavedListing(
      id: (listing['id'] ?? '').toString(),
      favoriteId: (json['favoriteId'] ?? '').toString(),
      title: (listing['title'] ?? '').toString(),
      subtitle: (listing['description'] ?? '').toString(),
      categorySlug: slug,
      categoryNameAr: (category?['nameAr'] as String?) ?? catMeta.nameAr,
      categoryNameEn: (category?['nameEn'] as String?) ?? catMeta.nameEn,
      price: _toDouble(listing['price']),
      currency: (listing['currency'] as String?) ?? 'EGP',
      priceUnitAr: priceUnitAr,
      listingKind: listingKind,
      availabilityStatus:
          (listing['availabilityStatus'] as String?) ?? 'available',
      isAvailable: (json['isAvailable'] as bool?) ??
          ((listing['availabilityStatus'] as String?) ?? 'available') ==
              'available',
      conditionAr: _availabilityLabelAr(
        (listing['availabilityStatus'] as String?) ?? 'available',
      ),
      cityAr: (listing['cityName'] ?? listing['areaName'] ?? '').toString(),
      governorateAr: (listing['governorateName'] ?? '').toString(),
      sellerName: (listing['sellerName'] ?? '').toString(),
      isVerifiedSeller:
          (listing['isVerified'] as bool?) ??
          (listing['isVerifiedSeller'] as bool?) ??
          false,
      imageUrl: primaryImage,
      interestStatus: BuyerInterestStatus.fromApi(
        json['interestStatus'] as String?,
      ),
      savedAt: savedAt,
      lastUpdatedAt: updatedAt,
      privateNote: (json['privateNote'] as String?) ?? '',
      collectionIds: collectionIds,
      specs: mapListingAttributes(listing['attributes']),
      viewsCount: _toInt(listing['viewsCount']),
      favoritesCount: _toInt(listing['favoritesCount']),
      accentColor: catMeta.accentColor,
      categoryIcon: catMeta.icon,
    );
  }

  static BuyerSavedListing comparedItemFromJson(Map<String, dynamic> json) {
    final category = json['category'] as Map<String, dynamic>?;
    final slug = (category?['slug'] as String?) ?? 'other';
    final catMeta = BuyerCategoryCatalog.resolve(slug);
    final listingKind = (json['listingKind'] as String?) ?? 'sale';
    final createdAt =
        DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? DateTime.now();

    return BuyerSavedListing(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      categorySlug: slug,
      categoryNameAr: (category?['nameAr'] as String?) ?? catMeta.nameAr,
      categoryNameEn: (category?['nameEn'] as String?) ?? catMeta.nameEn,
      price: _toDouble(json['price']),
      currency: (json['currency'] as String?) ?? 'EGP',
      priceUnitAr: listingKind == 'rent' ? 'شهرياً' : '',
      listingKind: listingKind,
      availabilityStatus:
          (json['availabilityStatus'] as String?) ?? 'available',
      isAvailable: (json['isAvailable'] as bool?) ?? true,
      conditionAr: _availabilityLabelAr(
        (json['availabilityStatus'] as String?) ?? 'available',
      ),
      cityAr: (json['cityName'] ?? json['areaName'] ?? '').toString(),
      governorateAr: (json['governorateName'] ?? '').toString(),
      sellerName: (json['sellerName'] ?? '').toString(),
      isVerifiedSeller: (json['isVerifiedSeller'] as bool?) ?? false,
      imageUrl: json['primaryImageUrl'] as String?,
      interestStatus: BuyerInterestStatus.fromApi(
        json['interestStatus'] as String?,
      ),
      savedAt: createdAt,
      lastUpdatedAt: createdAt,
      specs: mapListingAttributes(json['attributes']),
      accentColor: catMeta.accentColor,
      categoryIcon: catMeta.icon,
    );
  }

  static BuyerCollection collectionFromJson(Map<String, dynamic> json) {
    final name = (json['name'] ?? '').toString();
    final listingIds = (json['listingIds'] is List)
        ? (json['listingIds'] as List)
            .map((e) => e.toString())
            .toList(growable: false)
        : const <String>[];
    final previewImages = (json['previewImages'] is List)
        ? (json['previewImages'] as List)
            .map((e) => e.toString())
            .toList(growable: false)
        : const <String>[];

    return BuyerCollection(
      id: (json['id'] ?? '').toString(),
      nameAr: name,
      nameEn: name,
      descriptionAr: (json['description'] as String?) ?? '',
      icon: Icons.folder_special_rounded,
      accentColor: parseHexColor(json['colorHex'] as String?),
      itemCount: _toInt(json['itemCount']),
      totalValue: _toDouble(json['totalValue']),
      listingIds: listingIds,
      previewImages: previewImages,
    );
  }

  static BuyerComparisonResult comparisonResultFromJson(
    Map<String, dynamic> json,
  ) {
    final rawItems = (json['items'] as List?) ?? const [];
    final rawUnavailable = (json['unavailableIds'] as List?) ?? const [];
    final rawDefs = (json['attributeDefinitions'] as List?) ?? const [];

    return BuyerComparisonResult(
      items: rawItems
          .whereType<Map<String, dynamic>>()
          .map(comparedItemFromJson)
          .toList(growable: false),
      unavailableIds: rawUnavailable
          .map((e) => e.toString())
          .toList(growable: false),
      attributeDefinitions: rawDefs
          .whereType<Map<String, dynamic>>()
          .map(
            (d) => BuyerComparisonAttributeDef(
              fieldKey: (d['fieldKey'] ?? '').toString(),
              labelAr: (d['labelAr'] ?? d['fieldKey'] ?? '').toString(),
              labelEn: (d['labelEn'] ?? d['fieldKey'] ?? '').toString(),
              fieldType: (d['fieldType'] ?? 'text').toString(),
            ),
          )
          .toList(growable: false),
    );
  }

  static double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String _availabilityLabelAr(String status) {
    switch (status) {
      case 'available':
        return 'متاح';
      case 'reserved':
        return 'محجوز';
      case 'sold':
        return 'تم البيع';
      case 'rented':
        return 'مؤجر';
      case 'out_of_stock':
        return 'نفذت الكمية';
      default:
        return status;
    }
  }
}
