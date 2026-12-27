import 'package:material_ui/material_ui.dart';

/// Module 1: Top Header for My Property Requests ("طلباتي").
///
/// - Right (RTL): Bold white title `طلباتي` + muted subtitle `طلبات الشراء والتقسيط والبحث الخاص`.
/// - Left: Notifications bell button with live unread badge + solid Amber `+ طلب جديد` pill button.
class PropertyRequestsTopHeader extends StatelessWidget {
  final int unreadNotificationsCount;
  final VoidCallback onNewRequestTap;
  final VoidCallback onNotificationsTap;

  const PropertyRequestsTopHeader({
    super.key,
    required this.unreadNotificationsCount,
    required this.onNewRequestTap,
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
                  'طلباتي',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'طلبات الشراء والتقسيط والبحث الخاص',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Notifications Bell with Badge
          Stack(
            clipBehavior: Clip.none,
            children: [
              Material(
                color: _surface,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: onNotificationsTap,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _border, width: 1),
                    ),
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      color: Colors.white,
                      size: 21,
                    ),
                  ),
                ),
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
          const SizedBox(width: 8),
          // Compact Solid Amber "+ طلب جديد" Pill Button
          Material(
            color: _amber,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onNewRequestTap,
              borderRadius: BorderRadius.circular(12),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_rounded,
                      color: Color(0xFF111827),
                      size: 18,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'طلب جديد',
                      style: TextStyle(
                        color: Color(0xFF111827),
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
