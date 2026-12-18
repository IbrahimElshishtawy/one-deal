import 'package:market_space/core/marketplace/section_home_models.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';

/// Fixed 3-tab structure for the Real Estate Explore Discovery Center.
enum RealEstateExploreTab {
  reels,
  projects,
  deals;

  static RealEstateExploreTab fromQuery(String? raw) {
    switch (raw?.trim().toLowerCase()) {
      case 'projects':
      case 'developers':
        return RealEstateExploreTab.projects;
      case 'deals':
      case 'hot-deals':
        return RealEstateExploreTab.deals;
      case 'reels':
      case 'videos':
      default:
        return RealEstateExploreTab.reels;
    }
  }
}

/// Real computed Area Price Guide entry derived strictly from live listings
/// with valid positive price and area (m²).
class AreaPriceGuideEntry {
  final String areaKey;
  final String areaName;
  final String cityName;
  final String governorateName;
  final String propertyTypeLabel;
  final double avgPricePerSqm;
  final int sampleCount;
  final double? trendPercent; // Null unless real historical data exists

  const AreaPriceGuideEntry({
    required this.areaKey,
    required this.areaName,
    required this.cityName,
    required this.governorateName,
    required this.propertyTypeLabel,
    required this.avgPricePerSqm,
    required this.sampleCount,
    this.trendPercent,
  });

  String get displayLocation {
    if (areaName.isNotEmpty && cityName.isNotEmpty && areaName != cityName) {
      return '$areaName، $cityName';
    }
    return areaName.isNotEmpty
        ? areaName
        : (cityName.isNotEmpty ? cityName : governorateName);
  }
}

/// Real developer / project listing presentation model.
/// Optional payment & delivery metadata is strictly populated only when present
/// in backend listing attributes.
class RealEstateProjectCardModel {
  final String listingId;
  final String projectName;
  final String developerName;
  final String? developerAccountId;
  final String location;
  final String? imageUrl;
  final List<String> unitTypes;
  final String? downPayment;
  final String? installmentDuration;
  final String? deliveryYear;
  final String? projectStatus;
  final double startingPrice;
  final String currency;

  const RealEstateProjectCardModel({
    required this.listingId,
    required this.projectName,
    required this.developerName,
    this.developerAccountId,
    required this.location,
    this.imageUrl,
    this.unitTypes = const [],
    this.downPayment,
    this.installmentDuration,
    this.deliveryYear,
    this.projectStatus,
    required this.startingPrice,
    this.currency = 'EGP',
  });

  bool get hasPaymentPlan =>
      (downPayment != null && downPayment!.isNotEmpty) ||
      (installmentDuration != null && installmentDuration!.isNotEmpty);
}

enum HotDealFilter {
  all,
  belowMarket,
  immediateDelivery,
  cashOnly,
  noBroker,
}

/// Real estate deal item with strict data integrity checks.
class HotDealItem {
  final ListingItem listing;
  final double? originalPrice;
  final int? discountPercent;
  final bool isBelowMarket;
  final double? areaAvgPricePerSqm;
  final bool isImmediateDelivery;
  final bool isCashOnly;
  final bool isNoBroker;

  const HotDealItem({
    required this.listing,
    this.originalPrice,
    this.discountPercent,
    this.isBelowMarket = false,
    this.areaAvgPricePerSqm,
    this.isImmediateDelivery = false,
    this.isCashOnly = false,
    this.isNoBroker = false,
  });

  bool get hasValidDiscount =>
      originalPrice != null &&
      originalPrice! > listing.price &&
      listing.price > 0 &&
      discountPercent != null &&
      discountPercent! > 0;

  bool get isQualifyingDeal =>
      hasValidDiscount ||
      isBelowMarket ||
      isImmediateDelivery ||
      isCashOnly ||
      isNoBroker;

  bool matchesFilter(HotDealFilter filter) {
    switch (filter) {
      case HotDealFilter.all:
        return true;
      case HotDealFilter.belowMarket:
        return isBelowMarket;
      case HotDealFilter.immediateDelivery:
        return isImmediateDelivery;
      case HotDealFilter.cashOnly:
        return isCashOnly;
      case HotDealFilter.noBroker:
        return isNoBroker;
    }
  }
}

