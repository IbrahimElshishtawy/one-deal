import 'package:material_ui/material_ui.dart';
import 'package:market_space/features/appliances_decor/domain/models/commerce_category_models.dart';
import 'package:market_space/features/buyer_journey/domain/entities/buyer_journey_models.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';

/// Canonical compatibility groups for Smart Product Comparison.
/// Products may only be compared when they belong to the same compatible group.
enum ComparisonCategoryGroup {
  realEstate('real-estate', 'عقارات', 'Real Estate', Icons.apartment_rounded),
  cars('cars', 'سيارات', 'Cars', Icons.directions_car_filled_rounded),
  electronicsAppliances(
    'electronics-appliances',
    'أجهزة وإلكترونيات',
    'Electronics & Appliances',
    Icons.kitchen_rounded,
  ),
  buildingElectrical(
    'building-electrical',
    'مواد بناء وكهرباء',
    'Building & Electrical',
    Icons.construction_rounded,
  ),
  services('services', 'خدمات', 'Services', Icons.handyman_rounded),
  fashion('fashion', 'موضة وأزياء', 'Fashion', Icons.checkroom_rounded),
  other('other', 'فئة أخرى', 'Other', Icons.category_rounded);

  final String id;
  final String labelAr;
  final String labelEn;
  final IconData icon;

  const ComparisonCategoryGroup(
    this.id,
    this.labelAr,
    this.labelEn,
    this.icon,
  );

  String label({required bool isArabic}) => isArabic ? labelAr : labelEn;

  /// Resolves a backend category slug or name into a canonical compatibility group.
  static ComparisonCategoryGroup resolve(
    String? slug, {
    String? nameAr,
    String? nameEn,
  }) {
    final s = '${slug ?? ''} ${nameEn ?? ''} ${nameAr ?? ''}'.toLowerCase();

    if (_matchesAny(s, const [
      'real-estate',
      'real_estate',
      'realestate',
      'property',
      'apartment',
      'villa',
      'chalet',
      'duplex',
      'land',
      'office',
      'عقار',
      'شقق',
      'شقة',
      'فيلا',
      'أرض',
    ])) {
      return ComparisonCategoryGroup.realEstate;
    }

    if (_matchesAny(s, const [
      'car',
      'auto',
      'vehicle',
      'motor',
      'sedan',
      'suv',
      'سيار',
      'موتور',
    ])) {
      return ComparisonCategoryGroup.cars;
    }

    if (_matchesAny(s, const [
      'building',
      'construction',
      'electrical',
      'steel',
      'rebar',
      'cement',
      'plumbing',
      'ceramic',
      'marble',
      'cable',
      'wire',
      'مواد بناء',
      'بناء',
      'حديد',
      'أسمنت',
      'كهرباء',
      'سباكة',
    ])) {
      return ComparisonCategoryGroup.buildingElectrical;
    }

    if (_matchesAny(s, const [
      'appliance',
      'electronic',
      'mobile',
      'phone',
      'laptop',
      'tv',
      'fridge',
      'washer',
      'ac',
      'air-condition',
      'furniture',
      'decor',
      'أجهزة',
      'اجهزة',
      'إلكترون',
      'الكترون',
      'ثلاجة',
      'غسالة',
      'تكييف',
      'أثاث',
      'ديكور',
    ])) {
      return ComparisonCategoryGroup.electronicsAppliances;
    }

    if (_matchesAny(s, const [
      'service',
      'maintenance',
      'engineering',
      'repair',
      'contracting',
      'خدم',
      'صيانة',
      'هندس',
      'مقاول',
    ])) {
      return ComparisonCategoryGroup.services;
    }

    if (_matchesAny(s, const [
      'fashion',
      'clothing',
      'apparel',
      'shoes',
      'watch',
      'accessor',
      'موضة',
      'أزياء',
      'ملابس',
      'أحذية',
      'إكسسوار',
    ])) {
      return ComparisonCategoryGroup.fashion;
    }

    return ComparisonCategoryGroup.other;
  }

  static bool _matchesAny(String source, List<String> needles) {
    for (final n in needles) {
      if (source.contains(n)) return true;
    }
    return false;
  }
}

