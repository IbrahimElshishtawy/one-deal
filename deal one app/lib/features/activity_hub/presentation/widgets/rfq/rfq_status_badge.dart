import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/activity_hub/domain/entities/rfq_entity.dart';
import 'package:market_space/features/activity_hub/presentation/theme/activity_hub_theme.dart';
import 'package:market_space/features/activity_hub/presentation/utils/activity_hub_l10n.dart';

class RfqStatusBadge extends StatelessWidget {
  final RfqStatus status;

  const RfqStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final Color fg = switch (status) {
      RfqStatus.draft ||
      RfqStatus.closed ||
      RfqStatus.unknown => ActivityHubTheme.textSecondaryOf(context),
      RfqStatus.submitted ||
      RfqStatus.underReview ||
      RfqStatus.quoted => ActivityHubTheme.pendingOf(context),
      RfqStatus.accepted => ActivityHubTheme.successOf(context),
      RfqStatus.rejected => ActivityHubTheme.errorOf(context),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: ActivityHubTheme.statusTintOf(context, fg),
        borderRadius: BorderRadius.circular(ActivityHubTheme.pillRadius),
      ),
      child: Text(
        ActivityHubL10n.rfqStatusLabel(context, status),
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
