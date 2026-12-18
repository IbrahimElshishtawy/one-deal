import 'package:material_ui/material_ui.dart';

/// Purchase journey interest stages for saved buyer listings.
/// Option A1: `null` represents UNCLASSIFIED (legacy or newly saved without explicit stage).
enum BuyerInterestStatus {
  interested(
    id: 'interested',
    apiValue: 'INTERESTED',
    labelAr: 'مهتم',
    labelEn: 'Interested',
    color: Color(0xFF3B82F6),
    icon: Icons.bookmark_added_rounded,
    priority: 3,
  ),
  reviewing(
    id: 'reviewing',
    apiValue: 'REVIEWING',
    labelAr: 'قيد المراجعة',
    labelEn: 'Reviewing',
    color: Color(0xFFF59E0B),
    icon: Icons.manage_search_rounded,
    priority: 2,
  ),
  contacted(
    id: 'contacted',
    apiValue: 'CONTACTED',
    labelAr: 'تم التواصل',
    labelEn: 'Contacted',
    color: Color(0xFF06B6D4),
    icon: Icons.chat_bubble_rounded,
    priority: 1,
  ),
  shortlisted(
    id: 'shortlisted',
    apiValue: 'SHORTLISTED',
    labelAr: 'القائمة المختصرة',
    labelEn: 'Shortlisted',
    color: Color(0xFF8B5CF6),
    icon: Icons.star_rounded,
    priority: 0,
  ),
  purchased(
    id: 'purchased',
    apiValue: 'PURCHASED',
    labelAr: 'تم الشراء',
    labelEn: 'Purchased',
    color: Color(0xFF22C55E),
    icon: Icons.verified_rounded,
    priority: 4,
  ),
  notInterested(
    id: 'not_interested',
    apiValue: 'NOT_INTERESTED',
    labelAr: 'غير مهتم',
    labelEn: 'Not Interested',
    color: Color(0xFF94A3B8),
    icon: Icons.do_not_disturb_on_outlined,
    priority: 5,
  );

  final String id;
  final String apiValue;
  final String labelAr;
  final String labelEn;
  final Color color;
  final IconData icon;
  final int priority;

  const BuyerInterestStatus({
    required this.id,
    required this.apiValue,
    required this.labelAr,
    required this.labelEn,
    required this.color,
    required this.icon,
    required this.priority,
  });

  String label({required bool isArabic}) => isArabic ? labelAr : labelEn;

  static BuyerInterestStatus? fromApi(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final upper = raw.trim().toUpperCase();
    for (final status in BuyerInterestStatus.values) {
      if (status.apiValue == upper || status.id.toUpperCase() == upper) {
        return status;
      }
    }
    return null;
  }

  static String unclassifiedLabel({required bool isArabic}) =>
      isArabic ? 'محفوظ' : 'Saved';

  /// Weighted stage progress contribution (0.0 .. 1.0) for transparent
  /// Buyer Journey progress calculation.
  /// - Saved (`null`) / Not Interested: 0.0
  /// - Interested: 0.25
  /// - Reviewing: 0.45
  /// - Contacted: 0.70
  /// - Shortlisted: 0.85
  /// - Purchased: 1.0
  static double progressWeight(BuyerInterestStatus? status) {
    switch (status) {
      case null:
      case BuyerInterestStatus.notInterested:
        return 0.0;
      case BuyerInterestStatus.interested:
        return 0.25;
      case BuyerInterestStatus.reviewing:
        return 0.45;
      case BuyerInterestStatus.contacted:
        return 0.70;
      case BuyerInterestStatus.shortlisted:
        return 0.85;
      case BuyerInterestStatus.purchased:
        return 1.0;
    }
  }
}