/// Lightweight, verified product snapshot used across comparison selection & rendering.
/// Never invents specifications: only carries verified fields present in source models/API.
@immutable
class ComparisonCandidate {
  final String id;
  final String title;
  final double price;
  final double? previousPrice;
  final String currency;
  final String listingKind; // 'sale' | 'rent' | 'service' | 'product'
  final String categorySlug;
  final String categoryNameAr;
  final String categoryNameEn;
  final ComparisonCategoryGroup categoryGroup;
  final String? imageUrl;
  final String sellerName;
  final bool isVerifiedSeller;
  final bool isAvailable;
  final String availabilityStatus;
  final String locationLabelAr;
  final double? rating;
  final int? reviewsCount;
  final Map<String, String> attributes;

  const ComparisonCandidate({
    required this.id,
    required this.title,
    required this.price,
    this.previousPrice,
    this.currency = 'EGP',
    this.listingKind = 'sale',
    required this.categorySlug,
    required this.categoryNameAr,
    required this.categoryNameEn,
    required this.categoryGroup,
    this.imageUrl,
    this.sellerName = '',
    this.isVerifiedSeller = false,
    this.isAvailable = true,
    this.availabilityStatus = 'available',
    this.locationLabelAr = '',
    this.rating,
    this.reviewsCount,
    this.attributes = const {},
  });

  /// Pricing unit key used to determine whether two prices are directly comparable.
  String get pricingUnitKey {
    final unit =
        attributes['unit_of_measure'] ??
        attributes['unit'] ??
        attributes['price_unit'] ??
        '';
    return '${currency.trim().toUpperCase()}|${listingKind.trim().toLowerCase()}|${unit.trim().toLowerCase()}';
  }

  /// Discount percentage if [previousPrice] is verified and strictly greater than [price].
  int? get discountPercent {
    if (previousPrice == null || previousPrice! <= price || price <= 0) {
      return null;
    }
    final pct = (((previousPrice! - price) / previousPrice!) * 100).round();
    return pct > 0 ? pct : null;
  }

  bool isCompatibleWith(ComparisonCandidate other) {
    if (categoryGroup != ComparisonCategoryGroup.other &&
        other.categoryGroup != ComparisonCategoryGroup.other) {
      return categoryGroup == other.categoryGroup;
    }
    if (categoryGroup != other.categoryGroup) return false;
    final a = categorySlug.trim().toLowerCase();
    final b = other.categorySlug.trim().toLowerCase();
    return a.isNotEmpty && a == b;
  }

  ComparisonCandidate mergeWithServerItem(BuyerSavedListing serverItem) {
    final mergedAttrs = <String, String>{...attributes, ...serverItem.specs};
    return ComparisonCandidate(
      id: id,
      title: serverItem.title.isNotEmpty ? serverItem.title : title,
      price: serverItem.price > 0 ? serverItem.price : price,
      previousPrice:
          previousPrice ?? _extractPreviousPrice(mergedAttrs, serverItem.price),
      currency: serverItem.currency.isNotEmpty ? serverItem.currency : currency,
      listingKind: serverItem.listingKind.isNotEmpty
          ? serverItem.listingKind
          : listingKind,
      categorySlug: serverItem.categorySlug.isNotEmpty
          ? serverItem.categorySlug
          : categorySlug,
      categoryNameAr: serverItem.categoryNameAr.isNotEmpty
          ? serverItem.categoryNameAr
          : categoryNameAr,
      categoryNameEn: serverItem.categoryNameEn.isNotEmpty
          ? serverItem.categoryNameEn
          : categoryNameEn,
      categoryGroup: categoryGroup,
      imageUrl: serverItem.imageUrl ?? imageUrl,
      sellerName: serverItem.sellerName.isNotEmpty
          ? serverItem.sellerName
          : sellerName,
      isVerifiedSeller: serverItem.isVerifiedSeller || isVerifiedSeller,
      isAvailable: serverItem.isAvailable,
      availabilityStatus: serverItem.availabilityStatus,
      locationLabelAr: serverItem.locationLabelAr.isNotEmpty
          ? serverItem.locationLabelAr
          : locationLabelAr,
      rating: rating ?? _extractRating(mergedAttrs),
      reviewsCount: reviewsCount ?? _extractReviewsCount(mergedAttrs),
      attributes: mergedAttrs,
    );
  }

