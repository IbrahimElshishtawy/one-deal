import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/activity_hub/domain/entities/booking_entity.dart';
import 'package:market_space/features/activity_hub/presentation/theme/activity_hub_theme.dart';
import 'package:market_space/features/activity_hub/presentation/utils/activity_hub_l10n.dart';

class BookingStatusBadge extends StatelessWidget {
  final BookingStatus status;

  const BookingStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final Color fg = switch (status) {
      BookingStatus.pending => ActivityHubTheme.pendingOf(context),
      BookingStatus.confirmed ||
      BookingStatus.completed => ActivityHubTheme.successOf(context),
      BookingStatus.rejected ||
      BookingStatus.cancelled => ActivityHubTheme.errorOf(context),
      BookingStatus.unknown => ActivityHubTheme.textSecondaryOf(context),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: ActivityHubTheme.statusTintOf(context, fg),
        borderRadius: BorderRadius.circular(ActivityHubTheme.pillRadius),
      ),
      child: Text(
        ActivityHubL10n.bookingStatusLabel(context, status),
        maxLines: 1,
        softWrap: false,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}