double? parsePositiveDouble(dynamic raw) {
  if (raw == null) return null;
  if (raw is num) {
    final d = raw.toDouble();
    return d > 0 && d.isFinite ? d : null;
  }
  final parsed = double.tryParse(raw.toString().replaceAll(',', '').trim());
  if (parsed == null || parsed <= 0 || !parsed.isFinite) return null;
  return parsed;
}

double? extractListingAreaSqm(ListingItem item) {
  final attrs = item.attributes;
  return parsePositiveDouble(
    attrs['area_sqm'] ?? attrs['land_area_sqm'] ?? attrs['area'],
  );
}

bool _isSaleListing(ListingItem item) =>
    item.listingKind.toLowerCase() != 'rent' &&
    !item.categorySlug.contains('rent');

String _cleanTypeLabel(ListingItem item, bool isArabic) {
  final raw = isArabic
      ? (item.categoryNameAr.isNotEmpty
            ? item.categoryNameAr
            : item.categoryNameEn)
      : (item.categoryNameEn.isNotEmpty
            ? item.categoryNameEn
            : item.categoryNameAr);
  if (raw.isEmpty) return isArabic ? 'عقار' : 'Property';
  return raw
      .replaceAll(' للبيع', '')
      .replaceAll(' للإيجار', '')
      .replaceAll(' for Sale', '')
      .replaceAll(' for Rent', '')
      .trim();
}

/// Computes REAL average price per m² grouped by area + property type.
/// Requires valid sale price > 0 and valid area_sqm > 0.
/// Never invents synthetic prices or trend percentages.
List<AreaPriceGuideEntry> computeAreaPriceGuide(
  List<ListingItem> listings, {
  required bool isArabic,
}) {
  final buckets = <String, _AreaPriceAccumulator>{};

  for (final item in listings) {
    if (!_isSaleListing(item) || item.price <= 0) continue;
    final areaSqm = extractListingAreaSqm(item);
    if (areaSqm == null || areaSqm <= 0) continue;

    final areaName = item.areaNameAr.trim();
    final cityName = item.cityNameAr.trim();
    final govName = item.governorateNameAr.trim();
    final locKey = areaName.isNotEmpty
        ? '$cityName::$areaName'
        : (cityName.isNotEmpty ? cityName : govName);
    if (locKey.isEmpty) continue;

    final typeLabel = _cleanTypeLabel(item, isArabic);
    final bucketKey = '$locKey::$typeLabel';
    final pricePerSqm = item.price / areaSqm;

    final acc = buckets.putIfAbsent(
      bucketKey,
      () => _AreaPriceAccumulator(
        areaKey: locKey,
        areaName: areaName.isNotEmpty ? areaName : cityName,
        cityName: cityName,
        governorateName: govName,
        propertyTypeLabel: typeLabel,
      ),
    );
    acc.totalPricePerSqm += pricePerSqm;
    acc.count += 1;

    final trend = parsePositiveDouble(item.attributes['price_trend_percent']);
    if (trend != null && acc.trendPercent == null) {
      acc.trendPercent = trend;
    }
  }

  final entries = buckets.values
      .map(
        (b) => AreaPriceGuideEntry(
          areaKey: b.areaKey,
          areaName: b.areaName,
          cityName: b.cityName,
          governorateName: b.governorateName,
          propertyTypeLabel: b.propertyTypeLabel,
          avgPricePerSqm: b.totalPricePerSqm / b.count,
          sampleCount: b.count,
          trendPercent: b.trendPercent,
        ),
      )
      .toList()
    ..sort((a, b) => b.sampleCount.compareTo(a.sampleCount));

  return entries;
}

class _AreaPriceAccumulator {
  final String areaKey;
  final String areaName;
  final String cityName;
  final String governorateName;
  final String propertyTypeLabel;
  double totalPricePerSqm = 0;
  int count = 0;
  double? trendPercent;

