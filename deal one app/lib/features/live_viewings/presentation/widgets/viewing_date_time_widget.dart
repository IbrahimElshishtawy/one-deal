import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';

class ViewingDateTimeWidget extends StatelessWidget {
  final String scheduledDate;
  final String startTime;
  final String endTime;
  final bool compact;

  const ViewingDateTimeWidget({
    super.key,
    required this.scheduledDate,
    required this.startTime,
    required this.endTime,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = DealOneTokens.textSecondaryOf(context);
    final accent = DealOneTokens.primaryAccentOf(context);
    final fontSize = compact ? 12.0 : 13.0;

    return Wrap(
      spacing: 12,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.calendar_today_rounded, size: 14, color: accent),
            const SizedBox(width: 5),
            Text(
              scheduledDate,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ],
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.schedule_rounded, size: 14, color: DealOneTokens.amber),
            const SizedBox(width: 5),
            Text(
              '$startTime - $endTime',
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
