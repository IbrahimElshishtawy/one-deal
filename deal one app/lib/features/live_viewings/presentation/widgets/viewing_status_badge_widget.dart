import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/features/live_viewings/domain/models/property_viewing_models.dart';

class ViewingStatusBadgeWidget extends StatelessWidget {
  final PropertyViewingStatus status;
  final bool isArabic;

  const ViewingStatusBadgeWidget({
    super.key,
    required this.status,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData icon) = switch (status) {
      PropertyViewingStatus.live => (
          DealOneTokens.dangerRed,
          Colors.white,
          Icons.sensors_rounded,
        ),
      PropertyViewingStatus.scheduled => (
          DealOneTokens.successSoftBg,
          DealOneTokens.successGreen,
          Icons.event_available_rounded,
        ),
      PropertyViewingStatus.completed => (
          DealOneTokens.softTileBgOf(context),
          DealOneTokens.textSecondaryOf(context),
          Icons.check_circle_outline_rounded,
        ),
      PropertyViewingStatus.cancelled => (
          DealOneTokens.dangerSoftBg,
          DealOneTokens.dangerRed,
          Icons.cancel_outlined,
        ),
      PropertyViewingStatus.suspended => (
          DealOneTokens.amberSoftBg,
          DealOneTokens.amber,
          Icons.gpp_maybe_outlined,
        ),
    };

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: Container(
        key: ValueKey(status),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
            Text(
              status.label(isArabic: isArabic),
              style: TextStyle(
                color: fg,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
