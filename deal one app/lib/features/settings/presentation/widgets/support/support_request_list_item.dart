import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/settings/domain/entities/user_settings_entities.dart';
import 'package:market_space/features/settings/presentation/widgets/support/support_status_badge.dart';

/// Clickable summary card representing a user's complaint, technical report, or support ticket.
class SupportRequestListItem extends StatelessWidget {
  final SupportTicketEntity ticket;
  final VoidCallback onTap;

  const SupportRequestListItem({
    super.key,
    required this.ticket,
    required this.onTap,
  });

  (String, IconData, Color) _typeMeta(String category, bool isArabic) {
    return switch (category.toLowerCase()) {
      'complaint' => (
        isArabic ? 'شكوى' : 'Complaint',
        Icons.report_problem_outlined,
        DealOneTokens.dangerRed,
      ),
      'technical' => (
        isArabic ? 'مشكلة تقنية' : 'Technical Issue',
        Icons.bug_report_outlined,
        DealOneTokens.amber,
      ),
      'verification' => (
        isArabic ? 'التوثيق' : 'Verification',
        Icons.verified_outlined,
        DealOneTokens.successGreen,
      ),
      'listing' => (
        isArabic ? 'إعلان' : 'Listing',
        Icons.campaign_outlined,
        const Color(0xFF0284C7),
      ),
      'account' => (
        isArabic ? 'الحساب' : 'Account',
        Icons.person_outline_rounded,
        DealOneTokens.navy,
      ),
      _ => (
        isArabic ? 'دعم عام' : 'General Support',
        Icons.support_agent_rounded,
        DealOneTokens.navy,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final (typeLabel, icon, color) = _typeMeta(ticket.category, isArabic);
    final dateFmt = DateFormat('yyyy-MM-dd');
    final created = dateFmt.format(ticket.createdAt.toLocal());
    final updated = dateFmt.format(ticket.updatedAt.toLocal());

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.lg,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: DealOneTokens.cardDecoration(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.10),
                      borderRadius: AppRadii.sm,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 13, color: color),
                        const SizedBox(width: 4),
                        Text(
                          typeLabel,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      ticket.referenceNumber,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: DealOneTokens.textSecondaryOf(context),
                      ),
                    ),
                  ),
                  SupportStatusBadge(status: ticket.status),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                ticket.subject,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: DealOneTokens.textPrimaryOf(context),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 14,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      isArabic
                          ? 'تاريخ التقديم: $created • آخر تحديث: $updated'
                          : 'Submitted: $created • Updated: $updated',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: DealOneTokens.textSecondaryOf(context),
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 18,
                    color: DealOneTokens.textSecondaryOf(context),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