  factory ComparisonCandidate.fromListingItem(ListingItem item) {
    final attrs = _stringifyAttributes(item.attributes);
    if (item.condition.isNotEmpty && !attrs.containsKey('condition')) {
      attrs['condition'] = item.condition;
    }
    return ComparisonCandidate(
      id: item.id,
      title: item.title,
      price: item.price,
      previousPrice: _extractPreviousPrice(attrs, item.price),
      currency: item.currency,
      listingKind: item.listingKind,
      categorySlug: item.categorySlug,
      categoryNameAr: item.categoryNameAr,
      categoryNameEn: item.categoryNameEn,
      categoryGroup: ComparisonCategoryGroup.resolve(
        item.categorySlug,
        nameAr: item.categoryNameAr,
        nameEn: item.categoryNameEn,
      ),
      imageUrl: item.primaryImageUrl,
      sellerName: item.sellerName,
      isVerifiedSeller: item.isVerified,
      isAvailable: item.availabilityStatus == 'available',
      availabilityStatus: item.availabilityStatus,
      locationLabelAr: item.localizedLocation('ar'),
      rating: _extractRating(attrs),
      reviewsCount: _extractReviewsCount(attrs),
      attributes: attrs,
    );
  }

  factory ComparisonCandidate.fromBuyerSavedListing(BuyerSavedListing item) {
    final attrs = Map<String, String>.from(item.specs);
    return ComparisonCandidate(
      id: item.id,
      title: item.title,
      price: item.price,
      previousPrice: _extractPreviousPrice(attrs, item.price),
      currency: item.currency,
      listingKind: item.listingKind,
      categorySlug: item.categorySlug,
      categoryNameAr: item.categoryNameAr,
      categoryNameEn: item.categoryNameEn,
      categoryGroup: ComparisonCategoryGroup.resolve(
        item.categorySlug,
        nameAr: item.categoryNameAr,
        nameEn: item.categoryNameEn,
      ),
      imageUrl: item.imageUrl,
      sellerName: item.sellerName,
      isVerifiedSeller: item.isVerifiedSeller,
      isAvailable: item.isAvailable,
      availabilityStatus: item.availabilityStatus,
      locationLabelAr: item.locationLabelAr,
      rating: _extractRating(attrs),
      reviewsCount: _extractReviewsCount(attrs),
      attributes: attrs,
    );
  }

  factory ComparisonCandidate.fromCommerceProduct(CommerceProductItem product) {
    final attrs = _stringifyAttributes(product.attributes ?? const {});
    if (product.brand != null && product.brand!.isNotEmpty) {
      attrs.putIfAbsent('brand', () => product.brand!);
    }
    if (product.condition != null && product.condition!.isNotEmpty) {
      attrs.putIfAbsent('condition', () => product.condition!);
    }
    final slug = product.categorySlug ?? 'home-appliances';
    final nameAr = product.categoryNameAr ?? 'أجهزة منزلية';
    final nameEn = product.categoryNameEn ?? 'Home Appliances';
    return ComparisonCandidate(
      id: product.id,
      title: product.title,
      price: product.price,
      previousPrice: _extractPreviousPrice(attrs, product.price),
      currency: product.currency,
      listingKind: 'sale',
      categorySlug: slug,
      categoryNameAr: nameAr,
      categoryNameEn: nameEn,
      categoryGroup: ComparisonCategoryGroup.resolve(
        slug,
        nameAr: nameAr,
        nameEn: nameEn,
      ),
      imageUrl: product.primaryImageUrl,
      sellerName: product.sellerName ?? '',
      isVerifiedSeller: product.sellerVerified,
      isAvailable: product.availabilityStatus == 'available',
      availabilityStatus: product.availabilityStatus,
      locationLabelAr: product.location,
      rating: _extractRating(attrs),
      reviewsCount: _extractReviewsCount(attrs),
      attributes: attrs,
    );
  }