  _AreaPriceAccumulator({
    required this.areaKey,
    required this.areaName,
    required this.cityName,
    required this.governorateName,
    required this.propertyTypeLabel,
  });
}

/// Extracts real projects / developer compounds from verified developer listings
/// or listings carrying real project metadata.
List<RealEstateProjectCardModel> extractProjectsFromListings(
  List<ListingItem> listings,
  List<SectionProviderItem> approvedDevelopers, {
  required bool isArabic,
}) {
  final approvedIds = approvedDevelopers.map((d) => d.id).toSet();
  final results = <RealEstateProjectCardModel>[];

  for (final item in listings) {
    final attrs = item.attributes;
    final hasProjectAttr =
        attrs['project_name'] != null ||
        attrs['down_payment'] != null ||
        attrs['installment_years'] != null ||
        attrs['delivery_year'] != null ||
        attrs['project_status'] != null;
    final isApprovedDevListing =
        item.sellerType == 'company' ||
        item.sellerType == 'developer' ||
        (item.accountId != null && approvedIds.contains(item.accountId));

    if (!hasProjectAttr && !isApprovedDevListing) continue;

    final rawUnits = attrs['unit_types'];
    final unitTypes = <String>[];
    if (rawUnits is List) {
      unitTypes.addAll(
        rawUnits.map((e) => e.toString().trim()).where((e) => e.isNotEmpty),
      );
    } else if (rawUnits is String && rawUnits.trim().isNotEmpty) {
      unitTypes.add(rawUnits.trim());
    } else {
      unitTypes.add(_cleanTypeLabel(item, isArabic));
    }

    final downPaymentRaw = attrs['down_payment']?.toString().trim();
    final installmentRaw = attrs['installment_years']?.toString().trim();
    final deliveryYearRaw = attrs['delivery_year']?.toString().trim();
    final statusRaw = attrs['project_status']?.toString().trim();

    final locParts = [
      if (item.areaNameAr.trim().isNotEmpty) item.areaNameAr.trim(),
      if (item.cityNameAr.trim().isNotEmpty) item.cityNameAr.trim(),
      if (item.governorateNameAr.trim().isNotEmpty)
        item.governorateNameAr.trim(),
    ];

    results.add(
      RealEstateProjectCardModel(
        listingId: item.id,
        projectName: attrs['project_name']?.toString().trim().isNotEmpty == true
            ? attrs['project_name'].toString().trim()
            : item.title,
        developerName: item.sellerName,
        developerAccountId: item.accountId,
        location: locParts.join('، '),
        imageUrl: item.primaryImageUrl,
        unitTypes: unitTypes,
        downPayment: downPaymentRaw != null && downPaymentRaw.isNotEmpty
            ? downPaymentRaw
            : null,
        installmentDuration:
            installmentRaw != null && installmentRaw.isNotEmpty
            ? installmentRaw
            : null,
        deliveryYear: deliveryYearRaw != null && deliveryYearRaw.isNotEmpty
            ? deliveryYearRaw
            : null,
        projectStatus: statusRaw != null && statusRaw.isNotEmpty
            ? statusRaw
            : null,
        startingPrice: item.price,
        currency: item.currency,
      ),
    );
  }

  return results;
}

