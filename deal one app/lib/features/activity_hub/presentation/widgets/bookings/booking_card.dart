import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import 'package:market_space/app/app_localization.dart';
import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/activity_hub/presentation/theme/activity_hub_theme.dart';
import 'package:market_space/features/activity_hub/presentation/utils/activity_hub_l10n.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/bookings/booking_status_badge.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_action_button.dart';
import 'package:market_space/shared/widgets/market_widgets/safe_network_image.dart';

class BookingCard extends StatelessWidget {
  final BookingEntity booking;
  final VoidCallback? onCancelTap;
  final VoidCallback? onContactTap;
  final VoidCallback? onViewListingTap;

  const BookingCard({
    super.key,
    required this.booking,
    this.onCancelTap,
    this.onContactTap,
    this.onViewListingTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalization.of(context);
    final isArabic = ActivityHubL10n.isArabic(context);
    final locale = Localizations.localeOf(context).languageCode;
    final primaryText = ActivityHubTheme.textPrimaryOf(context);
    final secondaryText = ActivityHubTheme.textSecondaryOf(context);
    final borderColor = ActivityHubTheme.borderOf(context);

    final categoryLabel = ActivityHubL10n.bookingCategoryLabel(
      context,
      booking.category,
    );
    final refCode =
        (booking.referenceCode != null && booking.referenceCode!.isNotEmpty)
        ? booking.referenceCode!
        : (booking.id.length > 8 ? booking.id.substring(0, 8) : booking.id);

    final dateParts = <String>[
      if (booking.bookingDate != null)
        DateFormat.yMMMd(locale).format(booking.bookingDate!),
      if (booking.bookingTime != null && booking.bookingTime!.trim().isNotEmpty)
        booking.bookingTime!.trim(),
    ];

    final hasFooterActions =
        (booking.listingId != null && onViewListingTap != null) ||
        (booking.canContactProvider && onContactTap != null) ||
        (booking.canCancel && onCancelTap != null);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ActivityHubTheme.cardSurfaceOf(context),
        borderRadius: BorderRadius.circular(ActivityHubTheme.cardRadius),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Category • #ref  [Status]
          Row(
            children: [
              Expanded(
                child: Text(
                  '$categoryLabel • #$refCode',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: secondaryText,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              BookingStatusBadge(status: booking.status),
            ],
          ),
          const SizedBox(height: 10),
          // Main content
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child:
                      booking.imageUrl != null && booking.imageUrl!.isNotEmpty
                      ? SafeNetworkImage(
                          imageUrl: booking.imageUrl!,
                          fit: BoxFit.cover,
                          fallbackIcon: Icons.event_note_outlined,
                        )
                      : Container(
                          color: ActivityHubTheme.inputSurfaceOf(context),
                          child: Icon(
                            Icons.event_note_outlined,
                            size: 22,
                            color: secondaryText,
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${ActivityHubL10n.bookingTypeLabel(context, booking.type)} • ${booking.providerName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: secondaryText),
                    ),
                    if (dateParts.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 13,
                            color: secondaryText,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              dateParts.join(' • '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: secondaryText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (booking.address.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 13,
                            color: secondaryText,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              booking.address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: secondaryText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (booking.price != null && booking.price! > 0) ...[
                      const SizedBox(height: 5),
                      Text(
                        ActivityHubL10n.formatPrice(
                          booking.price!,
                          currency: booking.currency,
                          isArabic: isArabic,
                        ),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: ActivityHubTheme.accent,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (hasFooterActions) ...[
            const SizedBox(height: 10),
            Divider(height: 1, color: borderColor),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (booking.listingId != null && onViewListingTap != null)
                  ActivityActionButton(
                    label: l10n.bookingsViewListingAction,
                    icon: Icons.open_in_new_rounded,
                    onPressed: onViewListingTap,
                  ),
                if (booking.canContactProvider && onContactTap != null)
                  ActivityActionButton(
                    label: ActivityHubL10n.chatActionLabel(context),
                    icon: Icons.chat_bubble_outline_rounded,
                    isOutlined: true,
                    onPressed: onContactTap,
                  ),
                if (booking.canCancel && onCancelTap != null)
                  ActivityActionButton(
                    label: l10n.bookingsCancelAction,
                    icon: Icons.cancel_outlined,
                    isOutlined: true,
                    isDestructive: true,
                    onPressed: onCancelTap,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