  static Map<String, String> _stringifyAttributes(Map<String, dynamic> raw) {
    final result = <String, String>{};
    raw.forEach((key, value) {
      if (value == null) return;
      final str = value is List ? value.join('، ') : value.toString().trim();
      if (str.isNotEmpty) {
        result[key] = str;
      }
    });
    return result;
  }

  static double? _extractPreviousPrice(
    Map<String, String> attrs,
    double currentPrice,
  ) {
    for (final k in const [
      'previous_price',
      'previousPrice',
      'original_price',
      'originalPrice',
      'old_price',
      'oldPrice',
    ]) {
      final raw = attrs[k];
      if (raw != null) {
        final parsed = double.tryParse(raw.replaceAll(',', '').trim());
        if (parsed != null && parsed > currentPrice) return parsed;
      }
    }
    return null;
  }

  static double? _extractRating(Map<String, String> attrs) {
    for (final k in const ['rating', 'seller_rating', 'avg_rating']) {
      final raw = attrs[k];
      if (raw != null) {
        final parsed = double.tryParse(raw.trim());
        if (parsed != null && parsed > 0 && parsed <= 5) return parsed;
      }
    }
    return null;
  }

  static int? _extractReviewsCount(Map<String, String> attrs) {
    for (final k in const ['reviews_count', 'reviewsCount', 'review_count']) {
      final raw = attrs[k];
      if (raw != null) {
        final parsed = int.tryParse(raw.trim());
        if (parsed != null && parsed >= 0) return parsed;
      }
    }
    return null;
  }
}

enum ComparisonRowSection { general, specs }

@immutable
class ComparisonAttributeRow {
  final String key;
  final String labelAr;
  final String labelEn;
  final List<String?> values;
  final bool hasDifferences;
  final ComparisonRowSection section;

  const ComparisonAttributeRow({
    required this.key,
    required this.labelAr,
    required this.labelEn,
    required this.values,
    required this.hasDifferences,
    required this.section,
  });

  String label({required bool isArabic}) => isArabic ? labelAr : labelEn;
}

@immutable
class ComparisonMatrix {
  final List<ComparisonCandidate> items;
  final List<ComparisonAttributeRow> rows;
  final String? lowestPriceListingId;
  final bool canHighlightLowestPrice;

  const ComparisonMatrix({
    required this.items,
    required this.rows,
    this.lowestPriceListingId,
    this.canHighlightLowestPrice = false,
  });

  List<ComparisonAttributeRow> filteredRows({required bool differencesOnly}) {
    if (!differencesOnly) return rows;
    return rows.where((r) => r.hasDifferences).toList(growable: false);
  }
}

class _AttrSpecDef {
  final List<String> keys;
  final String labelAr;
  final String labelEn;
  const _AttrSpecDef(this.keys, this.labelAr, this.labelEn);
}

/// Builds a verified-only side-by-side comparison matrix.
/// Never invents values; omits rows where no compared product has verified data.
class ComparisonMatrixBuilder {
  static const _hiddenInternalKeys = {
    'previous_price',
    'previousPrice',
    'original_price',
    'originalPrice',
    'old_price',
    'oldPrice',
    'rating',
    'seller_rating',
    'avg_rating',
    'reviews_count',
    'reviewsCount',
    'review_count',
  };

