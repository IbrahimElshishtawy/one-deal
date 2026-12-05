import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';

/// Color-coded status pill for support requests, complaints, and technical reports.
class SupportStatusBadge extends StatelessWidget {
  final String status;

  const SupportStatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final (label, color) = switch (status.toUpperCase()) {
      'IN_PROGRESS' => (
        isArabic ? 'قيد المعالجة' : 'In Progress',
        const Color(0xFF0284C7),
      ),
      'RESOLVED' => (
        isArabic ? 'تم الحل' : 'Resolved',
        DealOneTokens.successGreen,
      ),
      'CLOSED' => (
        isArabic ? 'مغلق' : 'Closed',
        DealOneTokens.textSecondaryOf(context),
      ),
      _ => (isArabic ? 'مفتوح' : 'Open', DealOneTokens.amber),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: AppRadii.full,
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
