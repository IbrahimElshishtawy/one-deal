import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/activity_hub/presentation/utils/activity_hub_l10n.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_empty_widget.dart';

class BookingEmptyState extends StatelessWidget {
  final bool isFiltered;
  final bool isSellerMode;
  final VoidCallback? onResetFilters;

  const BookingEmptyState({
    super.key,
    this.isFiltered = false,
    this.isSellerMode = false,
    this.onResetFilters,
  });

  @override
  Widget build(BuildContext context) {
    final ar = ActivityHubL10n.isArabic(context);
    if (isFiltered && onResetFilters != null) {
      return ActivityEmptyWidget(
        title: ActivityHubL10n.noMatchingResultsTitle(context),
        message: ActivityHubL10n.noMatchingResultsMessage(context),
        icon: Icons.search_off_rounded,
        actionLabel: ActivityHubL10n.resetFiltersLabel(context),
        onActionTap: onResetFilters,
      );
    }

    return ActivityEmptyWidget(
      title: isSellerMode
          ? (ar ? 'لا توجد حجوزات واردة حالياً' : 'No incoming reservations yet')
          : (ar ? 'لا توجد حجوزات حالياً' : 'No reservations yet'),
      message: isSellerMode
          ? (ar
                ? 'ستظهر هنا مواعيد وحجوزات العملاء الجديدة.'
                : 'New customer appointments and bookings will appear here.')
          : (ar
                ? 'احجز معاينة عقار أو فحص سيارة أو خدمة هندسية بسهولة.'
                : 'Book a property viewing, inspection, or service easily.'),
      icon: Icons.calendar_month_outlined,
      actionLabel: isSellerMode
          ? null
          : (ar ? 'استكشف الخدمات' : 'Explore Services'),
      onActionTap: isSellerMode
          ? null
          : () => context.go(RouteNames.homeServices),
    );
  }
}