  static List<_AttrSpecDef> _categorySpecTemplates(
    ComparisonCategoryGroup group,
  ) {
    switch (group) {
      case ComparisonCategoryGroup.electronicsAppliances:
        return const [
          _AttrSpecDef(['brand', 'manufacturer', 'make'], 'العلامة التجارية', 'Brand'),
          _AttrSpecDef(['model', 'model_number'], 'الموديل', 'Model'),
          _AttrSpecDef(['condition'], 'الحالة', 'Condition'),
          _AttrSpecDef(['warranty', 'warranty_months', 'warranty_period'], 'الضمان', 'Warranty'),
          _AttrSpecDef(['dimensions', 'size', 'capacity'], 'الأبعاد / السعة', 'Dimensions'),
          _AttrSpecDef(['energy_efficiency', 'energy_class', 'power_consumption'], 'كفاءة الطاقة', 'Energy Efficiency'),
          _AttrSpecDef(['specifications', 'specs', 'color'], 'المواصفات', 'Specifications'),
        ];
      case ComparisonCategoryGroup.buildingElectrical:
        return const [
          _AttrSpecDef(['material_type', 'material', 'type'], 'نوع الخامة', 'Material Type'),
          _AttrSpecDef(['manufacturer', 'brand'], 'الشركة المصنعة', 'Manufacturer'),
          _AttrSpecDef(['dimensions', 'thickness', 'diameter', 'size'], 'الأبعاد / المقاس', 'Dimensions'),
          _AttrSpecDef(['unit_of_measure', 'unit'], 'وحدة القياس', 'Unit of Measure'),
          _AttrSpecDef(['price_per_unit', 'unit_price'], 'السعر لكل وحدة', 'Price per Unit'),
          _AttrSpecDef(['technical_specs', 'specifications', 'grade', 'voltage'], 'المواصفات الفنية', 'Technical Specs'),
        ];
      case ComparisonCategoryGroup.cars:
        return const [
          _AttrSpecDef(['make', 'brand', 'manufacturer'], 'الماركة', 'Manufacturer'),
          _AttrSpecDef(['model'], 'الموديل', 'Model'),
          _AttrSpecDef(['year', 'model_year'], 'سنة الصنع', 'Year'),
          _AttrSpecDef(['mileage_km', 'mileage', 'kilometers'], 'الكيلومترات', 'Mileage'),
          _AttrSpecDef(['condition'], 'الحالة', 'Condition'),
          _AttrSpecDef(['engine', 'engine_cc', 'engine_capacity', 'fuel_type', 'transmission'], 'المحرك وناقل الحركة', 'Engine & Transmission'),
          _AttrSpecDef(['transmission'], 'ناقل الحركة', 'Transmission'),
          _AttrSpecDef(['fuel_type', 'fuelType'], 'نوع الوقود', 'Fuel Type'),
        ];
      case ComparisonCategoryGroup.realEstate:
        return const [
          _AttrSpecDef(['property_type', 'type', 'unit_type'], 'نوع العقار', 'Property Type'),
          _AttrSpecDef(['area_sqm', 'area', 'land_area_sqm'], 'المساحة', 'Area'),
          _AttrSpecDef(['rooms', 'bedrooms'], 'عدد الغرف', 'Rooms'),
          _AttrSpecDef(['baths', 'bathrooms'], 'عدد الحمامات', 'Bathrooms'),
          _AttrSpecDef(['finishing', 'finishing_status', 'finish_type'], 'حالة التشطيب', 'Finishing Status'),
          _AttrSpecDef(['floor', 'floor_number'], 'الدور', 'Floor'),
          _AttrSpecDef(['payment_method', 'payment_plan'], 'طريقة الدفع', 'Payment Plan'),
        ];
      case ComparisonCategoryGroup.services:
        return const [
          _AttrSpecDef(['service_type', 'specialty', 'type'], 'نوع الخدمة', 'Service Type'),
          _AttrSpecDef(['coverage_area', 'service_area', 'governorate'], 'نطاق التغطية', 'Coverage Area'),
          _AttrSpecDef(['delivery_time', 'turnaround_time', 'duration'], 'مدة التنفيذ', 'Delivery Time'),
          _AttrSpecDef(['included_features', 'features', 'includes'], 'المميزات المشمولة', 'Included Features'),
          _AttrSpecDef(['warranty', 'guarantee'], 'الضمان', 'Warranty'),
        ];
      case ComparisonCategoryGroup.fashion:
        return const [
          _AttrSpecDef(['brand'], 'الماركة', 'Brand'),
          _AttrSpecDef(['size'], 'المقاس', 'Size'),
          _AttrSpecDef(['color'], 'اللون', 'Color'),
          _AttrSpecDef(['material'], 'الخامة', 'Material'),
          _AttrSpecDef(['condition'], 'الحالة', 'Condition'),
        ];
      case ComparisonCategoryGroup.other:
        return const [
          _AttrSpecDef(['brand', 'manufacturer'], 'العلامة التجارية', 'Brand'),
          _AttrSpecDef(['model'], 'الموديل', 'Model'),
          _AttrSpecDef(['condition'], 'الحالة', 'Condition'),
        ];
    }
  }

