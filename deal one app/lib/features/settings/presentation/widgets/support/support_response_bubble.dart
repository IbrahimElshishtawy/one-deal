import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:market_space/core/design_system/deal_one_design_tokens.dart';
import 'package:market_space/core/theme/app_radii.dart';
import 'package:market_space/core/theme/app_spacing.dart';
import 'package:market_space/features/settings/domain/entities/user_settings_entities.dart';

/// Displays a single message from either Deal One support staff or the requester.
class SupportResponseBubble extends StatelessWidget {
  final SupportResponseItem response;

  const SupportResponseBubble({super.key, required this.response});

  @override
  Widget build(BuildContext context) {
    final isArabic = Directionality.of(context) == TextDirection.rtl;
    final isStaff = response.senderType == 'staff';
    final timestamp = DateFormat('yyyy-MM-dd HH:mm')
        .format(response.createdAt.toLocal());

    final bgColor = isStaff
        ? DealOneTokens.navy.withValues(alpha: 0.08)
        : DealOneTokens.softTileBgOf(context);
    final borderColor = isStaff
        ? DealOneTokens.navy.withValues(alpha: 0.25)
        : DealOneTokens.cardBorderOf(context);

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppRadii.md,
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isStaff
                    ? Icons.support_agent_rounded
                    : Icons.person_outline_rounded,
                size: 16,
                color: isStaff
                    ? DealOneTokens.primaryAccentOf(context)
                    : DealOneTokens.textSecondaryOf(context),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isStaff
                      ? (response.senderName ??
                            (isArabic
                                ? 'فريق دعم Deal One'
                                : 'Deal One Support'))
                      : (isArabic ? 'أنت' : 'You'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: DealOneTokens.textPrimaryOf(context),
                  ),
                ),
              ),
              Text(
                timestamp,
                style: TextStyle(
                  fontSize: 11,
                  color: DealOneTokens.textSecondaryOf(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            response.message,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: DealOneTokens.textPrimaryOf(context),
            ),
          ),
        ],
      ),
    );
  }
}
