import 'package:intl/intl.dart' hide TextDirection;

import 'package:market_space/core/widgets/cards/models/listing_card_view_data.dart';
import 'package:market_space/features/cars_maintenance/domain/entities/automotive_home_entities.dart';

/// Maps a [CarListing] domain entity into [ListingCardViewData].
extension CarListingCardMapperX on CarListing {
  ListingCardViewData toCardViewData({
    required bool isFavorite,
    bool isArabic = true,
  }) {
    final isNew = conditionAr.contains('جديد') ||
        conditionAr.toUpperCase() == 'NEW';

    final specs = <String>[
      if (transmissionAr.trim().isNotEmpty) transmissionAr.trim(),
      if (mileageKm != null && mileageKm! > 0)
        isArabic
            ? '${NumberFormat('#,##0', 'en_US').format(mileageKm!)} كم'
            : '${NumberFormat('#,##0', 'en_US').format(mileageKm!)} km',
      if (year != null) '$year',
    ];

    return ListingCardViewData(
      id: id,
      sectionType: 'cars',
      title: title,
      imageUrl: imageUrl ?? '',
      badgeLabel: isNew
          ? (isArabic ? 'جديد' : 'New')
          : (isArabic ? 'مستعمل' : 'Used'),
      badgeVariant:
          isNew ? ListingBadgeVariant.success : ListingBadgeVariant.warning,
      providerOrBrandName: brand.trim().isNotEmpty
          ? brand.trim()
          : (isArabic ? 'معرض سيارات' : 'Car Showroom'),
      isVerified: isVerifiedSeller,
      rating: rating > 0 ? rating : null,
      microSpecs: specs.isNotEmpty ? specs.join(' • ') : null,
      formattedPrice: formatListingCardPrice(
        price,
        currency: currency,
        isArabic: isArabic,
      ),
      actionType: ListingCardActionType.call,
      isFavorite: isFavorite,
    );
  }
}