  static ComparisonMatrix build({
    required List<ComparisonCandidate> items,
    List<BuyerComparisonAttributeDef> serverAttributeDefs = const [],
    required bool isArabic,
  }) {
    if (items.isEmpty) {
      return const ComparisonMatrix(items: [], rows: []);
    }

    final rows = <ComparisonAttributeRow>[];

    // 1. General verified rows
    _addRowIfAny(
      rows,
      key: '_availability',
      labelAr: 'التوفر',
      labelEn: 'Availability',
      section: ComparisonRowSection.general,
      values: items
          .map(
            (i) => _availabilityLabel(i.availabilityStatus, isArabic: isArabic),
          )
          .toList(growable: false),
    );

    _addRowIfAny(
      rows,
      key: '_seller',
      labelAr: 'البائع',
      labelEn: 'Seller',
      section: ComparisonRowSection.general,
      values: items
          .map(
            (i) => i.sellerName.isEmpty
                ? null
                : (i.isVerifiedSeller ? '${i.sellerName} ✓' : i.sellerName),
          )
          .toList(growable: false),
    );

    _addRowIfAny(
      rows,
      key: '_location',
      labelAr: 'الموقع',
      labelEn: 'Location',
      section: ComparisonRowSection.general,
      values: items
          .map((i) => i.locationLabelAr.isEmpty ? null : i.locationLabelAr)
          .toList(growable: false),
    );

    if (items.any((i) => i.discountPercent != null)) {
      _addRowIfAny(
        rows,
        key: '_discount',
        labelAr: 'الخصم',
        labelEn: 'Discount',
        section: ComparisonRowSection.general,
        values: items
            .map(
              (i) => i.discountPercent != null ? '-${i.discountPercent}%' : null,
            )
            .toList(growable: false),
      );
    }

    if (items.any((i) => i.rating != null)) {
      _addRowIfAny(
        rows,
        key: '_rating',
        labelAr: 'التقييم',
        labelEn: 'Rating',
        section: ComparisonRowSection.general,
        values: items.map((i) {
          if (i.rating == null) return null;
          final r = i.rating!.toStringAsFixed(1);
          if (i.reviewsCount != null && i.reviewsCount! > 0) {
            return '$r ★ (${i.reviewsCount})';
          }
          return '$r ★';
        }).toList(growable: false),
      );
    }

    // 2. Category-specific curated verified attributes
    final usedKeys = <String>{..._hiddenInternalKeys};
    final group = items.first.categoryGroup;

    for (final template in _categorySpecTemplates(group)) {
      final matchedValues = items.map((item) {
        for (final k in template.keys) {
          final v = item.attributes[k];
          if (v != null && v.trim().isNotEmpty) {
            return _formatAttributeValue(k, v, isArabic: isArabic);
          }
        }
        return null;
      }).toList(growable: false);

      if (matchedValues.any((v) => v != null && v.isNotEmpty)) {
        usedKeys.addAll(template.keys);
        _addRowIfAny(
          rows,
          key: 'spec_${template.keys.first}',
          labelAr: template.labelAr,
          labelEn: template.labelEn,
          section: ComparisonRowSection.specs,
          values: matchedValues,
        );
      }
    }

    // 3. Server-defined category attribute definitions (real backend fields not already shown)
    for (final def in serverAttributeDefs) {
      if (usedKeys.contains(def.fieldKey)) continue;
      final values = items
          .map((item) {
            final v = item.attributes[def.fieldKey];
            if (v == null || v.trim().isEmpty) return null;
            return _formatAttributeValue(def.fieldKey, v, isArabic: isArabic);
          })
          .toList(growable: false);
      if (values.any((v) => v != null && v.isNotEmpty)) {
        usedKeys.add(def.fieldKey);
        _addRowIfAny(
          rows,
          key: 'def_${def.fieldKey}',
          labelAr: def.labelAr,
          labelEn: def.labelEn,
          section: ComparisonRowSection.specs,
          values: values,
        );
      }
    }

    // 4. Any remaining verified attributes present on compared listings
    final extraKeys = <String>{
      for (final item in items) ...item.attributes.keys,
    }..removeAll(usedKeys);

    for (final k in extraKeys) {
      final values = items
          .map((item) {
            final v = item.attributes[k];
            if (v == null || v.trim().isEmpty) return null;
            return _formatAttributeValue(k, v, isArabic: isArabic);
          })
          .toList(growable: false);
      if (values.any((v) => v != null && v.isNotEmpty)) {
        final label = _humanizeKey(k);
        _addRowIfAny(
          rows,
          key: 'extra_$k',
          labelAr: label,
          labelEn: label,
          section: ComparisonRowSection.specs,
          values: values,
        );
      }
    }

    // 5. Lowest price eligibility: ONLY when >= 2 items, all prices > 0,
    //    identical pricing unit (currency + listingKind + unit_of_measure),
    //    and compatible categories.
    final canHighlightLowest = _canHighlightLowestPrice(items);
    String? lowestId;
    if (canHighlightLowest) {
      final sorted = [...items]..sort((a, b) => a.price.compareTo(b.price));
      if (sorted.first.price < sorted.last.price) {
        lowestId = sorted.first.id;
      }
    }

    return ComparisonMatrix(
      items: items,
      rows: rows,
      lowestPriceListingId: lowestId,
      canHighlightLowestPrice: canHighlightLowest && lowestId != null,
    );
  }

