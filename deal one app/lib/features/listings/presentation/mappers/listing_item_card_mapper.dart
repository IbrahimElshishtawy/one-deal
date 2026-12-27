import 'package:intl/intl.dart' hide TextDirection;

import 'package:market_space/core/widgets/cards/models/listing_card_view_data.dart';
import 'package:market_space/features/listings/domain/entities/listing_entity.dart';

/// Maps a generic [ListingItem] into [ListingCardViewData] with vertical-aware
/// badges, micro-specs, price units, and contextual CTA action types.
extension ListingItemCardMapperX on ListingItem {
  ListingCardViewData toCardViewData({
    required bool isFavorite,
    bool isArabic = true,
  }) {
    final section = _resolveSectionType(categorySlug);
    final attrs = attributes;

    final rawCondition = condition.trim().isNotEmpty
        ? condition.trim()
        : attrs['condition']?.toString().trim() ?? '';
    final normalizedCondition = rawCondition.toUpperCase();
    final isNew =
        normalizedCondition == 'NEW' || rawCondition.contains('جديد');
    final isUsed =
        normalizedCondition == 'USED' || rawCondition.contains('مستعمل');

    final (badgeLabel, badgeVariant) = _resolveBadge(
      section: section,
      isNew: isNew,
      isUsed: isUsed,
      isVerified: isVerified,
      attrs: attrs,
      isArabic: isArabic,
    );

    final brand = attrs['brand']?.toString().trim();
    final providerOrBrand = (brand != null && brand.isNotEmpty)
        ? brand
        : (sellerName.trim().isNotEmpty
              ? sellerName.trim()
              : (isArabic ? categoryNameAr : categoryNameEn));

    final ratingNum = (attrs['rating'] as num?)?.toDouble();
    final rating = (ratingNum != null && ratingNum > 0) ? ratingNum : null;

    final unitSuffix =
        attrs['unit_of_measure']?.toString().trim() ??
        attrs['unitAr']?.toString().trim() ??
        attrs['unit']?.toString().trim();

    final microSpecs = _buildMicroSpecs(
      section: section,
      attrs: attrs,
      isArabic: isArabic,
    );

    final actionType = switch (section) {
      'materials' => ListingCardActionType.addToRfq,
      'cars' => ListingCardActionType.call,
      'real_estate' || 'services' => ListingCardActionType.chat,
      _ => ListingCardActionType.addToCart,
    };

    return ListingCardViewData(
      id: id,
      sectionType: section,
      title: title,
      imageUrl: primaryImageUrl ?? '',
      badgeLabel: badgeLabel,
      badgeVariant: badgeVariant,
      providerOrBrandName: providerOrBrand,
      isVerified: isVerified,
      rating: rating,
      microSpecs: microSpecs,
      formattedPrice: formatListingCardPrice(
        price,
        currency: currency,
        unitSuffix: section == 'materials' ? unitSuffix : null,
        isArabic: isArabic,
      ),
      actionType: actionType,
      isFavorite: isFavorite,
    );
  }

  String _resolveSectionType(String slug) {
    final s = slug.toLowerCase();
    if (s.contains('car') ||
        s.contains('auto') ||
        s.contains('vehicle') ||
        s.contains('motor') ||
        s.contains('spare-part')) {
      return 'cars';
    }
    if (s.contains('real-estate') ||
        s.contains('apartment') ||
        s.contains('villa') ||
        s.contains('property') ||
        s.contains('chalet') ||
        s.contains('land') ||
        s.contains('office') ||
        s.contains('shop')) {
      return 'real_estate';
    }
    if (s.contains('material') ||
        s.contains('steel') ||
        s.contains('cement') ||
        s.contains('electrical') ||
        s.contains('plumbing') ||
        s.contains('construction') ||
        s.contains('paint') ||
        s.contains('ceramic')) {
      return 'materials';
    }
    if (s.contains('service') ||
        s.contains('maintenance') ||
        s.contains('engineering') ||
        s.contains('cleaning') ||
        s.contains('moving')) {
      return 'services';
    }
    if (s.contains('fashion') ||
        s.contains('cloth') ||
        s.contains('shoe') ||
        s.contains('watch') ||
        s.contains('bag') ||
        s.contains('accessor')) {
      return 'fashion';
    }
    return 'appliances';
  }

