import 'package:market_space/core/widgets/cards/models/listing_card_view_data.dart';
import 'package:market_space/features/construction_electrical/domain/entities/materials_home_entities.dart';

/// Maps a [MaterialProduct] domain entity into [ListingCardViewData].
extension MaterialProductCardMapperX on MaterialProduct {
  ListingCardViewData toCardViewData({
    required bool isFavorite,
    bool isArabic = true,
  }) {
    final unit = localizedUnit(isArabic);
    final specs = <String>[
      if (fulfillmentTag.trim().isNotEmpty) fulfillmentTag.trim(),
      if (immediateDelivery && !fulfillmentTag.contains('فوري'))
        isArabic ? 'توريد فوري' : 'Immediate delivery',
    ];

    return ListingCardViewData(
      id: id,
      sectionType: 'materials',
      title: title,
      imageUrl: imageUrl ?? '',
      badgeLabel: isArabic ? 'خصم كميات' : 'Bulk Discount',
      badgeVariant: ListingBadgeVariant.warning,
      providerOrBrandName: brandOrSupplier.trim().isNotEmpty
          ? brandOrSupplier.trim()
          : (isArabic ? 'مورد معتمد' : 'Verified Supplier'),
      isVerified: isVerifiedSupplier,
      rating: rating > 0 ? rating : null,
      microSpecs: specs.isNotEmpty ? specs.join(' • ') : null,
      formattedPrice: formatListingCardPrice(
        price,
        currency: currency,
        unitSuffix: unit.isNotEmpty ? unit : null,
        isArabic: isArabic,
      ),
      actionType: ListingCardActionType.addToRfq,
      isFavorite: isFavorite,
    );
  }
}
