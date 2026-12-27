import 'package:market_space/core/widgets/cards/models/listing_card_view_data.dart';
import 'package:market_space/features/services_engineering/domain/entities/services_home_entities.dart';

/// Maps a [ServiceItem] domain entity into [ListingCardViewData].
extension ServiceItemCardMapperX on ServiceItem {
  ListingCardViewData toCardViewData({
    required bool isFavorite,
    bool isArabic = true,
  }) {
    final specs = <String>[
      if (warrantyAndVisitTag.trim().isNotEmpty) warrantyAndVisitTag.trim(),
      if (immediateVisit && !warrantyAndVisitTag.contains('فوري'))
        isArabic ? 'زيارة فورية' : 'Immediate visit',
    ];

    return ListingCardViewData(
      id: id,
      sectionType: 'services',
      title: title,
      imageUrl: imageUrl ?? '',
      badgeLabel: isVerifiedProvider
          ? (isArabic ? 'موثق' : 'Verified')
          : (hasWarranty ? (isArabic ? 'بضمان' : 'Warranty') : null),
      badgeVariant: isVerifiedProvider
          ? ListingBadgeVariant.info
          : ListingBadgeVariant.success,
      providerOrBrandName: isArabic ? 'مقدم خدمة معتمد' : 'Verified Provider',
      isVerified: isVerifiedProvider,
      rating: rating > 0 ? rating : null,
      microSpecs: specs.isNotEmpty ? specs.join(' • ') : null,
      formattedPrice: formatListingCardPrice(
        price,
        currency: currency,
        isArabic: isArabic,
      ),
      actionType: ListingCardActionType.chat,
      isFavorite: isFavorite,
    );
  }
}
