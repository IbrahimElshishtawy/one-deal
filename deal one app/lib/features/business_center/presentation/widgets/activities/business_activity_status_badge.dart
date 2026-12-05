import 'package:material_ui/material_ui.dart';
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/features/membership/domain/entities/membership_entities.dart';

class BusinessActivityStatusBadge extends StatelessWidget {
  final SectionMembershipStatus status;

  const BusinessActivityStatusBadge({super.key, required this.status});

  Color _color(bool isDark) {
    switch (status) {
      case SectionMembershipStatus.approved:
        return const Color(0xFF16A34A);
      case SectionMembershipStatus.pending:
      case SectionMembershipStatus.underReview:
        return const Color(0xFFD97706);
      case SectionMembershipStatus.needsMoreInformation:
        return const Color(0xFFEA580C);
      case SectionMembershipStatus.rejected:
      case SectionMembershipStatus.suspended:
        return const Color(0xFFDC2626);
      default:
        return isDark ? const Color(0xFF93C5FD) : DealOneTokens.navy;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = _color(isDark);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label(isArabic),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
