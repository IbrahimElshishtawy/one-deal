import 'package:material_ui/material_ui.dart';

import 'package:market_space/features/activity_hub/presentation/theme/activity_hub_theme.dart';

/// Compact contextual empty state for Activity Hub tabs.
///
/// Uses a clean ~48px icon, short title, one concise sentence, and one clear CTA.
class ActivityEmptyWidget extends StatelessWidget {
  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  const ActivityEmptyWidget({
    super.key,
    required this.title,
    required this.message,
    required this.icon,
    this.actionLabel,
    this.onActionTap,
  });

  @override
  Widget build(BuildContext context) {
    final primaryText = ActivityHubTheme.textPrimaryOf(context);
    final secondaryText = ActivityHubTheme.textSecondaryOf(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 48,
                color: secondaryText.withValues(alpha: 0.7),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: primaryText,
                ),
              ),
              if (message.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: secondaryText,
                  ),
                ),
              ],
              if (actionLabel != null && onActionTap != null) ...[
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: onActionTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ActivityHubTheme.primaryButtonOf(context),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(140, 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        ActivityHubTheme.controlRadius,
                      ),
                    ),
                  ),
                  child: Text(
                    actionLabel!,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
