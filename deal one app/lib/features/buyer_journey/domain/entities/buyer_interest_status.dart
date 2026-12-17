import 'package:material_ui/material_ui.dart';

/// Purchase journey interest stages for saved buyer listings.
enum BuyerInterestStatus {
  interested(
    id: 'interested',
    labelAr: 'مهتم',
    labelEn: 'Interested',
    color: Color(0xFF3B82F6),
    icon: Icons.bookmark_added_rounded,
    priority: 3,
  ),
  reviewing(
    id: 'reviewing',
    labelAr: 'قيد المراجعة',
    labelEn: 'Reviewing',
    color: Color(0xFFF59E0B),
    icon: Icons.manage_search_rounded,
    priority: 2,
  ),
  contacted(
    id: 'contacted',
    labelAr: 'تم التواصل',
    labelEn: 'Contacted',
    color: Color(0xFF06B6D4),
    icon: Icons.chat_bubble_rounded,
    priority: 1,
  ),
  shortlisted(
    id: 'shortlisted',
    labelAr: 'القائمة المختصرة',
    labelEn: 'Shortlisted',
    color: Color(0xFF8B5CF6),
    icon: Icons.star_rounded,
    priority: 0,
  ),
  purchased(
    id: 'purchased',
    labelAr: 'تم الشراء',
    labelEn: 'Purchased',
    color: Color(0xFF22C55E),
    icon: Icons.verified_rounded,
    priority: 4,
  ),
  notInterested(
    id: 'not_interested',
    labelAr: 'غير مهتم',
    labelEn: 'Not Interested',
    color: Color(0xFF94A3B8),
    icon: Icons.do_not_disturb_on_outlined,
    priority: 5,
  );

  final String id;
  final String labelAr;
  final String labelEn;
  final Color color;
  final IconData icon;
  final int priority;

  const BuyerInterestStatus({
    required this.id,
    required this.labelAr,
    required this.labelEn,
    required this.color,
    required this.icon,
    required this.priority,
  });

  String label({required bool isArabic}) => isArabic ? labelAr : labelEn;
}
