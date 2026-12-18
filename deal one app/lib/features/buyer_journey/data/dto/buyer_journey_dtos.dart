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

  /// Resolves a listing's category hierarchy (`categoryId`, `parentCategoryId`,
  /// `parentCategorySlug`, `rawCategorySlug`) into one of the 6 canonical
  /// marketplace category buckets without relying on Arabic display names.
  static BuyerCategoryMeta resolveHierarchy({
    String? categoryId,
    String? parentCategoryId,
    String? parentSlug,
    String? slug,
  }) {
    // 1. Check explicit parent slug first (preserves parent-child hierarchy)
    final fromParent = _matchCanonicalSlug(parentSlug);
    if (fromParent != null) return fromParent;

    // 2. Check leaf slug directly
    final fromLeaf = _matchCanonicalSlug(slug);
    if (fromLeaf != null) return fromLeaf;

    // 3. Fallback: match known root category UUIDs when slugs are absent
    final idBucket = _matchKnownRootId(parentCategoryId) ??
        _matchKnownRootId(categoryId);
    if (idBucket != null) return idBucket;

    return const BuyerCategoryMeta(
      slug: 'other',
      nameAr: 'أخرى',
      nameEn: 'Other',
      icon: Icons.category_rounded,
      accentColor: Color(0xFF64748B),
    );
  }

  static BuyerCategoryMeta resolve(String? slug) {
    return resolveHierarchy(slug: slug);
  }

  static BuyerCategoryMeta? _matchKnownRootId(String? id) {
    final normalized = (id ?? '').trim().toLowerCase();
    if (normalized.isEmpty) return null;
    const rootIdMap = <String, String>{
      '3225f217-45d4-45dc-976f-200eadca74cd': 'real-estate',
      '3f3f8d62-d7b2-4150-8dc2-58203f304ac6': 'real-estate',
      'f4c6002b-c597-4339-90a9-acc455e91e9c': 'real-estate',
      '82cdd139-7a29-44b8-9524-985e896e194e': 'cars',
      '41994b6a-ccd5-45ad-b66f-064468f0ff73': 'cars',
      'a35059fa-9503-4f29-a642-2b3cc7fe39e7': 'home-appliances',
      'd35dd0e2-0556-487a-921d-ee9ffffabd41': 'home-appliances',
      '50386477-0f74-4625-b758-ad396ab919ac': 'home-appliances',
      '480bd751-0548-4c56-9ae1-b9fa803ac9ec': 'home-appliances',
      '3d5d4ea6-8061-4c73-87a3-08c32a8fc10b': 'services',
      '678d78df-e633-4511-b9f5-aea222d58006': 'building-materials',
      'd6714d74-3cf5-4016-9ae4-6bb06d07bcfd': 'fashion',
    };
    final targetSlug = rootIdMap[normalized];
    if (targetSlug == null) return null;
    return canonical.firstWhere((c) => c.slug == targetSlug);
  }

  static BuyerCategoryMeta? _matchCanonicalSlug(String? rawSlug) {
    final s = (rawSlug ?? '').trim().toLowerCase();
    if (s.isEmpty) return null;

    for (final meta in canonical) {
      if (meta.slug == s) return meta;
    }

    if (_containsAny(s, const [
      'real-estate',
      'real_estate',
      'properties',
      'property',
      'apartment',
      'villa',
      'chalet',
      'duplex',
      'commercial-unit',
      'land',
      'office',
    ])) {
      return canonical.firstWhere((c) => c.slug == 'real-estate');
    }

    if (_containsAny(s, const [
      'car',
      'vehicle',
      'auto',
      'motor',
      'spare-part',
    ])) {
      return canonical.firstWhere((c) => c.slug == 'cars');
    }

    if (_containsAny(s, const [
      'building',
      'construction',
      'electrical-suppl',
      'steel',
      'rebar',
      'cement',
      'ceramic',
      'marble',
      'cable',
      'wire',
      'paint',
      'plumbing',
    ])) {
      return canonical.firstWhere((c) => c.slug == 'building-materials');
    }

    if (_containsAny(s, const [
      'home-appliance',
      'electronics',
      'appliance',
      'furniture',
      'decor',
      'mobile',
      'phone',
      'laptop',
      'tv',
      'cooker',
      'oven',
      'washing',
      'washer',
      'fridge',
      'refrigerator',
      'air-condition',
      'kitchen',
    ])) {
      return canonical.firstWhere((c) => c.slug == 'home-appliances');
    }

    if (_containsAny(s, const [
      'service',
      'maintenance',
      'engineering',
      'repair',
      'contracting',
      'cleaning',
    ])) {
      return canonical.firstWhere((c) => c.slug == 'services');
    }

    if (_containsAny(s, const [
      'fashion',
      'clothing',
      'apparel',
      'shoes',
      'watch',
      'accessor',
      'bag',
    ])) {
      return canonical.firstWhere((c) => c.slug == 'fashion');
    }

    return null;
  }

  static bool _containsAny(String source, List<String> needles) {
    for (final n in needles) {
      if (source.contains(n)) return true;
    }
    return false;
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
    final parentCategory = category?['parent'] as Map<String, dynamic>?;
    final categoryId = (category?['id'] ?? listing['categoryId'] ?? '').toString();
    final parentCategoryId =
        (parentCategory?['id'] ?? category?['parentId'])?.toString();
    final rawSlug = (category?['slug'] as String?) ?? 'other';
    final parentSlug = parentCategory?['slug'] as String?;
    final catMeta = BuyerCategoryCatalog.resolveHierarchy(
      categoryId: categoryId,
      parentCategoryId: parentCategoryId,
      parentSlug: parentSlug,
      slug: rawSlug,
    );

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
      categoryId: categoryId,
      parentCategoryId: parentCategoryId,
      categorySlug: catMeta.slug,
      rawCategorySlug: rawSlug,
      parentCategorySlug: parentSlug,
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
    final parentCategory = category?['parent'] as Map<String, dynamic>?;
    final categoryId = (category?['id'] ?? json['categoryId'] ?? '').toString();
    final parentCategoryId =
        (parentCategory?['id'] ?? category?['parentId'])?.toString();
    final rawSlug = (category?['slug'] as String?) ?? 'other';
    final parentSlug = parentCategory?['slug'] as String?;
    final catMeta = BuyerCategoryCatalog.resolveHierarchy(
      categoryId: categoryId,
      parentCategoryId: parentCategoryId,
      parentSlug: parentSlug,
      slug: rawSlug,
    );
    final listingKind = (json['listingKind'] as String?) ?? 'sale';
    final createdAt =
        DateTime.tryParse((json['createdAt'] ?? '').toString()) ?? DateTime.now();

    return BuyerSavedListing(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      categoryId: categoryId,
      parentCategoryId: parentCategoryId,
      categorySlug: catMeta.slug,
      rawCategorySlug: rawSlug,
      parentCategorySlug: parentSlug,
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
