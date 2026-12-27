import 'package:material_ui/material_ui.dart';

/// Module 1: Top Header for My Property Viewings ("معايناتي").
///
/// - Right (RTL): Bold white title `معايناتي` + muted subtitle `مواعيد معاينة العقارات`.
/// - Left: Calendar toggle button + Notifications bell with live unread badge.
class ViewingsTopHeader extends StatelessWidget {
  final bool isCalendarView;
  final int unreadNotificationsCount;
  final VoidCallback onToggleCalendar;
  final VoidCallback onNotificationsTap;

  const ViewingsTopHeader({
    super.key,
    required this.isCalendarView,
    required this.unreadNotificationsCount,
    required this.onToggleCalendar,
    required this.onNotificationsTap,
  });

  static const Color _surface = Color(0xFF1A1D21);
  static const Color _border = Color(0xFF2A2F36);
  static const Color _amber = Color(0xFFF59E0B);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'معايناتي',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'مواعيد معاينة العقارات',
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          // Notifications Bell with Badge
          Stack(
            clipBehavior: Clip.none,
            children: [
              _HeaderIconButton(
                icon: Icons.notifications_none_rounded,
                isActive: false,
                tooltip: 'الإشعارات',
                onTap: onNotificationsTap,
              ),
              if (unreadNotificationsCount > 0)
                Positioned(
                  top: -4,
                  right: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    constraints: const BoxConstraints(minWidth: 18),
                    decoration: const BoxDecoration(
                      color: Color(0xFFEF4444),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      unreadNotificationsCount > 99
                          ? '99+'
                          : unreadNotificationsCount.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 10),
          // Calendar Toggle Button
          _HeaderIconButton(
            icon: isCalendarView
                ? Icons.view_list_rounded
                : Icons.edit_calendar_rounded,
            isActive: isCalendarView,
            tooltip: isCalendarView ? 'عرض القائمة' : 'عرض التقويم',
            onTap: onToggleCalendar,
          ),
        ],
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final bool isActive;
  final String tooltip;
  final VoidCallback onTap;

  const _HeaderIconButton({
    required this.icon,
    required this.isActive,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isActive
          ? ViewingsTopHeader._amber.withValues(alpha: 0.16)
          : ViewingsTopHeader._surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isActive
                  ? ViewingsTopHeader._amber
                  : ViewingsTopHeader._border,
              width: 1,
            ),
          ),
          child: Tooltip(
            message: tooltip,
            child: Icon(
              icon,
              color: isActive ? ViewingsTopHeader._amber : Colors.white,
              size: 21,
            ),
          ),
        ),
      ),
    );
  }
}
