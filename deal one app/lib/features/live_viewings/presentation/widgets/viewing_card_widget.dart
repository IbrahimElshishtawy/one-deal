import 'package:material_ui/material_ui.dart';
import 'package:market_space/shared/widgets/app_network_image.dart';
import 'package:intl/intl.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/features/live_viewings/domain/models/property_viewing_models.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_date_time_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_location_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_seller_widget.dart';
import 'package:market_space/features/live_viewings/presentation/widgets/viewing_status_badge_widget.dart';

class ViewingCardWidget extends StatelessWidget {
  final PropertyViewingEntity viewing;
  final bool isArabic;
  final VoidCallback onTap;
  final VoidCallback onOpenProperty;

  const ViewingCardWidget({
    super.key,
    required this.viewing,
    required this.isArabic,
    required this.onTap,
    required this.onOpenProperty,
  });

  IconData _typeIcon(PropertyViewingType type) {
    switch (type) {
      case PropertyViewingType.physical:
        return Icons.location_on_rounded;
      case PropertyViewingType.liveVideo:
        return Icons.videocam_rounded;
      case PropertyViewingType.virtualTour:
        return Icons.threesixty_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final priceFormatted = NumberFormat('#,###').format(viewing.property.price);
    final slotsRatio = viewing.capacity > 0
        ? (viewing.bookedCount / viewing.capacity).clamp(0.0, 1.0)
        : 0.0;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        decoration: DealOneTokens.cardDecoration(context),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                Hero(
                  tag: 'viewing-property-img-${viewing.id}',
                  child: SizedBox(
                    height: 165,
                    width: double.infinity,
                    child: viewing.property.primaryImageUrl != null &&
                            viewing.property.primaryImageUrl!.isNotEmpty
                        ? AppNetworkImage(
                            imageUrl: viewing.property.primaryImageUrl!,
                            height: 165,
                            variantSize: ImageVariantSize.mediumCard,
                            fit: BoxFit.cover,
                            errorWidget: _imageFallback(context),
                          )
                        : _imageFallback(context),
                  ),
                ),
                PositionedDirectional(
                  top: 10,
                  start: 10,
                  child: ViewingStatusBadgeWidget(
                    status: viewing.status,
                    isArabic: isArabic,
                  ),
                ),
                PositionedDirectional(
                  top: 10,
                  end: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: DealOneTokens.navy.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _typeIcon(viewing.viewingType),
                          size: 13,
                          color: DealOneTokens.amberWarm,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          viewing.viewingType.label(isArabic: isArabic),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (viewing.isBookedByMe)
                  PositionedDirectional(
                    bottom: 10,
                    start: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: DealOneTokens.successGreen,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            isArabic ? 'محجوز لك' : 'Booked',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    viewing.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: DealOneTokens.textPrimaryOf(context),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          viewing.property.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: DealOneTokens.primaryAccentOf(context),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$priceFormatted ${viewing.property.currency}',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: DealOneTokens.amber,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ViewingDateTimeWidget(
                    scheduledDate: viewing.scheduledDate,
                    startTime: viewing.startTime,
                    endTime: viewing.endTime,
                    compact: true,
                  ),
                  const SizedBox(height: 8),
                  ViewingLocationWidget(location: viewing.location),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: slotsRatio,
                            minHeight: 6,
                            backgroundColor:
                                DealOneTokens.softTileBgOf(context),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              viewing.isFull
                                  ? DealOneTokens.dangerRed
                                  : DealOneTokens.successGreen,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        viewing.isFull
                            ? (isArabic ? 'مكتمل العدد' : 'Full')
                            : (isArabic
                                ? 'متبقي ${viewing.availableSlots} من ${viewing.capacity}'
                                : '${viewing.availableSlots}/${viewing.capacity} left'),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: viewing.isFull
                              ? DealOneTokens.dangerRed
                              : DealOneTokens.successGreen,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 22),
                  ViewingSellerWidget(
                    seller: viewing.seller,
                    isArabic: isArabic,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: onOpenProperty,
                          icon: const Icon(Icons.apartment_rounded, size: 16),
                          label: Text(
                            isArabic ? 'عرض العقار' : 'Open Property',
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: DealOneTokens.navy,
                            side: BorderSide(
                              color: DealOneTokens.cardBorderOf(context),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: onTap,
                          icon: const Icon(Icons.visibility_rounded, size: 16),
                          label: Text(
                            isArabic ? 'تفاصيل المعاينة' : 'Details',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: DealOneTokens.navy,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imageFallback(BuildContext context) {
    return Container(
      color: DealOneTokens.softTileBgOf(context),
      child: Center(
        child: Icon(
          Icons.home_work_rounded,
          size: 46,
          color: DealOneTokens.textSecondaryOf(context),
        ),
      ),
    );
  }
}