/// Evaluates real listings for Hot Deals with strict data integrity:
/// - Discount is ONLY computed when `original_price` / `previous_price` > `price` > 0.
/// - Below-market classification requires >= 2 reference listings in the same area
///   and a genuine price/m² at least 8% below that area average.
/// - Immediate delivery requires an explicit real delivery attribute.
List<HotDealItem> computeHotDeals(
  List<ListingItem> listings,
  List<AreaPriceGuideEntry> priceGuide,
) {
  // Build area reference map ONLY for areas with >= 2 real listings
  final areaAvgByKey = <String, double>{};
  for (final entry in priceGuide) {
    if (entry.sampleCount >= 2 && entry.avgPricePerSqm > 0) {
      areaAvgByKey[entry.areaKey] = entry.avgPricePerSqm;
    }
  }

  final deals = <HotDealItem>[];
  for (final item in listings) {
    final attrs = item.attributes;

    // 1. Verified discount strictly from real previous/original price
    final rawOriginal = parsePositiveDouble(
      attrs['original_price'] ??
          attrs['previous_price'] ??
          attrs['old_price'],
    );
    double? validOriginalPrice;
    int? discountPercent;
    if (rawOriginal != null && item.price > 0 && rawOriginal > item.price) {
      final pct = (((rawOriginal - item.price) / rawOriginal) * 100).round();
      if (pct >= 1 && pct <= 90) {
        validOriginalPrice = rawOriginal;
        discountPercent = pct;
      }
    }

    // 2. Verified below-market classification against real area average
    bool isBelowMarket = false;
    double? refAvg;
    if (_isSaleListing(item) && item.price > 0) {
      final areaSqm = extractListingAreaSqm(item);
      final areaName = item.areaNameAr.trim();
      final cityName = item.cityNameAr.trim();
      final govName = item.governorateNameAr.trim();
      final locKey = areaName.isNotEmpty
          ? '$cityName::$areaName'
          : (cityName.isNotEmpty ? cityName : govName);
      final avg = areaAvgByKey[locKey];
      if (areaSqm != null && areaSqm > 0 && avg != null && avg > 0) {
        final itemPricePerSqm = item.price / areaSqm;
        if (itemPricePerSqm < avg * 0.92) {
          isBelowMarket = true;
          refAvg = avg;
        }
      }
    }

    // 3. Verified immediate delivery from real attribute
    final deliveryRaw =
        (attrs['delivery_status'] ?? attrs['delivery'] ?? '')
            .toString()
            .toLowerCase()
            .trim();
    final isImmediateDelivery =
        attrs['ready_to_move'] == true ||
        attrs['immediate_delivery'] == true ||
        deliveryRaw == 'immediate' ||
        deliveryRaw == 'ready' ||
        deliveryRaw.contains('فوري');

    // 4. Verified cash-only payment method
    final paymentRaw =
        (attrs['payment_method'] ?? '').toString().toLowerCase().trim();
    final isCashOnly =
        paymentRaw == 'cash' ||
        paymentRaw == 'كاش' ||
        paymentRaw.contains('كاش فوري');

    // 5. Verified no-broker / direct from owner
    final isNoBroker =
        attrs['no_broker'] == true ||
        attrs['commission_free'] == true ||
        item.sellerType.toLowerCase() == 'individual';

    final deal = HotDealItem(
      listing: item,
      originalPrice: validOriginalPrice,
      discountPercent: discountPercent,
      isBelowMarket: isBelowMarket,
      areaAvgPricePerSqm: refAvg,
      isImmediateDelivery: isImmediateDelivery,
      isCashOnly: isCashOnly,
      isNoBroker: isNoBroker,
    );

    if (deal.isQualifyingDeal) {
      deals.add(deal);
    }
  }

  // Sort deals with verified discounts or below-market first
  deals.sort((a, b) {
    final aScore =
        (a.hasValidDiscount ? 2 : 0) + (a.isBelowMarket ? 1 : 0);
    final bScore =
        (b.hasValidDiscount ? 2 : 0) + (b.isBelowMarket ? 1 : 0);
    if (bScore != aScore) return bScore.compareTo(aScore);
    return (b.discountPercent ?? 0).compareTo(a.discountPercent ?? 0);
  });

  return deals;
}

/// Returns ONLY the quick filters that can genuinely match at least one item
/// in the current dataset (plus `all` always).
List<HotDealFilter> availableHotDealFilters(List<HotDealItem> deals) {
  return [
    HotDealFilter.all,
    if (deals.any((d) => d.isBelowMarket)) HotDealFilter.belowMarket,
    if (deals.any((d) => d.isImmediateDelivery))
      HotDealFilter.immediateDelivery,
    if (deals.any((d) => d.isCashOnly)) HotDealFilter.cashOnly,
    if (deals.any((d) => d.isNoBroker)) HotDealFilter.noBroker,
  ];
}
