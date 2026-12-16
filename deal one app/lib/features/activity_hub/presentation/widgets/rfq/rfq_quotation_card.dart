import 'package:material_ui/material_ui.dart';

import 'package:market_space/app/app_localization.dart';
import 'package:market_space/features/activity_hub/domain/entities/rfq_entity.dart';
import 'package:market_space/features/activity_hub/presentation/theme/activity_hub_theme.dart';
import 'package:market_space/features/activity_hub/presentation/utils/activity_hub_l10n.dart';
import 'package:market_space/features/activity_hub/presentation/widgets/shared/activity_action_button.dart';

class RfqQuotationCard extends StatelessWidget {
  final RfqQuotationEntity quotation;
  final VoidCallback? onAccept;
  final VoidCallback? onReject;

  const RfqQuotationCard({
    super.key,
    required this.quotation,
    this.onAccept,
    this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalization.of(context);
    final isArabic = Directionality.of(context) == TextDirection.rtl;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: ActivityHubTheme.inputSurfaceOf(context),
        borderRadius: BorderRadius.circular(ActivityHubTheme.controlRadius),
        border: Border.all(color: ActivityHubTheme.borderOf(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  quotation.supplierName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: ActivityHubTheme.textPrimaryOf(context),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                ActivityHubL10n.formatPrice(
                  quotation.totalPrice,
                  currency: quotation.currency,
                  isArabic: isArabic,
                ),
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: ActivityHubTheme.textPrimaryOf(context),
                ),
              ),
            ],
          ),
          if (quotation.deliveryEstimate != null &&
              quotation.deliveryEstimate!.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              quotation.deliveryEstimate!,
              style: TextStyle(
                fontSize: 12,
                color: ActivityHubTheme.textSecondaryOf(context),
              ),
            ),
          ],
          if (quotation.notes != null && quotation.notes!.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              quotation.notes!,
              style: TextStyle(
                fontSize: 12,
                color: ActivityHubTheme.textSecondaryOf(context),
              ),
            ),
          ],
          if (quotation.canAccept || quotation.canReject) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                if (quotation.canAccept && onAccept != null)
                  Expanded(
                    child: ActivityActionButton(
                      label: l10n.rfqAcceptQuotationAction,
                      icon: Icons.check_rounded,
                      onPressed: onAccept,
                    ),
                  ),
                if (quotation.canAccept && quotation.canReject)
                  const SizedBox(width: 8),
                if (quotation.canReject && onReject != null)
                  Expanded(
                    child: ActivityActionButton(
                      label: l10n.rfqRejectQuotationAction,
                      icon: Icons.close_rounded,
                      isOutlined: true,
                      isDestructive: true,
                      onPressed: onReject,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
