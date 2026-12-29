import 'package:material_ui/material_ui.dart';

import 'package:market_space/app/app_localization.dart';
import 'package:market_space/features/activity_hub/domain/entities/cart_item_entity.dart';
import 'package:market_space/features/activity_hub/presentation/theme/activity_hub_theme.dart';
import 'package:market_space/features/activity_hub/presentation/utils/activity_hub_l10n.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_action_button.dart';

class CartPriceSummary extends StatelessWidget {
  final CartSummary summary;
  final VoidCallback onCheckoutPressed;

  const CartPriceSummary({
    super.key,
    required this.summary,
    required this.onCheckoutPressed,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalization.of(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final primaryText = ActivityHubTheme.textPrimaryOf(context);
    final secondaryText = ActivityHubTheme.textSecondaryOf(context);

    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        12 + MediaQuery.paddingOf(context).bottom + 92,
      ),
      decoration: BoxDecoration(
        color: ActivityHubTheme.cardSurfaceOf(context),
        border: Border(
          top: BorderSide(color: ActivityHubTheme.borderOf(context)),
        ),
      ),
      child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${l10n.cartTotalLabel} (${l10n.cartItemsCountLabel(summary.totalQuantity)})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: secondaryText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    ActivityHubL10n.formatPrice(
                      summary.total ?? summary.subtotal,
                      currency: summary.currency,
                      isArabic: isArabic,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: primaryText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ActivityActionButton(
              label: l10n.cartCheckoutAction,
              icon: Icons.shopping_bag_outlined,
              onPressed: onCheckoutPressed,
            ),
          ],
        ),
      );
  }
}