  (String?, ListingBadgeVariant) _resolveBadge({
    required String section,
    required bool isNew,
    required bool isUsed,
    required bool isVerified,
    required Map<String, dynamic> attrs,
    required bool isArabic,
  }) {
    if (section == 'real_estate') {
      if (isVerified) {
        return (isArabic ? 'موثق' : 'Verified', ListingBadgeVariant.info);
      }
      if (isFeatured) {
        return (isArabic ? 'مميز' : 'Featured', ListingBadgeVariant.warning);
      }
      return (null, ListingBadgeVariant.neutral);
    }

    if (section == 'materials') {
      if (attrs['bulkDiscount'] == true || attrs['wholesale'] == true) {
        return (
          isArabic ? 'خصم كميات' : 'Bulk Discount',
          ListingBadgeVariant.warning,
        );
      }
      if (isVerified) {
        return (isArabic ? 'مورد موثق' : 'Verified', ListingBadgeVariant.info);
      }
      return (
        isArabic ? 'توريد فوري' : 'Ready Stock',
        ListingBadgeVariant.success,
      );
    }

    if (isNew) {
      return (isArabic ? 'جديد' : 'New', ListingBadgeVariant.success);
    }
    if (isUsed) {
      return (isArabic ? 'مستعمل' : 'Used', ListingBadgeVariant.warning);
    }
    if (isVerified) {
      return (isArabic ? 'موثق' : 'Verified', ListingBadgeVariant.info);
    }
    return (null, ListingBadgeVariant.neutral);
  }

  String? _buildMicroSpecs({
    required String section,
    required Map<String, dynamic> attrs,
    required bool isArabic,
  }) {
    final city = cityNameAr.trim().isNotEmpty
        ? cityNameAr.trim()
        : governorateNameAr.trim();
    final parts = <String>[];

    switch (section) {
      case 'real_estate':
        final area = attrs['area_sqm'] ?? attrs['area'] ?? attrs['size'];
        final rooms = attrs['bedrooms'] ?? attrs['rooms'];
        final baths = attrs['bathrooms'] ?? attrs['baths'];
        if (area != null) {
          parts.add(isArabic ? '$area م²' : '$area m²');
        }
        if (rooms != null) {
          parts.add(isArabic ? '$rooms غرف' : '$rooms Beds');
        }
        if (baths != null) {
          parts.add(isArabic ? '$baths حمام' : '$baths Baths');
        }
        if (parts.isEmpty && city.isNotEmpty) parts.add(city);

      case 'cars':
        final transmission = attrs['transmission']?.toString().trim();
        final mileage = attrs['mileage_km'] ?? attrs['mileage'];
        if (transmission != null && transmission.isNotEmpty) {
          parts.add(transmission);
        }
        if (mileage is num && mileage > 0) {
          final km = NumberFormat('#,##0', 'en_US').format(mileage.round());
          parts.add(isArabic ? '$km كم' : '$km km');
        }
        if (city.isNotEmpty) parts.add(city);

      case 'materials':
        final delivery = attrs['delivery']?.toString().trim();
        if (delivery != null && delivery.isNotEmpty) {
          parts.add(delivery);
        } else {
          parts.add(isArabic ? 'توريد فوري' : 'Immediate delivery');
        }
        if (city.isNotEmpty) {
          parts.add(city);
        } else {
          parts.add(isArabic ? 'متاح كميات' : 'Bulk available');
        }

      default:
        final warranty = attrs['warranty']?.toString().trim();
        if (warranty != null && warranty.isNotEmpty) {
          parts.add(warranty);
        }
        if (city.isNotEmpty) parts.add(city);
    }

    if (parts.isEmpty) return null;
    return parts.join(' • ');
  }
}