  static bool _canHighlightLowestPrice(List<ComparisonCandidate> items) {
    if (items.length < 2) return false;
    final first = items.first;
    final unitKey = first.pricingUnitKey;
    for (final item in items) {
      if (item.price <= 0) return false;
      if (item.pricingUnitKey != unitKey) return false;
      if (!first.isCompatibleWith(item)) return false;
    }
    return true;
  }

  static void _addRowIfAny(
    List<ComparisonAttributeRow> rows, {
    required String key,
    required String labelAr,
    required String labelEn,
    required ComparisonRowSection section,
    required List<String?> values,
  }) {
    if (!values.any((v) => v != null && v.trim().isNotEmpty)) return;
    final normalizedDistinct = values
        .map((v) => (v ?? '').trim().toLowerCase())
        .toSet();
    final hasDiff = normalizedDistinct.length > 1;
    rows.add(
      ComparisonAttributeRow(
        key: key,
        labelAr: labelAr,
        labelEn: labelEn,
        values: values,
        hasDifferences: hasDiff,
        section: section,
      ),
    );
  }

  static String _availabilityLabel(String status, {required bool isArabic}) {
    switch (status.toLowerCase()) {
      case 'available':
        return isArabic ? 'متاح' : 'Available';
      case 'reserved':
        return isArabic ? 'محجوز' : 'Reserved';
      case 'sold':
        return isArabic ? 'تم البيع' : 'Sold';
      case 'rented':
        return isArabic ? 'مؤجر' : 'Rented';
      case 'out_of_stock':
        return isArabic ? 'غير متوفر' : 'Out of Stock';
      default:
        return isArabic ? 'متاح' : 'Available';
    }
  }

  static String _formatAttributeValue(
    String key,
    String value, {
    required bool isArabic,
  }) {
    final lower = value.trim().toLowerCase();
    if (lower == 'true') return isArabic ? 'نعم' : 'Yes';
    if (lower == 'false') return isArabic ? 'لا' : 'No';
    if (key == 'condition') {
      if (lower == 'new') return isArabic ? 'جديد' : 'New';
      if (lower == 'used') return isArabic ? 'مستعمل' : 'Used';
    }
    if ((key == 'area_sqm' || key == 'land_area_sqm') &&
        !lower.contains('م') &&
        !lower.contains('m')) {
      return isArabic ? '$value م²' : '$value m²';
    }
    if (key == 'mileage_km' && !lower.contains('كم') && !lower.contains('km')) {
      return isArabic ? '$value كم' : '$value km';
    }
    return value.trim();
  }

  static String _humanizeKey(String key) {
    return key
        .replaceAll('_', ' ')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }
}
