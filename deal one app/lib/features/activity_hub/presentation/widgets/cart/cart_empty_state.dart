import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:market_space/core/routing/route_names.dart';
import 'package:market_space/features/activity_hub/presentation/utils/activity_hub_l10n.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_empty_widget.dart';

class CartEmptyState extends StatelessWidget {
  final bool isFiltered;
  final VoidCallback? onResetFilters;

  const CartEmptyState({
    super.key,
    this.isFiltered = false,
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
      title: ar ? 'السلة فارغة' : 'Your cart is empty',
      message: ar
          ? 'ابدأ بإضافة المنتجات التي تحتاجها.'
          : 'Start adding the products you need.',
      icon: Icons.shopping_basket_outlined,
      actionLabel: ar ? 'تصفح المنتجات' : 'Browse Products',
      onActionTap: () => context.go(RouteNames.root),
    );
  }
}
