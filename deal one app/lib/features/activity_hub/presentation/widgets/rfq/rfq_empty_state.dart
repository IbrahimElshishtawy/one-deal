import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/activity_hub/presentation/utils/activity_hub_l10n.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_empty_widget.dart';

class RfqEmptyState extends StatelessWidget {
  final VoidCallback? onCreateTap;
  final bool isFiltered;
  final bool isSellerMode;
  final VoidCallback? onResetFilters;

  const RfqEmptyState({
    super.key,
    this.onCreateTap,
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
          ? (ar
                ? 'لا توجد طلبات تسعير متاحة حالياً'
                : 'No open price requests yet')
          : (ar ? 'لا توجد طلبات تسعير حالياً' : 'No price requests yet'),
      message: isSellerMode
          ? (ar
                ? 'ستظهر هنا طلبات التسعير المفتوحة لتقديم عروضك.'
                : 'Open buyer price requests will appear here for quoting.')
          : (ar
                ? 'أرسل طلب تسعير للموردين وقارن أفضل العروض.'
                : 'Send a price request to suppliers and compare quotes.'),
      icon: Icons.request_quote_outlined,
      actionLabel: isSellerMode
          ? null
          : (ar ? 'اطلب عرض سعر' : 'Request Quote'),
      onActionTap: isSellerMode ? null : onCreateTap,
    );
  }
}
